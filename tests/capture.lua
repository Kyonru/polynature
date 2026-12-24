-- Runs only in the disposable copy of the built example, never in the game.
function love.errorhandler(message)
  print(debug.traceback(tostring(message), 2))
  return function() return 1 end
end

require("demo")
local draw = love.draw
local update = love.update
local frame = 0

-- Render a fixed comparison in the same daylight and camera for both paths.
local function compare()
  local Trees = require("polytrees")
  local Nature = require("polytrees3d")
  local Scene3D = require("tuascene3d")
  local world = Scene3D.world({lighting = "daylight"})
  local camera = Scene3D.camera({projection = "perspective", fovY = math.rad(37)})
  local w, h = love.graphics.getDimensions()
  camera:setViewport(0, 0, w, h)
  camera:lookAt({x = 0, y = 2.5, z = -7}, {x = 0, y = 1.5, z = 0})
  world.sun:setDirection({x = 0.7, y = -0.85, z = 0.45})
  local old = Trees.newTree({species = "pine", seed = 42, view = "top"})
  local converted = Nature.mesh(old, {pixelsPerUnit = old.maxHeight / 3})
  local native = Nature.newTree({species = "pine", seed = 42, height = 3})
  local function place(mesh, x)
    world:addModel({parts = {{mesh = mesh}}}, {position = {x = x, y = 0, z = 0}})
  end
  local right = camera:project({x = 1, y = 0, z = 0}).x > w/2 and 1.6 or -1.6
  place(converted, -right)
  place(native, right)
  love.graphics.clear(0.84, 0.93, 0.91)
  world:draw(camera, "solid")
  world:release()
  native:release()
  converted:release()
end

function love.update()
  if frame == 1 then update(13) end
end

function love.draw()
  frame = frame + 1
  if frame == 3 then compare() else draw() end
  if frame <= 3 then
    local name = ({"island.png", "orbit.png", "pines.png"})[frame]
    love.graphics.captureScreenshot(function(pixels)
      local png = pixels:encode("png")
      local path = love.filesystem.getSource() .. "/" .. name
      local file = assert(io.open(path, "wb"))
      file:write(png:getString())
      file:close()
      if name == "pines.png" then love.event.quit() end
    end)
  end
end
