-- Sprite sheets: the cells hold every asset and frame, the frames describe themselves, and the
-- sheet saves.
local PolyTrees = require("polytrees")

return function(Tests)
  Tests.case("sprite sheets lay out and save", function()
    local renderer = PolyTrees.newRenderer({windStrength = 4})
    local assets = {
      PolyTrees.new({species = "oak", seed = 2}),
      PolyTrees.newRock({seed = 4, pieces = 3}),
      PolyTrees.newFlower({seed = 5}),
    }
    local still = PolyTrees.newSheet({assets = assets, renderer = renderer})
    assert(#still.frames == 3, "a still sheet should hold one frame per asset")
    assert(still.image:getWidth() == still.columns * still.cellWidth, "the sheet is not its cells wide")

    local animated = PolyTrees.newSheet({assets = assets, renderer = renderer, frames = 4, frameTime = 0.4})
    assert(#animated.frames == 12, "an animated sheet should hold every frame")
    assert(animated.columns == 4 and animated.rows == 3, "wind frames should lie one asset per row")

    -- Every frame has something in it, and its origin sits inside its cell.
    for _, frame in ipairs(animated.frames) do
      local filled = 0
      for y = frame.y, frame.y + frame.height - 1, 2 do
        for x = frame.x, frame.x + frame.width - 1, 2 do
          local _, _, _, alpha = animated.image:getPixel(x, y)
          if alpha > 0.5 then filled = filled + 1 end
        end
      end
      assert(filled > 20, "a sheet frame came out empty")
      assert(frame.originX >= 0 and frame.originX <= frame.width, "a frame's origin sits outside its cell")
      assert(frame.originY >= 0 and frame.originY <= frame.height, "a frame's origin sits outside its cell")
    end

    local pixel = PolyTrees.newSheet({assets = assets, renderer = renderer, pixelScale = 3})
    assert(pixel.cellWidth % 3 == 0 and pixel.cellHeight % 3 == 0,
      "pixel-art cells should be whole pixels across")

    local description = animated:describe()
    local counted = select(2, description:gsub('"asset":', ""))
    assert(counted == #animated.frames, "the description should list every frame")

    local path = animated:save("polytrees-test-sheet.png")
    assert(love.filesystem.getInfo("polytrees-test-sheet.png"), "the sheet did not save")
    love.filesystem.remove("polytrees-test-sheet.png")
    assert(type(path) == "string" and path:find("polytrees%-test%-sheet"), "save should return the path")
    return string.format("%d frames, cells %dx%d", #animated.frames, animated.cellWidth, animated.cellHeight)
  end)
end
