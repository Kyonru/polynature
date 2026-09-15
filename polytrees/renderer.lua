local Lighting = require("polytrees.lighting")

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
  local light = options.light or {}
  self:setLight(light.x or light[1] or Lighting.defaultX, light.y or light[2] or Lighting.defaultY,
    light.z or light[3] or Lighting.defaultZ)

  local shaderPath = options.shaderPath or "polytrees/shaders/wind.glsl"
  local ok, shader = pcall(love.graphics.newShader, shaderPath)
  -- Bends tree crowns and flower stems on the GPU; see shaders/bend.glsl.
  local bendPath = options.bendShaderPath or "polytrees/shaders/bend.glsl"
  local bendOk, bend = pcall(love.graphics.newShader, bendPath)
  if ok and bendOk then
    self.windShader, self.bendShader = shader, bend
  else
    self.windEnabled = false
    self.shaderError = tostring(ok and bend or shader)
  end
  return self
end

function Renderer:update(dt)
  self.elapsed = self.elapsed + dt
end

function Renderer:setPixelMode(enabled)
  self.pixelMode = not not enabled
end

function Renderer:setWindEnabled(enabled)
  self.windEnabled = not not enabled and self.windShader ~= nil and self.bendShader ~= nil
end

function Renderer:toggleWind()
  self:setWindEnabled(not self.windEnabled)
end

function Renderer:setWindStrength(strength)
  self.windStrength = math.max(0, math.min(12, strength))
end

-- -1 to 1: which way the wind blows. 0 sways evenly both ways; otherwise everything leans that
-- way, as far as the size says, and gusts push it further.
-- Where the light comes from, as a direction in screen space: x right, y down, z towards the
-- viewer. Only the direction counts, not the length. The default is up and to the left, in front.
function Renderer:setLight(x, y, z)
  self.lightX, self.lightY, self.lightZ = Lighting.unit(x, y, z)
end

function Renderer:getLight()
  return self.lightX, self.lightY, self.lightZ
end

function Renderer:setWindDirection(direction)
  self.windDirection = math.max(-1, math.min(1, direction))
end

function Renderer:draw(object, x, groundY, options)
  options = options or {}
  -- Relit only when this renderer's light differs from the one the object was last lit by, so a
  -- still light costs nothing and a moving one recolours each object once per change.
  if object.relight and (object.lightX ~= self.lightX or object.lightY ~= self.lightY
      or object.lightZ ~= self.lightZ or object.lightVersion ~= Lighting.version) then
    object:relight(self.lightX, self.lightY, self.lightZ)
    object.lightX, object.lightY, object.lightZ = self.lightX, self.lightY, self.lightZ
    object.lightVersion = Lighting.version
  end
  object:draw(x, groundY, options.selected, options.scale, {
    windShader = self.windEnabled and not self.pixelMode and self.windShader or nil,
    bendShader = self.windEnabled and self.bendShader or nil,
    pixelWind = self.windEnabled and self.pixelMode,
    pixelGrid = self.pixelGrid,
    windStrength = self.windStrength,
    windDirection = self.windDirection,
    elapsed = self.elapsed,
  })
end

return Renderer
