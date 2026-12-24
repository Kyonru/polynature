-- Boot the emitted game and draw once. Fail immediately on a LÖVE error.
function love.errorhandler(message)
  print(debug.traceback(tostring(message), 2))
  return function() return 1 end
end

require("flat")
local draw = love.draw

function love.draw()
  draw()
  love.event.quit()
end
