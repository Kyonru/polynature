-- Scattered scenes: the same options always give the same scene, nothing grows inside an avoid
-- circle or outside a mask, custom biomes register, and bad input is refused.
local PolyTrees = require("polytrees")

local function fingerprint(scene)
  local parts = {}
  for index, entry in ipairs(scene.entries) do
    parts[index] = string.format("%s@%.3f,%.3f*%.3f", entry.name, entry.x, entry.y, entry.scale)
  end
  return table.concat(parts, "|")
end

return function(Tests)
  Tests.case("scatter repeats itself", function()
    local counts = {}
    for _, view in ipairs({"side", "top"}) do
      for _, biome in ipairs(PolyTrees.biomes) do
        local options = {biome = biome, seed = 5, width = 1200, height = view == "top" and 500 or 80, view = view}
        local first, second = PolyTrees.scatter(options), PolyTrees.scatter(options)
        assert(#first.entries > 0, biome .. " from the " .. view .. " is empty")
        assert(fingerprint(first) == fingerprint(second), biome .. " from the " .. view .. " is not repeatable")
        counts[#counts + 1] = #first.entries
      end
    end
    local total = 0
    for _, count in ipairs(counts) do total = total + count end
    return string.format("%d scenes, %d assets", #counts, total)
  end)

  Tests.case("scatter keeps ground clear", function()
    local avoid = {x = 300, y = 200, radius = 120}
    local scene = PolyTrees.scatter({biome = "meadow", width = 600, height = 400, view = "top",
      avoid = {avoid}, mask = function(x) return x < 520 end})
    assert(#scene.entries > 0, "nothing grew at all")
    for _, entry in ipairs(scene.entries) do
      local dx, dy = entry.x - avoid.x, entry.y - avoid.y
      assert(dx * dx + dy * dy >= avoid.radius ^ 2, "an asset grew inside the avoid circle")
      assert(entry.x < 520, "an asset grew where the mask forbids it")
    end
    return #scene.entries .. " assets placed"
  end)

  Tests.case("biomes register and validate", function()
    PolyTrees.registerBiome("testOrchard", {density = 0.8, entries = {
      {kind = "tree", species = "maple", weight = 2, spacing = 110, scale = {0.9, 1}},
      {kind = "flower", weight = 5, spacing = 24, scale = {0.5, 0.7}, clump = {3, 5}, options = {style = "daisy"}},
    }})
    assert(#PolyTrees.scatter({biome = "testOrchard", width = 800, height = 80}).entries > 0,
      "a registered biome grew nothing")
    assert(not pcall(PolyTrees.registerBiome, "testBad", {entries = {{kind = "cloud", spacing = 3}}}),
      "an unknown kind must be refused")
    assert(not pcall(PolyTrees.scatter, {biome = "testMissing", width = 10, height = 10}),
      "an unknown biome must be refused")
    assert(not pcall(PolyTrees.scatter, {biome = "meadow", width = 0, height = 10}),
      "a zero width must be refused")
    return "registered, refused bad input"
  end)
end
