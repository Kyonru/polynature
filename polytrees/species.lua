-- Species: kinds of tree whose settings belong together. Picking each option independently
-- lands most trees in the same middle ground; a species ties them (a short oak trunk is a thick
-- one, a birch is tall, thin and pale) and a seed varies a tree within its kind. Pure Lua: the
-- values come from a hash of the seed, so the same seed always gives the same tree.
local Species = {}

local function hash(seed, salt)
  local value = math.sin(seed * 12.9898 + salt * 78.233) * 43758.5453
  return value - math.floor(value)
end

local function between(seed, salt, low, high)
  return low + (high - low) * hash(seed, salt)
end

-- `count` colours from a list, starting somewhere the seed picks, copied.
local function paletteOf(seed, salt, colors, count)
  local start = math.floor(hash(seed, salt) * #colors)
  local result = {}
  for index = 1, math.min(count, #colors) do
    local color = colors[(start + index - 1) % #colors + 1]
    result[index] = {color[1], color[2], color[3], color[4] or 1}
  end
  return result
end

local greens = {{0.23, 0.46, 0.15}, {0.30, 0.52, 0.17}, {0.19, 0.40, 0.14}, {0.27, 0.49, 0.20}}
local lightGreens = {{0.52, 0.66, 0.20}, {0.62, 0.72, 0.26}, {0.45, 0.60, 0.18}, {0.70, 0.74, 0.30}}
local autumn = {{0.86, 0.33, 0.06}, {0.93, 0.55, 0.08}, {0.72, 0.15, 0.10}, {0.95, 0.72, 0.18}}
local willowGreens = {{0.46, 0.60, 0.22}, {0.38, 0.54, 0.20}, {0.54, 0.64, 0.26}}
local olive = {{0.46, 0.52, 0.18}, {0.54, 0.56, 0.20}, {0.40, 0.47, 0.17}}
local needles = {{0.16, 0.34, 0.20}, {0.20, 0.40, 0.22}, {0.13, 0.30, 0.19}}

local makers = {}

function makers.oak(seed)
  local trunkHeight = between(seed, 1, 36, 50)
  local palette = paletteOf(seed, 2, greens, 3)
  return {
    arrangement = "branched", color = palette[1], palette = palette,
    trunkHeight = trunkHeight, trunkWidth = 11 + (50 - trunkHeight) * 0.18 + between(seed, 3, 0, 2),
    trunkColor = {0.29, 0.20, 0.13, 1},
    width = between(seed, 4, 54, 66), height = between(seed, 5, 50, 60),
    branchDepth = 3, branchSpread = between(seed, 6, 42, 58), branchRatio = between(seed, 7, 0.66, 0.76),
    forkChance = 0.35, clumpSize = between(seed, 8, 0.42, 0.5), clumpAspect = between(seed, 9, 0.78, 0.9),
    clumpShape = "wild", sectors = 9, rings = 2,
  }
end

function makers.birch(seed)
  local palette = paletteOf(seed, 2, lightGreens, 3)
  return {
    arrangement = "branched", color = palette[1], palette = palette,
    -- Tall and slender, with a loose, long crown whose branches show between small clumps.
    trunkHeight = between(seed, 1, 50, 64), trunkWidth = between(seed, 3, 5, 7),
    trunkColor = {0.85, 0.83, 0.77, 1},
    width = between(seed, 4, 36, 44), height = between(seed, 5, 58, 70),
    branchDepth = 3, branchSpread = between(seed, 6, 20, 30), branchRatio = between(seed, 7, 0.78, 0.86),
    forkChance = 0.15, clumpSize = between(seed, 8, 0.36, 0.44), clumpAspect = between(seed, 9, 0.9, 1.1),
    clumpShape = "round", sectors = 8, rings = 2,
  }
end

function makers.maple(seed)
  local palette = paletteOf(seed, 2, autumn, 3)
  return {
    arrangement = "branched", color = palette[1], palette = palette,
    trunkHeight = between(seed, 1, 50, 62), trunkWidth = between(seed, 3, 8, 10),
    trunkColor = {0.30, 0.19, 0.13, 1},
    width = between(seed, 4, 46, 56), height = between(seed, 5, 48, 58),
    branchDepth = 3, branchSpread = between(seed, 6, 32, 44), branchRatio = between(seed, 7, 0.7, 0.78),
    forkChance = 0.3, clumpSize = between(seed, 8, 0.46, 0.56), clumpAspect = between(seed, 9, 0.85, 0.95),
    clumpShape = "round", sectors = 9, rings = 2,
  }
end

function makers.willow(seed)
  local palette = paletteOf(seed, 2, willowGreens, 2)
  return {
    arrangement = "branched", color = palette[1], palette = palette,
    -- Arching branches with long, narrow curtains of leaves hanging from every tip.
    trunkHeight = between(seed, 1, 48, 60), trunkWidth = between(seed, 3, 9, 12),
    trunkColor = {0.31, 0.24, 0.17, 1},
    width = between(seed, 4, 36, 44), height = between(seed, 5, 50, 60), branchLength = 0.75,
    branchDepth = 2, branchSpread = between(seed, 6, 42, 55), branchReach = 105, branchRatio = 0.8,
    forkChance = 0.5, clumpSize = between(seed, 8, 0.26, 0.32), clumpAspect = between(seed, 9, 3.2, 3.8),
    clumpDroop = between(seed, 10, 0.45, 0.55), clumpShape = "droop", sectors = 9, rings = 2,
  }
end

function makers.acacia(seed)
  local palette = paletteOf(seed, 2, olive, 2)
  return {
    arrangement = "branched", color = palette[1], palette = palette,
    trunkHeight = between(seed, 1, 58, 72), trunkWidth = between(seed, 3, 7, 9),
    trunkColor = {0.38, 0.28, 0.20, 1},
    width = between(seed, 4, 60, 76), height = between(seed, 5, 44, 52),
    branchDepth = 2, branchSpread = between(seed, 6, 48, 62), branchReach = 100, branchRatio = 0.9,
    forkChance = 0.5, clumpSize = between(seed, 8, 0.48, 0.56), clumpAspect = between(seed, 9, 0.36, 0.46),
    clumpShape = "broad", sectors = 9, rings = 2,
  }
end

function makers.baobab(seed)
  local palette = paletteOf(seed, 2, greens, 2)
  return {
    arrangement = "branched", color = palette[1], palette = palette,
    -- A barrel of a trunk that barely narrows, with short bare branches and small flat clumps.
    trunkHeight = between(seed, 1, 44, 56), trunkWidth = between(seed, 3, 22, 28), trunkTaper = 0.85,
    trunkColor = {0.55, 0.45, 0.37, 1},
    width = between(seed, 4, 30, 38), height = between(seed, 5, 44, 52),
    branchDepth = 2, branchSpread = between(seed, 6, 50, 65), branchReach = 90, branchRatio = 0.7,
    forkChance = 0.6, clumpSize = between(seed, 8, 0.45, 0.55), clumpAspect = between(seed, 9, 0.55, 0.7),
    clumpShape = "broad", sectors = 8, rings = 2,
  }
end

function makers.pine(seed)
  local palette = paletteOf(seed, 2, needles, 1)
  return {
    arrangement = "tiered", shape = "conifer", color = palette[1], evergreen = true,
    tiers = math.floor(between(seed, 11, 4, 6)),
    width = between(seed, 4, 40, 50), height = between(seed, 5, 72, 92),
    trunkHeight = between(seed, 1, 30, 40), trunkWidth = between(seed, 3, 6, 8),
    trunkColor = {0.28, 0.19, 0.13, 1}, branches = 1, sectors = 9, rings = 2,
  }
end

function makers.cypress(seed)
  local palette = paletteOf(seed, 2, needles, 1)
  return {
    -- A narrow flame: steep branches close about the trunk, each ending in a tall clump.
    arrangement = "branched", color = palette[1], palette = paletteOf(seed, 2, needles, 2), evergreen = true,
    -- Clumps hang down over the wood below each tip, so the foliage reaches almost to the ground.
    width = between(seed, 4, 26, 32), height = between(seed, 5, 80, 96), branchLength = 0.4,
    trunkHeight = between(seed, 1, 12, 18), trunkWidth = between(seed, 3, 6, 8),
    branchDepth = 2, branchSpread = between(seed, 6, 4, 7), branchReach = 14, branchRatio = 1.1,
    forkChance = 0.1, clumpSize = between(seed, 8, 0.55, 0.62), clumpAspect = between(seed, 9, 2.6, 3.0),
    clumpDroop = 0.15,
    clumpShape = "column", trunkColor = {0.27, 0.19, 0.13, 1}, sectors = 9, rings = 2,
  }
end

Species.list = {"oak", "birch", "maple", "willow", "acacia", "baobab", "pine", "cypress"}

-- The tree options a species gives for a seed.
function Species.options(name, seed)
  local maker = makers[name]
  assert(maker, "unknown tree species: " .. tostring(name))
  return maker(seed)
end

return Species
