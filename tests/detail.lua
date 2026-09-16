-- Detail changes how finely an asset is built, never what it is: a log lies the same way, a rock
-- pile keeps its stones where they were, a crystal cluster points the same way. Values that decide
-- an asset's shape have to be drawn before anything whose count follows the detail, or the random
-- numbers shift underneath them.
local PolyTrees = require("polytrees")

-- The middle of the drawn pixels and the angle of their long axis, which is what a change of
-- orientation shows up in.
local function shape(data)
  local sumX, sumY, count = 0, 0, 0
  for y = 0, data:getHeight() - 1 do
    for x = 0, data:getWidth() - 1 do
      local _, _, _, alpha = data:getPixel(x, y)
      if alpha > 0.5 then sumX, sumY, count = sumX + x, sumY + y, count + 1 end
    end
  end
  if count < 20 then return nil end
  local midX, midY = sumX / count, sumY / count
  local xx, yy, xy = 0, 0, 0
  for y = 0, data:getHeight() - 1 do
    for x = 0, data:getWidth() - 1 do
      local _, _, _, alpha = data:getPixel(x, y)
      if alpha > 0.5 then
        local dx, dy = x - midX, y - midY
        xx, yy, xy = xx + dx * dx, yy + dy * dy, xy + dx * dy
      end
    end
  end
  -- The long axis of that spread, as an angle folded into half a turn (a log end over end is the
  -- same log).
  return midX, midY, 0.5 * math.atan2(2 * xy, xx - yy) % math.pi
end

local function apart(a, b)
  local difference = math.abs(a - b) % math.pi
  return math.min(difference, math.pi - difference)
end

return function(Tests)
  Tests.case("detail keeps an asset's shape", function(H)
    local renderer = PolyTrees.newRenderer({windEnabled = false})
    local cases = {
      {"top log", function() return PolyTrees.newLog({seed = 4, view = "top", shadow = false}) end},
      {"top mossy log", function() return PolyTrees.newLog({seed = 9, view = "top", moss = 0.9, shadow = false}) end},
      -- Without rubble: how many small stones lie at the foot follows the detail on purpose, as
      -- blades and petals do, so it is the body of the asset that has to hold still.
      {"top rock pile", function() return PolyTrees.newRock({seed = 6, pieces = 4, view = "top", rubble = 0, shadow = false}) end},
      {"rock pile", function() return PolyTrees.newRock({seed = 6, pieces = 4, rubble = 0, shadow = false}) end},
      {"top mineral", function() return PolyTrees.newMineral({seed = 3, crystals = 5, view = "top", rubble = 0, shadow = false}) end},
    }
    local worstTurn, worstShift = 0, 0
    for _, case in ipairs(cases) do
      local name, make = case[1], case[2]
      local first
      for _, detail in ipairs({0.5, 1, 2}) do
        PolyTrees.setDetail(detail)
        local asset = make()
        local data = H.image(320, 320, function() renderer:draw(asset, 160, 230, {scale = 1.4}) end)
        local midX, midY, angle = shape(data)
        assert(midX, name .. " drew almost nothing at detail " .. detail)
        if not first then
          first = {midX, midY, angle}
        else
          local turn = apart(angle, first[3])
          local shift = math.max(math.abs(midX - first[1]), math.abs(midY - first[2]))
          worstTurn, worstShift = math.max(worstTurn, turn), math.max(worstShift, shift)
          assert(turn < 0.2, string.format("%s turns %.0f degrees at detail %s",
            name, math.deg(turn), detail))
          assert(shift < 12, string.format("%s moves %.1f px at detail %s", name, shift, detail))
        end
      end
    end
    PolyTrees.setDetail(1)
    return string.format("worst %.0f degrees, %.1f px", math.deg(worstTurn), worstShift)
  end)
end
