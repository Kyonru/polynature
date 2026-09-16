-- Materials: the shaders assets are drawn with. One template, shaders/material.glsl, does wind
-- and lighting. A colour style (how light and shade change a colour) and a surface (what a lit
-- pixel finally looks like) are GLSL snippets spliced into it, each with optional declarations of
-- its own uniforms. Each combination is compiled once and cached. Built-in styles and surfaces
-- sit alongside any registered with registerColorStyle and registerSurface.
local Lighting = require("polytrees.lighting")

local Materials = {}

Materials.path = "polytrees/shaders/material.glsl"
-- Bumped whenever a style or surface is registered, so renderers pick up the new shader.
Materials.generation = 0

local rich = [[
    vec3 c;
    if (amount >= 0.0) {
        c = base + (warm - base) * (amount * warmth);
    } else {
        float t = -amount;
        float coolLuma = dot(cool, vec3(0.299, 0.587, 0.114));
        c = base * (1.0 - t * shadowDepth) * (vec3(1.0) + (cool / coolLuma - vec3(1.0)) * (t * coolness));
    }
    float luma = dot(c, vec3(0.299, 0.587, 0.114));
    float boost = 1.0 + saturation * (1.0 - min(1.0, abs(amount) * 2.0));
    return vec3(luma) + (c - vec3(luma)) * boost;
]]

-- Colour styles: bodies of `vec3 styleColor(vec3 base, float amount)`, in the vertex stage.
-- classic and rich match lighting.lua's CPU blend.
Materials.colorStyles = {
  classic = {declarations = "", body = [[
    if (amount >= 0.0) return base + (1.0 - base) * amount;
    return base * (1.0 + amount);
]]},
  rich = {declarations = "", body = rich},
  -- Rich colour in flat bands of light and shade, like cel shading.
  toon = {declarations = "uniform float toonBands;", body = [[
    float bands = max(toonBands, 1.0);
    amount = floor(amount * bands + 0.5) / bands;
]] .. rich},
}

-- Surfaces: bodies of `vec4 surface(vec4 lit, vec3 corner, vec4 shade, vec2 screen)`, in the
-- pixel stage.
Materials.surfaces = {
  plain = {declarations = "", body = [[
    return lit;
]]},
  -- A line along every facet edge, `outlineWidth` screen pixels wide, in `outlineColor` (its
  -- alpha sets how strongly the line covers the facet).
  facets = {declarations = "uniform vec4 outlineColor;\nuniform float outlineWidth;", body = [[
    vec3 perPixel = fwidth(corner);
    vec3 inside = smoothstep(vec3(0.0), perPixel * max(outlineWidth, 0.0001), corner);
    float line = 1.0 - min(inside.x, min(inside.y, inside.z));
    // A facet only a few pixels across would be all line; fade the lines out on small facets.
    line *= 1.0 - smoothstep(0.12, 0.3, max(perPixel.x, max(perPixel.y, perPixel.z)));
    return vec4(mix(lit.rgb, outlineColor.rgb, line * outlineColor.a), lit.a);
]]},
}

-- Starting values for the built-in styles' uniforms; renderers copy these.
Materials.values = {
  gradeSaturation = 1,
  gradeBrightness = 1,
  gradeTint = {1, 1, 1},
  gradeTintAmount = 0,
  toonBands = 3,
  outlineColor = {0.06, 0.07, 0.09, 0.85},
  outlineWidth = 1,
  -- Cast shadows: colour, how strongly they darken the ground, how far they stretch from the light
  -- (from the side, and from above), and how flat they lie.
  shadowColor = {0.06, 0.08, 0.10, 1},
  shadowOpacity = 0.3,
  shadowLength = 0.6,
  topShadowLength = 0.3,
  shadowSquash = 0.2,
  -- Seasons (see Materials.seasonValues; all 0 is summer, the assets' own colours) and snow.
  seasonSpring = 0,
  seasonAutumn = 0,
  seasonBare = 0,
  seasonWinter = 0,
  snow = 0,
  snowColor = {0.94, 0.96, 1.0},
  -- How much darker assets grow towards their base (see renderer:setOcclusion).
  occlusion = 0,
}

-- The season uniforms for a time of year from 0 to 1: 0 is spring, 0.25 summer, 0.5 autumn and
-- 0.75 winter, wrapping back to spring. Broadleaf crowns turn through autumn, drop their leaves by
-- winter, and leaf out again as spring comes.
function Materials.seasonValues(season)
  local s = season % 1
  local function near(center)
    local distance = math.abs(s - center)
    return math.max(0, 1 - math.min(distance, 1 - distance) / 0.25)
  end
  local bare, autumn
  if s < 0.5 then
    bare, autumn = 0, near(0.5)
  elseif s < 0.75 then
    bare, autumn = (s - 0.5) / 0.25, 1
  elseif s < 0.9 then
    bare, autumn = 1, 1
  else
    bare, autumn = 1 - (s - 0.9) / 0.1, 0
  end
  return {seasonSpring = near(0), seasonAutumn = autumn, seasonBare = bare, seasonWinter = near(0.75)}
end

local templates, shaders = {}, {}

local function template(path)
  if not templates[path] then
    local source, problem = love.filesystem.read(path)
    if not source then return nil, "polytrees: cannot read " .. path .. ": " .. tostring(problem) end
    templates[path] = source
  end
  return templates[path]
end

local function register(registry, kind, name, spec)
  assert(type(name) == "string" and name ~= "", "polytrees: a " .. kind .. " needs a name")
  if type(spec) == "string" then spec = {body = spec} end
  assert(type(spec) == "table" and type(spec.body) == "string", "polytrees: a " .. kind .. " needs a GLSL body")
  assert(spec.declarations == nil or type(spec.declarations) == "string",
    "polytrees: " .. kind .. " declarations must be GLSL text")
  registry[name] = {body = spec.body, declarations = spec.declarations or ""}
  shaders = {}
  Materials.generation = Materials.generation + 1
end

-- A colour style: the body of `vec3 styleColor(vec3 base, float amount)`, as a string or as
-- {body = "...", declarations = "uniform float myValue;"}. `amount` runs from -1 (fully shaded)
-- to 1 (fully lit); the light settings `warm`, `cool`, `warmth`, `shadowDepth`, `coolness` and
-- `saturation` are available. Registering an existing name replaces it.
function Materials.registerColorStyle(name, spec)
  register(Materials.colorStyles, "colour style", name, spec)
end

-- A surface: the body of `vec4 surface(vec4 lit, vec3 corner, vec4 shade, vec2 screen)`, as a
-- string or {body =, declarations =}. `lit` is the facet's lit colour, `corner` how near the pixel
-- is to each edge of its triangle (0 on an edge, above 1 for edges inside a split polygon),
-- `shade.w` a random value per facet, `screen` the pixel position.
function Materials.registerSurface(name, spec)
  register(Materials.surfaces, "surface", name, spec)
end

-- The material for a colour style and surface, or nil and the reason it cannot be made.
function Materials.shader(colorStyle, surface, path)
  path = path or Materials.path
  local key = path .. "|" .. colorStyle .. "|" .. surface
  if shaders[key] then return shaders[key] end
  local style, look = Materials.colorStyles[colorStyle], Materials.surfaces[surface]
  if not style then return nil, "polytrees: unknown colour style " .. tostring(colorStyle) end
  if not look then return nil, "polytrees: unknown surface " .. tostring(surface) end
  local source, problem = template(path)
  if not source then return nil, problem end
  local function splice(text, marker, replacement)
    return (text:gsub(marker, function() return replacement end))
  end
  source = splice(source, "//COLOR_STYLE_DECLARATIONS", style.declarations)
  source = splice(source, "//COLOR_STYLE", style.body)
  source = splice(source, "//SURFACE_DECLARATIONS", look.declarations)
  source = splice(source, "//SURFACE", look.body)
  local ok, shader = pcall(love.graphics.newShader, source)
  if not ok then
    return nil, "polytrees: material " .. colorStyle .. "/" .. surface .. " failed to compile: " .. tostring(shader)
  end
  shaders[key] = shader
  return shader
end

-- The sideways lean of a top-view asset's highest point, as x and y, for a renderer's wind. Still
-- air sways gently both ways on both axes; a wind direction leans everything downwind, and gusts
-- push it further rather than back.
-- `phase` is the asset's own wind phase plus any offset the draw asks for, added rather than folded
-- into a seed, so a batch can hold the asset's part in its mesh and each copy's part per instance.
function Materials.topLean(rendering, phase)
  if not (rendering and rendering.wind) then return 0, 0 end
  local time, strength = rendering.elapsed or 0, rendering.windStrength or 0
  local breezeX = math.sin(time * 1.65 + phase) + math.sin(time * 0.47 + phase * 1.73) * 0.38
  local breezeY = math.sin(time * 1.37 + phase * 1.3) + math.sin(time * 0.41 + phase * 2.1) * 0.38
  local dx, dy = rendering.windDirection or 0, rendering.windDirectionY or 0
  local leanX = breezeX * (1 - math.abs(dx)) * 0.6 + dx * (1 + 0.45 * breezeX)
  local leanY = breezeY * (1 - math.abs(dy)) * 0.6 + dy * (1 + 0.45 * breezeY)
  return leanX * strength * 1.2, leanY * strength * 1.2
end

-- Sends a uniform the shader actually uses; the GLSL compiler drops unused ones.
function Materials.send(shader, name, value)
  if shader:hasUniform(name) then shader:send(name, value) end
end
local send = Materials.send

-- Light, light colours and style values, resent only when the owner or anything it sends changed.
local sent = setmetatable({}, {__mode = "k"})
function Materials.useLighting(shader, owner, stamp, lx, ly, lz, values)
  local record = sent[shader]
  if record and record.owner == owner and record.stamp == stamp and record.version == Lighting.version then
    return
  end
  send(shader, "lightDirection", {lx, ly, lz})
  send(shader, "lightNeutral", Lighting.defaultZ)
  send(shader, "lightGain", Lighting.gain)
  send(shader, "warm", Lighting.warm)
  send(shader, "cool", Lighting.cool)
  send(shader, "warmth", Lighting.warmth)
  send(shader, "shadowDepth", Lighting.shadowDepth)
  send(shader, "coolness", Lighting.coolness)
  send(shader, "saturation", Lighting.saturation)
  for name, value in pairs(values or Materials.values) do send(shader, name, value) end
  sent[shader] = {owner = owner, stamp = stamp, version = Lighting.version}
end

-- The material for assets drawn without a renderer: the current colour style, plain surface,
-- lit from the default direction.
function Materials.default()
  local shader = Materials.shader(Lighting.style, "plain")
  if shader then
    Materials.useLighting(shader, Materials, Materials.generation, Lighting.defaultX, Lighting.defaultY,
      Lighting.defaultZ)
  end
  return shader
end

return Materials
