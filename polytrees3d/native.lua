-- Native assets and patches share one builder, one palette and one upload.
local Builder = require("polytrees3d.builder")
local Forms = require("polytrees3d.forms")
local Theme = require("polytrees.theme")
local Scatter = require("polytrees.scatter")
local Native = {}

local defaults = {
  tree = {3, {0.44, 0.72, 0.32}},
  bush = {0.77, {0.31, 0.64, 0.33}},
  flower = {0.47, {0.99, 0.42, 0.51}},
  grass = {0.35, {0.52, 0.73, 0.29}},
  fern = {0.57, {0.24, 0.55, 0.27}},
  mushroom = {0.31, {0.86, 0.24, 0.17}},
  mineral = {1.18, {0.27, 0.76, 0.87}},
  rock = {0.83, {0.66, 0.59, 0.58}},
  log = {0.46, {0.52, 0.35, 0.26}},
  cactus = {1.82, {0.27, 0.59, 0.36}},
  groundcover = {0.12, {0.52, 0.72, 0.22}},
}
local needles = {0.22, 0.52, 0.40}
local empty = {}

local function number(n, name)
  assert(Builder.finite(n), "polytrees3d: " .. name .. " must be finite")
  return n
end

local function checkColor(color)
  for i = 1, 3 do
    local value = number(color[i], "RGB channel")
    assert(value >= 0 and value <= 1, "polytrees3d: RGB channels must be in [0, 1]")
  end
end

local function append(out, kind, options, x, y, z, scale)
  local spec = assert(defaults[kind], "polytrees3d: unknown kind " .. tostring(kind))
  local seed = number(options.seed or 1, "seed")
  local detail = number(options.detail or 1, "detail")
  assert(detail >= 0.1 and detail <= 4, "polytrees3d: detail must be between 0.1 and 4")
  out.level = detail < 0.75 and 1 or detail >= 1.5 and 3 or 2
  out.scale = Builder.positive((options.height or spec[1]) * scale, "height")
  out.x, out.y, out.z = number(x, "x"), number(y, "y"), number(z, "z")
  -- A patch shares a private generator. Reset for each placement so detail
  -- changes on one asset cannot move the next asset's branches.
  if out.rng then
    out.rng:setSeed(seed)
  else
    out.rng = love.math.newRandomGenerator(seed)
  end
  local angle = out.rng:random() * math.pi * 2
  out.turn = number(options.turn or angle, "turn")
  local style = empty
  if options.theme then
    local theme = Theme.new(options.theme)
    if kind == "tree" then
      style = Theme.treeOptions(theme, seed)
    else
      style = Theme.natureOptions(kind, theme, seed)
    end
  end
  local color = options.color or style.color or (options.species == "pine" and needles or spec[2])
  checkColor(color)
  if options.trunkColor then checkColor(options.trunkColor) end
  Forms[kind](out, color, options, style)
end

function Native.build(kind, options)
  local out = Builder.new()
  append(out, kind, options or empty, 0, 0, 0, 1)
  return Builder.finish(out)
end

function Native.batch(placements)
  local out = Builder.new()
  for _, entry in ipairs(placements) do
    local p = entry.position
    append(out, entry.kind, entry, p.x, p.y, p.z, 1)
  end
  return Builder.finish(out)
end

-- The biome catalog measures spacing in generator pixels. Keep those units
-- local to the sampler, including the coordinates seen by the user's mask.
function Native.scatter(options)
  local unit = 32
  local mask = options.mask
  local points, random, _, theme = Scatter.place({
    view = "top",
    biome = options.biome,
    seed = number(options.seed or 1, "seed"),
    x = number(options.x or 0, "x") * unit,
    y = number(options.z or 0, "z") * unit,
    width = Builder.positive(options.width, "width") * unit,
    height = Builder.positive(options.depth, "depth") * unit,
    density = Builder.positive(options.density or 1, "density"),
    mask = mask and function(x, y) return mask(x / unit, y / unit) end,
  })
  if #points == 0 then return nil end
  local out = Builder.new()
  if theme then theme = Theme.new(theme) end
  for i, point in ipairs(points) do
    local entry = point.entry
    local preset = entry.options or empty
    local x, z = point.x / unit, point.y / unit
    local y = 0
    if options.elevation then y = options.elevation(x, z) end
    local color = preset.color
    if not color and not (theme or preset.theme) and entry.colors then
      color = entry.colors[math.floor(random() * #entry.colors) + 1]
    end
    append(out, entry.kind, {
      seed = math.floor(random() * 999983) + i,
      species = preset.species or entry.species,
      detail = options.detail,
      theme = preset.theme or theme,
      color = color,
      trunkColor = preset.trunkColor,
    }, x, y, z, point.scale)
  end
  return Builder.finish(out)
end

return Native
