local Species = require("polytrees.species")
local Detail = require("polytrees.detail")
local Theme = require("polytrees.theme")

local Options = {}

local defaults = {
  seed = 1,
  name = "Tree",
  color = {0.28, 0.56, 0.18, 1},
  shape = "round",
  width = 48,
  height = 52,
  rings = 3,
  sectors = 11,
  scale = 1,
  trunkHeight = 68,
  trunkWidth = 9,
  trunkColor = {0.27, 0.17, 0.11, 1},
  branches = 3,
  canopyLift = 5,
  trunkStyle = "classic",
  view = "side",
  shadow = true,
}

local optional = {
  arrangement = true,
  lobeShape = true,
  species = true,
  detail = true,
  theme = true,
  -- Taken and left alone: a tree's branches are what make a species that species, rather than a
  -- measure of how much of it there is. It is accepted so that a scene can set `parts` on
  -- everything it builds without having to know which kinds answer to it.
  parts = true,
  -- Branched crowns
  branchDepth = true,
  branchSpread = true,
  branchRatio = true,
  branchLength = true,
  branchReach = true,
  forkChance = true,
  trunkTaper = true,
  clumpSize = true,
  clumpAspect = true,
  clumpDroop = true,
  clumpShape = true,
  palette = true,
  -- Tiered crowns
  tiers = true,
  -- Seasons and age
  evergreen = true,
  growth = true,
}

local shapes = {
  round=true, umbrella=true, column=true, pear=true, wild=true,
  broad=true, droop=true, conifer=true, windswept=true, spiky=true,
}

local arrangements = {clustered=true, tiered=true, branched=true}
local trunkStyles = {classic=true, forked=true}

local function copyColor(value, field)
  assert(type(value) == "table" and #value >= 3,
    field .. " must be an RGB or RGBA table")
  return {value[1], value[2], value[3], value[4] or 1}
end

local function copyDefaults()
  local result = {}
  for key, value in pairs(defaults) do
    result[key] = type(value) == "table" and copyColor(value, key) or value
  end
  return result
end

function Options.defaults()
  return copyDefaults()
end

function Options.normalize(input)
  input = input or {}
  assert(type(input) == "table", "tree options must be a table")
  local result = copyDefaults()
  -- A species fills in its settings for the seed first, so anything given explicitly wins.
  -- Then a theme's colours, which win over the species' own; explicit options win over both.
  local layers = {}
  if input.species ~= nil then
    assert(type(input.species) == "string", "species must be a string")
    layers[#layers + 1] = Species.options(input.species, input.seed or defaults.seed)
  end
  if input.theme ~= nil then
    layers[#layers + 1] = Theme.treeOptions(Theme.new(input.theme), input.seed or defaults.seed)
  end
  layers[#layers + 1] = input
  for _, layer in ipairs(layers) do
    for key, value in pairs(layer) do
      assert(defaults[key] ~= nil or optional[key],
        "unknown tree option: " .. tostring(key))
      result[key] = value
    end
  end
  result.color = copyColor(result.color, "color")
  result.trunkColor = copyColor(result.trunkColor, "trunkColor")

  assert(shapes[result.shape],
    "unsupported canopy shape: " .. tostring(result.shape))
  assert(result.arrangement == nil or arrangements[result.arrangement],
    "unsupported canopy arrangement: " .. tostring(result.arrangement))
  assert(trunkStyles[result.trunkStyle],
    "unsupported trunk style: " .. tostring(result.trunkStyle))
  assert(type(result.seed) == "number", "seed must be a number")
  for _, field in ipairs({"width", "height", "scale", "trunkHeight", "trunkWidth"}) do
    assert(type(result[field]) == "number" and result[field] > 0,
      field .. " must be a positive number")
  end
  assert(type(result.rings) == "number" and result.rings >= 2,
    "rings must be at least 2")
  assert(type(result.sectors) == "number" and result.sectors >= 5,
    "sectors must be at least 5")
  assert(type(result.branches) == "number" and result.branches >= 0,
    "branches must be zero or greater")
  assert(type(result.canopyLift) == "number", "canopyLift must be a number")
  assert(type(result.name) == "string", "name must be a string")
  assert(type(result.shadow) == "boolean", "shadow must be boolean")
  assert(result.lobeShape == nil or shapes[result.lobeShape],
    "unsupported lobe shape: " .. tostring(result.lobeShape))
  assert(result.clumpShape == nil or shapes[result.clumpShape],
    "unsupported clump shape: " .. tostring(result.clumpShape))
  local function optionalNumber(field, low, high, integer)
    local value = result[field]
    if value == nil then return end
    assert(type(value) == "number" and value >= low and value <= high
      and (not integer or value % 1 == 0),
      field .. " must be " .. (integer and "a whole number" or "a number") .. " from " .. low .. " to " .. high)
  end
  optionalNumber("branchDepth", 1, 5, true)
  optionalNumber("branchSpread", 0, 120)
  optionalNumber("branchRatio", 0.2, 1.2)
  optionalNumber("branchLength", 0.05, 2)
  optionalNumber("branchReach", 0, 180)
  optionalNumber("forkChance", 0, 1)
  optionalNumber("trunkTaper", 0.2, 1)
  optionalNumber("clumpSize", 0.05, 3)
  optionalNumber("clumpAspect", 0.1, 4)
  optionalNumber("clumpDroop", -2, 2)
  optionalNumber("tiers", 2, 8, true)
  optionalNumber("growth", 0.05, 1)
  assert(result.evergreen == nil or type(result.evergreen) == "boolean", "evergreen must be boolean")
  optionalNumber("detail", Detail.minimum, Detail.maximum)
  assert(result.view == "side" or result.view == "top", "view must be side or top")
  if result.palette ~= nil then
    assert(type(result.palette) == "table" and #result.palette > 0, "palette must be a list of colors")
    local palette = {}
    for index, color in ipairs(result.palette) do palette[index] = copyColor(color, "palette color") end
    result.palette = palette
  end
  return result
end

Options.shapes = shapes
Options.arrangements = arrangements
Options.trunkStyles = trunkStyles
Options.species = Species.list

return Options
