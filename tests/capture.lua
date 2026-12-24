-- Runs only in the disposable copy of the built example, never in the game.
function love.errorhandler(message)
  print(debug.traceback(tostring(message), 2))
  return function() return 1 end
end

require("demo")
local draw = love.draw
local update = love.update
local frame = 0

function love.update()
  if frame == 1 then update(13) end
end

function love.draw()
  draw()
  frame = frame + 1
  if frame <= 2 then
    local name = frame == 1 and "island.png" or "orbit.png"
    love.graphics.captureScreenshot(function(pixels)
      local png = pixels:encode("png")
      local path = love.filesystem.getSource() .. "/" .. name
      local file = assert(io.open(path, "wb"))
      file:write(png:getString())
      file:close()
      if name == "orbit.png" then love.event.quit() end
    end)
  end
end
