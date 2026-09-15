-- Renderer: shared drawing state for any number of assets. It holds the wind, the light and the
-- colour style and surface, and draws each asset with the matching material (see materials.lua).
-- Wind and light are shader uniforms, so changing either costs nothing per asset.
local Lighting = require("polytrees.lighting")
local Materials = require("polytrees.materials")
local Theme = require("polytrees.theme")

local Renderer = {}
Renderer.__index = Renderer

function Renderer.new(options)
  options = options or {}
  local self = setmetatable({}, Renderer)
  self.elapsed = 0
  self.windStrength = options.windStrength or 3.2
  self.windEnabled = options.windEnabled ~= false
  self.pixelMode = options.pixelMode or false
  self.pixelGrid = options.pixelGrid or 3
  self.windDirection = math.max(-1, math.min(1, options.windDirection or 0))
  self.shaderPath = options.shaderPath
  -- nil follows PolyTrees.setColorStyle.
  self.colorStyle = options.colorStyle
  self.surface = options.surface or "plain"
  -- Values for the colour style's and surface's own uniforms, starting from the built-in defaults.
  self.styleValues = {}
  for name, value in pairs(Materials.values) do self.styleValues[name] = value end
  for name, value in pairs(options.styleValues or {}) do self.styleValues[name] = value end
  self.lightStamp = 0
  local light = options.light or {}
  self:setLight(light.x or light[1] or Lighting.defaultX, light.y or light[2] or Lighting.defaultY,
    light.z or light[3] or Lighting.defaultZ)
  if not self:getMaterial() then self.windEnabled = false end
  return self
end

-- The material for this renderer's colour style and surface, or nil and the reason it failed
-- (also kept in `shaderError`).
function Renderer:getMaterial()
  local style = self.colorStyle or Lighting.style
  if self.materialStyle ~= style or self.materialSurface ~= self.surface
      or self.materialGeneration ~= Materials.generation then
    self.material, self.shaderError = Materials.shader(style, self.surface, self.shaderPath)
    self.materialStyle, self.materialSurface = style, self.surface
    self.materialGeneration = Materials.generation
  end
  return self.material, self.shaderError
end

function Renderer:update(dt)
  self.elapsed = self.elapsed + dt
end

function Renderer:setPixelMode(enabled)
  self.pixelMode = not not enabled
end

function Renderer:setWindEnabled(enabled)
  self.windEnabled = not not enabled and self:getMaterial() ~= nil
end

function Renderer:toggleWind()
  self:setWindEnabled(not self.windEnabled)
end

function Renderer:setWindStrength(strength)
  self.windStrength = math.max(0, math.min(12, strength))
end

-- -1 to 1: which way the wind blows. 0 sways evenly both ways; otherwise everything leans that
-- way, as far as the size says, and gusts push it further.
function Renderer:setWindDirection(direction)
  self.windDirection = math.max(-1, math.min(1, direction))
end

-- Where the light comes from, as a direction in screen space: x right, y down, z towards the
-- viewer. Only the direction counts, not the length. The default is up and to the left, in front.
-- Free to change every frame.
function Renderer:setLight(x, y, z)
  self.lightX, self.lightY, self.lightZ = Lighting.unit(x, y, z)
  self.lightStamp = self.lightStamp + 1
end

function Renderer:getLight()
  return self.lightX, self.lightY, self.lightZ
end

-- This renderer's colour style, or nil to follow PolyTrees.setColorStyle.
function Renderer:setColorStyle(style)
  assert(style == nil or Materials.colorStyles[style], "polytrees: unknown colour style " .. tostring(style))
  self.colorStyle = style
end

function Renderer:getColorStyle()
  return self.colorStyle or Lighting.style
end

-- What a lit pixel finally looks like: "plain", "facets" (a line along every facet edge), or a
-- surface registered with PolyTrees.registerSurface.
function Renderer:setSurface(surface)
  assert(Materials.surfaces[surface], "polytrees: unknown surface " .. tostring(surface))
  self.surface = surface
end

function Renderer:getSurface()
  return self.surface
end

-- A value for a colour style's or surface's uniform, such as toonBands, outlineColor or
-- outlineWidth, or one a custom style declares. Free to change every frame.
function Renderer:setStyleValue(name, value)
  self.styleValues[name] = value
  self.lightStamp = self.lightStamp + 1
end

function Renderer:getStyleValue(name)
  return self.styleValues[name]
end

-- A colour grade for everything this renderer draws: {saturation =, brightness =, tint = {r, g, b},
-- tintAmount =}. Missing fields go back to no change (1, 1, white, 0). Free to change every frame,
-- for a dusk or a storm.
function Renderer:setGrade(grade)
  grade = grade or {}
  local tint = grade.tint or {1, 1, 1}
  self:setStyleValue("gradeSaturation", grade.saturation or 1)
  self:setStyleValue("gradeBrightness", grade.brightness or 1)
  self:setStyleValue("gradeTint", {tint[1], tint[2], tint[3]})
  self:setStyleValue("gradeTintAmount", grade.tintAmount or 0)
end

-- The light's colours for the rich and toon styles: {warm = {r, g, b}, cool = {r, g, b}, warmth =,
-- shadowDepth =, coolness =, saturation =}. Only the fields given change.
function Renderer:setLightColors(colors)
  for _, name in ipairs({"warm", "cool"}) do
    local color = colors[name]
    if color then self:setStyleValue(name, {color[1], color[2], color[3]}) end
  end
  for _, name in ipairs({"warmth", "shadowDepth", "coolness", "saturation"}) do
    if colors[name] then self:setStyleValue(name, colors[name]) end
  end
end

-- A theme's light colours and grade (a preset name, a table, or nil for the defaults). Assets take
-- the same theme as their `theme` option for their own colours.
function Renderer:setTheme(theme)
  theme = theme and Theme.new(theme) or {}
  self:setLightColors({warm = theme.warm or Lighting.warm, cool = theme.cool or Lighting.cool})
  self:setGrade(theme.grade)
  self.theme = theme.isTheme and theme or nil
end

function Renderer:draw(object, x, groundY, options)
  options = options or {}
  local material = self:getMaterial()
  if material then
    Materials.useLighting(material, self, self.lightStamp, self.lightX, self.lightY, self.lightZ, self.styleValues)
  end
  object:draw(x, groundY, options.scale, {
    material = material,
    wind = self.windEnabled,
    pixelWind = self.windEnabled and self.pixelMode,
    pixelGrid = self.pixelGrid,
    windStrength = self.windStrength,
    windDirection = self.windDirection,
    elapsed = self.elapsed,
  })
end

return Renderer
