-- Wind and touch: a crown sways in layers rather than as one sheet, plants lean away from whatever
-- passes them, stone ignores it, and a burst fades out.
local PolyTrees = require("polytrees")

return function(Tests)
  Tests.case("crown clumps sway apart", function(H)
    local renderer = PolyTrees.newRenderer({windStrength = 4})
    local tree = PolyTrees.new({species = "oak", seed = 5, shadow = false})
    local function halves(time)
      renderer.elapsed = time
      local data = H.image(420, 360, function() renderer:draw(tree, 210, 330, {scale = 1.6}) end)
      local left, leftCount, right, rightCount = 0, 0, 0, 0
      for y = 40, 200 do
        for x = 0, 419 do
          local _, _, _, alpha = data:getPixel(x, y)
          if alpha > 0.5 then
            if x < 210 then left, leftCount = left + x, leftCount + 1
            else right, rightCount = right + x, rightCount + 1 end
          end
        end
      end
      return left / math.max(1, leftCount), right / math.max(1, rightCount)
    end
    local leftStart, rightStart = halves(0)
    local worst = 0
    for step = 1, 8 do
      local left, right = halves(step * 0.31)
      worst = math.max(worst, math.abs((left - leftStart) - (right - rightStart)))
    end
    assert(worst > 0.5, "the crown still sways as one sheet")
    return string.format("halves drift %.2f px apart", worst)
  end)

  Tests.case("plants lean away from a passer-by", function(H)
    local renderer = PolyTrees.newRenderer({windEnabled = false})
    local cases = {
      {"grass", PolyTrees.newGrass({seed = 3, shadow = false}), true},
      {"flower", PolyTrees.newFlower({seed = 3, shadow = false, flowers = 1}), true},
      {"tree", PolyTrees.new({species = "oak", seed = 3, shadow = false}), true},
      {"rock", PolyTrees.newRock({seed = 3, shadow = false}), false},
      {"top grass", PolyTrees.newGrass({seed = 3, shadow = false, view = "top"}), true},
    }
    for _, case in ipairs(cases) do
      local name, asset, bends = case[1], case[2], case[3]
      local y = asset.view == "top" and 150 or 260
      local function centre(pushers)
        renderer:setPushers(pushers)
        return H.centre(H.image(400, 300, function() renderer:draw(asset, 200, y, {scale = 1.2}) end))
      end
      local still = centre({})
      local fromLeft = centre({{x = 150, y = y, radius = 120, strength = 20}})
      local fromRight = centre({{x = 250, y = y, radius = 120, strength = 20}})
      if bends then
        assert(fromLeft > still and fromRight < still,
          name .. " does not lean away from what passes it")
      else
        assert(H.near(fromLeft, still, 0.001) and H.near(fromRight, still, 0.001),
          name .. " should not move")
      end
    end
    renderer:setPushers({})
    return "plants bend, stone stays"
  end)

  Tests.case("a burst fades out", function()
    local renderer = PolyTrees.newRenderer({})
    renderer:addImpulse({x = 100, y = 100, duration = 0.5})
    assert(#renderer.impulses == 1, "the burst was not added")
    renderer:update(0.3)
    assert(#renderer.impulses == 1, "the burst faded too early")
    renderer:update(0.3)
    assert(#renderer.impulses == 0, "the burst never faded")
    return "added, held, faded"
  end)
end
