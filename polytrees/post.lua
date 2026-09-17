-- Post effects: whole-image effects run over a canvas of drawn assets, such as silhouette outlines
-- or an oil-painting filter. Assets usually go to a canvas anyway (a pixel-art layer, say); a post
-- chain runs its effects over that canvas in order and draws the result. Canvases hold
-- premultiplied colour, as LÖVE draws into them, and should be cleared to transparent so effects
-- can find the assets' silhouettes.
local Post = {}
Post.__index = Post

-- Every effect's code is the body of LÖVE's `effect` function, with `tex` the image so far, `uv`
-- the texture coordinate, `screen` the pixel position and `texelSize` the size of one texel.
Post.effects = {
  -- A line around every silhouette, `outlineWidth` texels wide, in `outlineColor`.
  outline = {
    declarations = "uniform vec4 outlineColor;\nuniform float outlineWidth;",
    body = [[
    // Pixels under half coverage (soft shadows, antialiased fringes) count as empty, so only
    // solid silhouettes get a line.
    vec4 here = Texel(tex, uv);
    float solid = smoothstep(0.4, 0.6, here.a);
    float around = 0.0;
    for (int ring = 1; ring <= 2; ring++) {
        vec2 reach = texelSize * max(outlineWidth, 1.0) * float(ring) * 0.5;
        around = max(around, smoothstep(0.4, 0.6, Texel(tex, uv + vec2(reach.x, 0.0)).a));
        around = max(around, smoothstep(0.4, 0.6, Texel(tex, uv - vec2(reach.x, 0.0)).a));
        around = max(around, smoothstep(0.4, 0.6, Texel(tex, uv + vec2(0.0, reach.y)).a));
        around = max(around, smoothstep(0.4, 0.6, Texel(tex, uv - vec2(0.0, reach.y)).a));
        around = max(around, smoothstep(0.4, 0.6, Texel(tex, uv + reach).a));
        around = max(around, smoothstep(0.4, 0.6, Texel(tex, uv - reach).a));
        around = max(around, smoothstep(0.4, 0.6, Texel(tex, uv + vec2(reach.x, -reach.y)).a));
        around = max(around, smoothstep(0.4, 0.6, Texel(tex, uv + vec2(-reach.x, reach.y)).a));
    }
    float edge = clamp(around - solid, 0.0, 1.0) * outlineColor.a;
    return here * (1.0 - edge) + vec4(outlineColor.rgb, 1.0) * edge;
]],
    values = {outlineColor = {0.05, 0.06, 0.08, 1}, outlineWidth = 1},
  },
  -- Oil paint: a Kuwahara filter, which evens colour into flat strokes while keeping edges, over
  -- `paintRadius` texels (1 to 4), with a little `paintGrain`, like canvas under the paint.
  paint = {
    declarations = "uniform float paintRadius;\nuniform float paintGrain;",
    body = [[
    // Each quadrant's mean and variance use colour without its alpha, weighted by coverage, so
    // transparent pixels beside a thin trunk do not wash it out; the pixel keeps its own alpha,
    // so silhouettes stay exactly where they were.
    int radius = int(clamp(paintRadius, 1.0, 4.0));
    vec4 here = Texel(tex, uv);
    vec3 c0 = vec3(0.0), c1 = vec3(0.0), c2 = vec3(0.0), c3 = vec3(0.0);
    vec3 q0 = vec3(0.0), q1 = vec3(0.0), q2 = vec3(0.0), q3 = vec3(0.0);
    float w0 = 0.0, w1 = 0.0, w2 = 0.0, w3 = 0.0;
    for (int j = 0; j <= 4; j++) {
        for (int i = 0; i <= 4; i++) {
            if (i > radius || j > radius) continue;
            vec2 o = vec2(float(i), float(j)) * texelSize;
            vec4 a = Texel(tex, uv - o);
            c0 += a.rgb; q0 += a.rgb * a.rgb / max(a.a, 0.0001); w0 += a.a;
            vec4 b = Texel(tex, uv + vec2(o.x, -o.y));
            c1 += b.rgb; q1 += b.rgb * b.rgb / max(b.a, 0.0001); w1 += b.a;
            vec4 c = Texel(tex, uv + vec2(-o.x, o.y));
            c2 += c.rgb; q2 += c.rgb * c.rgb / max(c.a, 0.0001); w2 += c.a;
            vec4 d = Texel(tex, uv + o);
            c3 += d.rgb; q3 += d.rgb * d.rgb / max(d.a, 0.0001); w3 += d.a;
        }
    }
    vec3 m0 = c0 / max(w0, 0.0001), m1 = c1 / max(w1, 0.0001), m2 = c2 / max(w2, 0.0001), m3 = c3 / max(w3, 0.0001);
    float v0 = w0 < 0.001 ? 1e9 : dot(q0 / w0 - m0 * m0, vec3(1.0));
    float v1 = w1 < 0.001 ? 1e9 : dot(q1 / w1 - m1 * m1, vec3(1.0));
    float v2 = w2 < 0.001 ? 1e9 : dot(q2 / w2 - m2 * m2, vec3(1.0));
    float v3 = w3 < 0.001 ? 1e9 : dot(q3 / w3 - m3 * m3, vec3(1.0));
    vec3 painted = m0;
    float best = v0;
    if (v1 < best) { best = v1; painted = m1; }
    if (v2 < best) { best = v2; painted = m2; }
    if (v3 < best) { painted = m3; }
    float grain = fract(sin(dot(screen, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
    painted += grain * paintGrain;
    return vec4(clamp(painted, 0.0, 1.0) * here.a, here.a);
]],
    values = {paintRadius = 3, paintGrain = 0.05},
  },
  -- Ordered dithering: colour cut to `ditherLevels` steps, with a four by four pattern deciding
  -- which way each pixel rounds, so what would be a band of one colour becomes a weave of two.
  -- `ditherScale` is how many screen pixels one cell of that pattern covers, so the weave can be
  -- kept coarse enough to see when the image is not already pixellated.
  dither = {
    declarations = "uniform float ditherLevels;\nuniform float ditherScale;\n"
      .. "float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }",
    body = [[
    // Colour is taken out of its coverage before it is cut and put back after, so a soft edge is
    // dithered by its colour rather than by how transparent it happens to be.
    vec4 here = Texel(tex, uv);
    float cover = max(here.a, 0.0001);
    vec3 straight = here.rgb / cover;
    vec2 cell = screen / max(ditherScale, 1.0);
    float threshold = bayer2(0.5 * cell) * 0.25 + bayer2(cell);
    float steps = max(ditherLevels, 2.0) - 1.0;
    vec3 stepped = floor(straight * steps + threshold) / steps;
    return vec4(clamp(stepped, 0.0, 1.0) * here.a, here.a);
]],
    values = {ditherLevels = 4, ditherScale = 2},
  },
  -- The same cut without the pattern: flat bands of colour, `posterizeLevels` of them.
  posterize = {
    declarations = "uniform float posterizeLevels;",
    body = [[
    vec4 here = Texel(tex, uv);
    float cover = max(here.a, 0.0001);
    vec3 straight = here.rgb / cover;
    float steps = max(posterizeLevels, 2.0) - 1.0;
    vec3 stepped = floor(straight * steps + 0.5) / steps;
    return vec4(clamp(stepped, 0.0, 1.0) * here.a, here.a);
]],
    values = {posterizeLevels = 5},
  },
}

local shaders = {}

-- A custom effect: {body = "...", declarations = "uniform float myValue;", values = {myValue = 1}}.
-- The body is the inside of LÖVE's `vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen)`;
-- `texelSize` is available, and colours are premultiplied. Registering an existing name replaces it.
function Post.register(name, spec)
  assert(type(name) == "string" and name ~= "", "polytrees: a post effect needs a name")
  assert(type(spec) == "table" and type(spec.body) == "string", "polytrees: a post effect needs a GLSL body")
  Post.effects[name] = {body = spec.body, declarations = spec.declarations or "", values = spec.values or {}}
  shaders[name] = nil
end

local function shaderFor(name)
  if shaders[name] then return shaders[name] end
  local effect = Post.effects[name]
  assert(effect, "polytrees: unknown post effect " .. tostring(name))
  local source = "uniform vec2 texelSize;\n" .. effect.declarations
    .. "\nvec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen) {\n" .. effect.body .. "}\n"
  local ok, shader = pcall(love.graphics.newShader, source)
  assert(ok, "polytrees: post effect " .. name .. " failed to compile: " .. tostring(shader))
  shaders[name] = shader
  return shader
end

-- A chain of effects, run in order: names, or {name, {value = ...}} to set an effect's values.
function Post.new(chain)
  local self = setmetatable({steps = {}, buffers = {}}, Post)
  for _, entry in ipairs(chain or {}) do
    local name, overrides = entry, {}
    if type(entry) == "table" then name, overrides = entry[1], entry[2] or {} end
    local effect = Post.effects[name]
    assert(effect, "polytrees: unknown post effect " .. tostring(name))
    local values = {}
    for key, value in pairs(effect.values) do values[key] = value end
    for key, value in pairs(overrides) do values[key] = value end
    self.steps[#self.steps + 1] = {name = name, values = values}
  end
  return self
end

-- Sets a value on every effect in the chain that has it, such as outlineColor or paintRadius.
function Post:setValue(name, value)
  for _, step in ipairs(self.steps) do
    if Post.effects[step.name].values[name] ~= nil or step.values[name] ~= nil then step.values[name] = value end
  end
end

local function buffer(self, index, width, height)
  local canvas = self.buffers[index]
  if not canvas or canvas:getWidth() ~= width or canvas:getHeight() ~= height then
    canvas = love.graphics.newCanvas(width, height)
    canvas:setFilter("nearest", "nearest")
    self.buffers[index] = canvas
  end
  return canvas
end

-- Runs the chain over `source`, a canvas, and draws the result at (x, y) with scale (sx, sy)
-- into whatever is being drawn to, under the current transform.
function Post:apply(source, x, y, sx, sy)
  local width, height = source:getDimensions()
  local input = source
  love.graphics.push("all")
  love.graphics.origin()
  love.graphics.setBlendMode("replace", "premultiplied")
  love.graphics.setColor(1, 1, 1, 1)
  for index, step in ipairs(self.steps) do
    local output = buffer(self, index % 2 + 1, width, height)
    love.graphics.setCanvas(output)
    love.graphics.clear(0, 0, 0, 0)
    local shader = shaderFor(step.name)
    if shader:hasUniform("texelSize") then shader:send("texelSize", {1 / width, 1 / height}) end
    for name, value in pairs(step.values) do
      if shader:hasUniform(name) then shader:send(name, value) end
    end
    love.graphics.setShader(shader)
    love.graphics.draw(input, 0, 0)
    input = output
  end
  love.graphics.pop()
  love.graphics.push("all")
  love.graphics.setBlendMode("alpha", "premultiplied")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(input, x or 0, y or 0, 0, sx or 1, sy or sx or 1)
  love.graphics.pop()
end

return Post
