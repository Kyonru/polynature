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
  shadow = true,
}

local optional = {
  arrangement = true,
  lobeShape = true,
}

local shapes = {
  round=true, umbrella=true, column=true, pear=true, wild=true,
  broad=true, droop=true, conifer=true, windswept=true, spiky=true,
}

local arrangements = {clustered=true, tiered=true}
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
  for key, value in pairs(input) do
    assert(defaults[key] ~= nil or optional[key],
      "unknown tree option: " .. tostring(key))
    result[key] = value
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
  return result
end

Options.shapes = shapes
Options.arrangements = arrangements
Options.trunkStyles = trunkStyles

return Options
