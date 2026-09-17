-- An option that turns something off has to actually turn it off. Moss is the one worth counting,
-- because every mossy facet carries a material of its own (3, the tag grass and herbs use), so it
-- can be found in the built meshes rather than guessed at from pixels.
local PolyTrees = require("polytrees")

local function mossVertices(asset)
  local count = 0
  local function walk(built)
    local mesh = built and built.mesh
    if not mesh then return end
    for index = 1, mesh:getVertexCount() do
      local vertex = {mesh:getVertex(index)}
      if math.floor(vertex[18] or 0) == 3 then count = count + 1 end
    end
  end
  walk(asset.staticMesh)
  for _, list in ipairs({asset.rigidGroups or {}, asset.flexible or {}, asset.animated or {}}) do
    for _, group in ipairs(list) do walk(group.mesh) end
  end
  return count
end

return function(Tests)
  Tests.case("moss can be turned off", function(H)
    local renderer = PolyTrees.newRenderer({windEnabled = false})
    local cases = {
      {"log", PolyTrees.newLog, "side"}, {"top log", PolyTrees.newLog, "top"},
      {"rock", PolyTrees.newRock, "side"}, {"top rock", PolyTrees.newRock, "top"},
      {"mineral", PolyTrees.newMineral, "side"}, {"top mineral", PolyTrees.newMineral, "top"},
    }
    local grown = 0
    for _, case in ipairs(cases) do
      local name, make, view = case[1], case[2], case[3]
      local function count(moss)
        local asset = make({seed = 5, view = view, moss = moss, shadow = false})
        -- An asset builds its meshes the first time it is drawn.
        H.image(64, 64, function() renderer:draw(asset, 32, 56, {shadow = false}) end)
        return mossVertices(asset)
      end
      assert(count(0) == 0, name .. " grew moss at moss = 0")
      assert(count(false) == 0, name .. " grew moss at moss = false")
      local full = count(1)
      assert(full > 0, name .. " grew no moss at moss = 1")
      grown = grown + full
    end
    return string.format("%d mossy vertices when asked for, none when not", grown)
  end)

  -- `parts` stands in for whichever counts a kind has, and must never overrule a count asked for by
  -- name. Facets are the plainest measure of how much an asset is made of.
  Tests.case("parts scales what an asset holds", function()
    local function facets(asset)
      local count = #(asset.static or {})
      for _, list in ipairs({asset.rigidGroups or {}, asset.flexible or {}, asset.animated or {}}) do
        for _, group in ipairs(list) do count = count + #(group.facets or {}) end
      end
      return count
    end
    local kinds = {
      {"bush", PolyTrees.newBush}, {"flower", PolyTrees.newFlower}, {"rock", PolyTrees.newRock},
      {"mineral", PolyTrees.newMineral}, {"grass", PolyTrees.newGrass}, {"fern", PolyTrees.newFern},
      {"ground cover", PolyTrees.newGroundCover},
    }
    local widest = 0
    for _, case in ipairs(kinds) do
      local name, make = case[1], case[2]
      local few = facets(make({seed = 3, parts = 0.5, shadow = false}))
      local many = facets(make({seed = 3, parts = 2, shadow = false}))
      assert(many > few, string.format("%s holds %d facets at parts 2 and %d at 0.5", name, many, few))
      widest = math.max(widest, many / math.max(1, few))
    end
    -- A count given by name is left alone. Name every count a kind has and there is nothing left
    -- for `parts` to move, so the asset comes out exactly as it would have without it. Name only
    -- some, as a caller usually does, and the rest still answer to `parts`: a cluster asked for
    -- five crystals keeps five, while the rubble around its foot thins out.
    local named = facets(PolyTrees.newMineral({seed = 3, crystals = 5, rubble = 2, shadow = false}))
    local pressed = facets(PolyTrees.newMineral({seed = 3, crystals = 5, rubble = 2, parts = 0.25,
      shadow = false}))
    assert(named == pressed,
      string.format("named counts gave %d facets alone and %d beside parts = 0.25", named, pressed))
    local loose = facets(PolyTrees.newMineral({seed = 3, crystals = 5, parts = 0.25, shadow = false}))
    assert(loose < named, "rubble left unnamed did not thin out with parts")
    assert(not pcall(PolyTrees.newRock, {parts = 0}), "parts = 0 was accepted")
    -- A kind it does not apply to takes it and does nothing with it, so a scene may set `parts` on
    -- everything it builds without knowing which kinds answer to it. A scattered scene passes an
    -- entry's options to trees and to plants alike, so refusing it here broke the whole scene.
    assert(pcall(PolyTrees.new, {species = "oak", seed = 2, parts = 0.5, shadow = false}),
      "a tree refused parts")
    return string.format("up to %.1fx as much between parts 0.5 and 2", widest)
  end)
end
