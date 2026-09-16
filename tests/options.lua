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
end
