-- Themes: the colours of a whole scene in one place. A theme holds palettes that assets pick their
-- colours from by seed (foliage, bark, stone, blooms and their centres, crystals) and, for the
-- renderer, the warm and cool light colours and a colour grade. Every part is optional: an asset
-- keeps its own colour wherever its theme has nothing to say, and explicit options still win over
-- the theme. Pure Lua.
local Theme = {}

local function hash(seed, salt)
  local value = math.sin(seed * 12.9898 + salt * 78.233) * 43758.5453
  return value - math.floor(value)
end

local function copyColor(value, field)
  assert(type(value) == "table" and #value >= 3 and type(value[1]) == "number",
    "polytrees: theme " .. field .. " must be an RGB or RGBA colour")
  return {value[1], value[2], value[3], value[4] or 1}
end

-- A colour or a list of colours, as a list.
local function colorList(value, field)
  if value == nil then return nil end
  assert(type(value) == "table", "polytrees: theme " .. field .. " must be a colour or a list of colours")
  if type(value[1]) == "number" then return {copyColor(value, field)} end
  assert(#value > 0, "polytrees: theme " .. field .. " needs at least one colour")
  local list = {}
  for index, color in ipairs(value) do list[index] = copyColor(color, field .. "[" .. index .. "]") end
  return list
end

local function pick(list, seed, salt)
  if not list then return nil end
  local color = list[math.floor(hash(seed, salt) * #list) % #list + 1]
  return {color[1], color[2], color[3], color[4]}
end

Theme.presets = {
  spring = {
    foliage = {{0.36, 0.62, 0.20}, {0.46, 0.70, 0.24}, {0.30, 0.55, 0.18}},
    bark = {0.34, 0.24, 0.16}, stone = {{0.45, 0.46, 0.44}, {0.52, 0.50, 0.46}},
    blooms = {{0.96, 0.55, 0.70}, {1.0, 0.85, 0.35}, {0.75, 0.62, 0.95}},
    bloomCenters = {{1.0, 0.80, 0.20}}, crystals = {{0.55, 0.80, 0.95}, {0.75, 0.60, 0.95}},
    warm = {1.0, 0.93, 0.70}, cool = {0.30, 0.40, 0.70},
  },
  autumn = {
    foliage = {{0.86, 0.40, 0.08}, {0.93, 0.62, 0.12}, {0.70, 0.18, 0.10}, {0.60, 0.45, 0.12}},
    bark = {0.30, 0.19, 0.13}, stone = {{0.42, 0.36, 0.30}, {0.36, 0.32, 0.28}},
    blooms = {{0.90, 0.45, 0.15}, {0.75, 0.20, 0.25}, {0.95, 0.75, 0.30}},
    bloomCenters = {{0.30, 0.15, 0.08}}, crystals = {{0.95, 0.60, 0.15}, {0.80, 0.30, 0.20}},
    warm = {1.0, 0.82, 0.55}, cool = {0.35, 0.30, 0.55},
  },
  night = {
    foliage = {{0.16, 0.38, 0.31}, {0.13, 0.32, 0.30}, {0.20, 0.42, 0.33}},
    bark = {0.22, 0.20, 0.22}, stone = {{0.26, 0.30, 0.36}, {0.30, 0.34, 0.40}},
    blooms = {{0.62, 0.60, 0.80}, {0.78, 0.44, 0.48}, {0.86, 0.72, 0.38}},
    bloomCenters = {{0.86, 0.72, 0.38}}, crystals = {{0.45, 0.60, 0.95}, {0.60, 0.45, 0.90}},
    warm = {0.75, 0.82, 1.0}, cool = {0.20, 0.25, 0.55},
    grade = {saturation = 0.75, brightness = 0.85, tint = {0.70, 0.80, 1.0}, tintAmount = 0.15},
  },
  desert = {
    foliage = {{0.52, 0.55, 0.26}, {0.60, 0.58, 0.30}, {0.46, 0.50, 0.24}},
    bark = {0.45, 0.35, 0.25}, stone = {{0.76, 0.58, 0.40}, {0.68, 0.48, 0.32}},
    blooms = {{0.95, 0.40, 0.35}, {0.98, 0.78, 0.30}},
    bloomCenters = {{0.40, 0.20, 0.10}}, crystals = {{0.90, 0.45, 0.25}, {0.95, 0.75, 0.35}},
    warm = {1.0, 0.88, 0.62}, cool = {0.45, 0.35, 0.55},
    grade = {saturation = 1.1, brightness = 1.02, tint = {1.0, 0.85, 0.65}, tintAmount = 0.08},
  },
}

-- A theme from a preset name or a table, checked and copied. A theme made here passes back through
-- unchanged.
function Theme.new(spec)
  if type(spec) == "table" and spec.isTheme then return spec end
  if type(spec) == "string" then
    assert(Theme.presets[spec], "polytrees: unknown theme " .. spec)
    spec = Theme.presets[spec]
  end
  assert(type(spec) == "table", "polytrees: a theme is a preset name or a table")
  local theme = {
    isTheme = true,
    foliage = colorList(spec.foliage, "foliage"),
    stone = colorList(spec.stone, "stone"),
    blooms = colorList(spec.blooms, "blooms"),
    bloomCenters = colorList(spec.bloomCenters, "bloomCenters"),
    crystals = colorList(spec.crystals, "crystals"),
    bark = spec.bark and copyColor(spec.bark, "bark"),
    warm = spec.warm and copyColor(spec.warm, "warm"),
    cool = spec.cool and copyColor(spec.cool, "cool"),
  }
  if spec.grade ~= nil then
    local grade = spec.grade
    assert(type(grade) == "table", "polytrees: theme grade must be a table")
    for _, field in ipairs({"saturation", "brightness", "tintAmount"}) do
      assert(grade[field] == nil or type(grade[field]) == "number", "polytrees: theme grade " .. field .. " must be a number")
    end
    theme.grade = {
      saturation = grade.saturation, brightness = grade.brightness, tintAmount = grade.tintAmount,
      tint = grade.tint and copyColor(grade.tint, "grade tint"),
    }
  end
  return theme
end

-- The tree options a theme gives for a seed: crown colour and palette, and trunk colour.
function Theme.treeOptions(theme, seed)
  local options = {}
  if theme.foliage then
    local start = math.floor(hash(seed, 91) * #theme.foliage)
    local palette = {}
    for index = 1, math.min(3, #theme.foliage) do
      local color = theme.foliage[(start + index - 1) % #theme.foliage + 1]
      palette[index] = {color[1], color[2], color[3], color[4]}
    end
    options.color, options.palette = palette[1], palette
  end
  if theme.bark then options.trunkColor = {theme.bark[1], theme.bark[2], theme.bark[3], theme.bark[4]} end
  return options
end

-- The options a theme gives a bush, flower, rock, mineral or undergrowth asset for a seed; `style`
-- tells pebbles, which take stone, from other ground cover, which takes foliage.
function Theme.natureOptions(kind, theme, seed, style)
  local options = {}
  if kind == "grass" or kind == "fern" or kind == "cactus" then
    options.color = pick(theme.foliage, seed, 101)
  elseif kind == "log" then
    options.color = theme.bark and pick({theme.bark}, seed, 102)
  elseif kind == "groundcover" then
    options.color = pick(style == "pebbles" and theme.stone or theme.foliage, seed, 103)
  end
  if kind == "bush" then
    options.color = pick(theme.foliage, seed, 93)
    options.stemColor = theme.bark and pick({theme.bark}, seed, 94)
  elseif kind == "flower" then
    options.color = pick(theme.blooms, seed, 95)
    options.centerColor = pick(theme.bloomCenters, seed, 96)
    options.stemColor = pick(theme.foliage, seed, 97)
  elseif kind == "rock" then
    options.color = pick(theme.stone, seed, 98)
    options.mossColor = pick(theme.foliage, seed, 104)
  elseif kind == "mineral" then
    options.color = pick(theme.crystals, seed, 99)
    options.baseColor = pick(theme.stone, seed, 100)
    options.mossColor = pick(theme.foliage, seed, 104)
  end
  return options
end

return Theme
