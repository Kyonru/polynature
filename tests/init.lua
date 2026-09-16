-- The kit's checks. Run them from the parent directory with:
--
--   love trees --test
--
-- Every case draws with LÖVE, so the suite needs a window; it closes itself when it finishes and
-- exits non-zero if anything failed, which is what a build server wants. A case registers itself
-- with Tests.case(name, run); `run` takes the helpers below, fails by raising (assert), and may
-- return a string to print beside its name.
local Tests = {}

Tests.cases = {}

function Tests.case(name, run)
  Tests.cases[#Tests.cases + 1] = {name = name, run = run}
end

local Helpers = {}

-- Draws into an off-screen canvas and returns its pixels.
function Helpers.image(width, height, draw)
  local canvas = love.graphics.newCanvas(width, height)
  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.origin()
  draw()
  love.graphics.pop()
  return canvas:newImageData()
end

-- How many pixels of two images differ by more than `tolerance`, and how many either covers.
function Helpers.differing(a, b, tolerance)
  local differing, covered = 0, 0
  local width, height = a:getWidth(), a:getHeight()
  for y = 0, height - 1 do
    for x = 0, width - 1 do
      local r1, g1, b1, a1 = a:getPixel(x, y)
      local r2, g2, b2, a2 = b:getPixel(x, y)
      if a1 > 0 or a2 > 0 then
        covered = covered + 1
        local worst = math.max(math.abs(r1 - r2), math.abs(g1 - g2), math.abs(b1 - b2), math.abs(a1 - a2))
        if worst > (tolerance or 2 / 255) then differing = differing + 1 end
      end
    end
  end
  return differing, covered
end

-- The middle of everything drawn, and how many pixels that is.
function Helpers.centre(data)
  local sumX, sumY, count = 0, 0, 0
  for y = 0, data:getHeight() - 1 do
    for x = 0, data:getWidth() - 1 do
      local _, _, _, alpha = data:getPixel(x, y)
      if alpha > 0.5 then sumX, sumY, count = sumX + x, sumY + y, count + 1 end
    end
  end
  if count == 0 then return 0, 0, 0 end
  return sumX / count, sumY / count, count
end

function Helpers.near(a, b, allowed)
  return math.abs(a - b) <= (allowed or 0.001)
end

for _, name in ipairs({"lighting", "styles", "scatter", "batch", "wind", "sheet", "detail", "options"}) do
  require("tests." .. name)(Tests)
end

-- Sets up love.load to run every case and quit.
return function()
  function love.load()
    local failed, started = 0, love.timer.getTime()
    for _, case in ipairs(Tests.cases) do
      local ok, result = pcall(case.run, Helpers)
      if ok then
        print(string.format("ok    %-28s %s", case.name, type(result) == "string" and result or ""))
      else
        failed = failed + 1
        print(string.format("FAIL  %-28s %s", case.name, tostring(result)))
      end
    end
    print(string.format("%d of %d checks passed in %.1fs", #Tests.cases - failed, #Tests.cases,
      love.timer.getTime() - started))
    love.event.quit(failed == 0 and 0 or 1)
  end

  function love.draw() end
end
