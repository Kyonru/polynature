-- This suite runs in the emitted project with the real Tua and LÖVE runtimes.
function love.errorhandler(message)
  print(debug.traceback(tostring(message), 2))
  return function() return 1 end
end

local Trees = require("polytrees")
local Nature = require("polytrees3d")
local Geometry = require("polytrees3d.geometry")
local Scene3D = require("tuascene3d")

local function rejected(reason, action)
  local ok, problem = pcall(action)
  assert(not ok and tostring(problem):find(reason, 1, true), tostring(problem))
end

local function checkGeometry(asset)
  local rows, extent, colors = Geometry.build(asset)
  assert(#rows % 3 == 0 and #colors > 0)
  assert(extent.x > 0 and extent.y > 0 and extent.z > 0, asset.name)
  local low, high = math.huge, -math.huge
  for _, row in ipairs(rows) do
    assert(math.abs(row[1]) <= extent.x and math.abs(row[2]) <= extent.y and math.abs(row[3]) <= extent.z)
    assert(row[4] > 0 and row[4] < 1 and row[5] > 0 and row[5] < 1)
    assert(math.abs(row[6]^2 + row[7]^2 + row[8]^2 - 1) < 0.00001)
    low, high = math.min(low, row[2]), math.max(high, row[2])
  end
  assert(low < high or asset.kind == "groundcover", asset.kind)
  return rows
end

local function checkFamily(new, options)
  options.view = "top"
  local asset = new(options)
  local rows = checkGeometry(asset)
  local copy = Geometry.build(new(options), {pixelsPerUnit = 64})
  assert(#copy == #rows)
  for i, row in ipairs(rows) do
    for k = 1, 8 do
      assert(copy[i][k] == (k <= 3 and row[k] / 2 or row[k]), asset.name)
    end
  end
  local mesh = Nature.mesh(asset)
  mesh:release()
  options.view = "side"
  local card = Nature.billboard(new(options), {scale = 2})
  assert(card:typeOf("Image") and card:getWidth() > 0 and card:getHeight() > 0)
  local batch = Scene3D.billboardBatch(card, {{position = {x=0, y=0, z=0}, height = 1}})
  batch:release()
  card:release()
end

function love.load()
  require("native_checks")(rejected)
  for _, species in ipairs(Trees.species) do
    checkFamily(Trees.new, {species = species, seed = 9, detail = 0.5})
  end
  for _, name in ipairs({"Bush", "Rock", "Mineral", "Flower", "Mushroom", "Grass", "Fern", "Log", "Cactus", "GroundCover"}) do
    checkFamily(Trees["new" .. name], {seed = 22})
  end
  for _, style in ipairs({"prickly", "barrel"}) do checkFamily(Trees.newCactus, {style = style}) end
  checkFamily(Trees.newLog, {style = "stump"})
  checkFamily(Trees.newTree, {arrangement = "clustered"})
  local count = 0
  for _, biome in ipairs(Trees.biomes) do
    local patch = Trees.scatter({biome = biome, view = "top", width = 340, height = 250, seed = 42, detail = 0.25})
    local sampled = 0
    local mesh = Nature.mesh(patch, {elevation = function(x, z)
      sampled = sampled + 1
      local entry = patch.entries[sampled]
      assert(x == entry.x / 32 and z == entry.y / 32)
      return x + z
    end})
    assert(sampled == #patch.entries)
    count = count + sampled
    mesh:release()
  end
  local side, top = Trees.newBush(), Trees.newBush({view = "top"})
  rejected('view = "top"', function() Nature.mesh(side) end)
  rejected('view = "side"', function() Nature.billboard(top) end)
  rejected("positive", function() Nature.mesh(top, {pixelsPerUnit = 0}) end)
  rejected("finite height", function() Nature.mesh(top, {elevation = function() return 0/0 end}) end)
  rejected("empty patch", function() Nature.mesh({entries = {}}) end)
  rejected("scale", function() Nature.billboard(side, {scale = -1}) end)

  local g = love.graphics
  local canvas = g.newCanvas(128, 128)
  g.setCanvas(canvas)
  g.setColor(0.75, 0.25, 0.125, 1)
  g.translate(5, 6)
  local renderer = Trees.newRenderer({windEnabled = false})
  assert(renderer:getMaterial())
  local card = Nature.billboard(side, {renderer = renderer})
  local x, y = g.transformPoint(0, 0)
  assert(g.getCanvas() == canvas and g.getColor() == 0.75 and x == 5 and y == 6)
  g.origin()
  g.setColor(1, 1, 1, 1)
  g.clear(0, 0, 0, 0)
  g.draw(card)
  g.setCanvas()
  local image = canvas:newImageData()
  local _, _, _, corner = image:getPixel(0, 0)
  local _, _, _, middle = image:getPixel(math.floor(card:getWidth()/2), math.floor(card:getHeight()/2))
  assert(corner == 0 and middle > 0)
  image:release()
  canvas:release()
  card:release()
  print("Scene3D passed: 8 species, 10 more families, 6 biomes (" .. count .. " entries), validation and billboard state")
  love.event.quit()
end
