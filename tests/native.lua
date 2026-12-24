local Trees = require("polytrees")
local Nature = require("polytrees3d")
local Native = require("polytrees3d.native")
local Geometry = require("polytrees3d.geometry")

local function inspect(rows, extent)
  local bottom, top = math.huge, -math.huge
  for _, v in ipairs(rows) do
    assert(math.abs(v[1]) <= extent.x and math.abs(v[2]) <= extent.y and math.abs(v[3]) <= extent.z)
    assert(v[4] > 0 and v[4] < 1 and v[5] > 0 and v[5] < 1)
    assert(math.abs(v[6]^2 + v[7]^2 + v[8]^2 - 1) < 1e-6)
    bottom, top = math.min(bottom, v[2]), math.max(top, v[2])
  end
  return bottom, top
end

local function checkForm(kind, species)
  local previous = 0
  for _, detail in ipairs({0.5, 1, 2}) do
    local options = {species = species, detail = detail, height = 3, seed = 42}
    local rows, extent = Native.build(kind, options)
    assert(#rows > previous and #rows % 3 == 0, kind .. " detail")
    previous = #rows
    local low, high = inspect(rows, extent)
    assert(low >= -0.00001 and math.abs(high - 3) < 0.00001, kind .. " height " .. low .. ", " .. high)
    local other = Native.build(kind, options)
    for i, row in ipairs(rows) do
      for j = 1, 8 do assert(row[j] == other[i][j], "unstable seed for " .. kind) end
    end
  end
end

local function checkPine()
  local rows, _, colors = Native.build("tree", {species = "pine", seed = 42, height = 2.6, turn = 0})
  assert(#rows == 56 * 3 and #colors == 2)
  local seeded = Native.build("tree", {species = "pine", seed = 42})
  local other = Native.build("tree", {species = "pine", seed = 43})
  assert(seeded[1][1] ~= other[1][1])
  local legacy = Geometry.build(Trees.newTree({species = "pine", seed = 42, view = "top"}))
  print("Pine triangles: " .. #legacy/3 .. " converted, " .. #rows/3 .. " native")
  for i = 1, #rows, 3 do
    local a = rows[i]
    local section = math.floor(((i-1)/3 - 20)/12)
    local insideY = section < 0 and 0.3 or 0.45 + section*0.55 + 1.05/2
    assert(a[1]*a[6] + (a[2]-insideY)*a[7] + a[3]*a[8] > 0, "inward pine normal")
  end
  local batch = Native.batch({{kind = "tree", species = "pine", height = 2.6, seed = 42, turn = 0,
    position = {x = 0, y = 0, z = 0}}})
  for i, row in ipairs(rows) do
    for j = 1, 8 do assert(batch[i][j] == row[j]) end
  end
  local pair, e, palette = Native.batch({
    {kind = "tree", species = "pine", position = {x = -3, y = 2, z = -4}, height = 3},
    {kind = "tree", species = "pine", position = {x = 1, y = -1, z = 0}, height = 2},
  })
  local low, high = inspect(pair, e)
  assert(#palette == 2 and #pair == 2 * #rows and low == -1 and math.abs(high-5) < 1e-6)
end

return function(rejected)
  checkPine()
  for _, species in ipairs(Trees.species) do checkForm("tree", species) end
  for _, name in ipairs({"Bush", "Grass", "Flower", "Fern", "Log", "Mushroom", "Cactus", "Rock", "Mineral", "GroundCover"}) do
    checkForm(name:lower())
    Nature["new" .. name]():release()
  end
  for _, biome in ipairs(Trees.biomes) do
    local samples = 0
    local patch = Nature.scatter({
      biome = biome, seed = 42, x = -3, z = 4, width = 6, depth = 5,
      mask = function(x, z) return x > 0 end,
      elevation = function(x, z)
        assert(x > 0 and x <= 3 and z >= 4 and z <= 9)
        samples = samples + 1
        return 0.3*x + z
      end,
    })
    assert(samples > 0 and patch, biome)
    patch:release()
  end
  assert(Nature.scatter({width = 2, depth = 2, mask = function() return false end}) == nil)
  rejected("unknown tree", function() Nature.newTree({species = "pear"}) end)
  rejected("tiers", function() Nature.newTree({species = "pine", tiers = 1}) end)
  rejected("height", function() Nature.newRock({height = 0}) end)
  rejected("detail", function() Nature.newTree({detail = 5}) end)
  rejected("finite", function() Nature.scatter({width = math.huge, depth = 1}) end)
  rejected("empty patch", function() Nature.batch({}) end)
  print("Native forms passed: 8 species, 10 other families, 3 detail levels and 6 biomes")
end
