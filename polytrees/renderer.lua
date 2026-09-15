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

  local shaderPath = options.shaderPath or "polytrees/shaders/wind.glsl"
  local ok, shader = pcall(love.graphics.newShader, shaderPath)
  if ok then
    self.windShader = shader
  else
    self.windEnabled = false
    self.shaderError = tostring(shader)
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
  self.windEnabled = not not enabled and self.windShader ~= nil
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

function Renderer:draw(object, x, groundY, options)
  options = options or {}
  object:draw(x, groundY, options.selected, options.scale, {
    windShader = self.windEnabled and not self.pixelMode and self.windShader or nil,
    pixelWind = self.windEnabled and self.pixelMode,
    pixelGrid = self.pixelGrid,
    windStrength = self.windStrength,
    windDirection = self.windDirection,
    elapsed = self.elapsed,
  })
end

return Renderer
