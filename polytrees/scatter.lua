-- Scatter: seeded scenes over an area. A biome is a weighted list of what grows in it; scatter
-- places picks from that list with room around each, largest first so smaller things fill the gaps
-- between them, and some in clumps (flowers in patches, stones in piles). The same options always
-- give the same scene. Draw the result with renderer:drawScene.
local Tree = require("polytrees.tree")
local Nature = require("polytrees.nature")
local Batch = require("polytrees.batch")

local Scatter = {}

local kinds = {tree = true, bush = true, flower = true, rock = true, mineral = true, grass = true, fern = true,
  mushroom = true, log = true, cactus = true, groundcover = true}

-- A small seeded generator, so a scene never depends on anyone else's random state.
local function newRandom(seed)
  local state = math.floor(math.abs(seed)) % 2147483646 + 1
  return function(low, high)
    state = state * 16807 % 2147483647
    local value = (state - 1) / 2147483646
    if low then return low + (high - low) * value end
    return value
  end
end

local blooms = {{0.94, 0.36, 0.52}, {0.98, 0.78, 0.22}, {0.62, 0.46, 0.90}, {0.96, 0.94, 0.86}, {0.95, 0.52, 0.18}}
local leaves = {{0.24, 0.50, 0.16}, {0.32, 0.56, 0.20}, {0.20, 0.42, 0.18}, {0.40, 0.55, 0.22}}
local stones = {{0.42, 0.44, 0.43}, {0.50, 0.48, 0.44}, {0.36, 0.38, 0.40}}

-- Each entry: `kind`; `species` for trees; `weight`, how often it is picked (1); `spacing`, the
-- room it needs around it at scale 1; `scale`, a {min, max} range ({1, 1}); `clump`, a {min, max}
-- count of copies gathered around each one, within `clumpSpread` (1.6 spacings); `colors`, a list
-- each asset picks its colour from, unless the scene has a theme; `understory`, true for small
-- plants that may grow under larger things' room (though not under each other's); `name`; and
-- `options` for the asset itself. A biome may also set `density` and `theme`.
local grasses = {{0.36, 0.60, 0.20}, {0.44, 0.64, 0.24}, {0.30, 0.52, 0.18}}
local mushrooms = {{0.78, 0.22, 0.18}, {0.66, 0.46, 0.28}, {0.86, 0.70, 0.46}}
Scatter.biomes = {
  forest = {entries = {
    {kind = "tree", species = "oak", weight = 3, spacing = 90, scale = {0.85, 1.1}},
    {kind = "tree", species = "maple", weight = 1, spacing = 85, scale = {0.85, 1.05}},
    {kind = "tree", species = "birch", weight = 2, spacing = 60, scale = {0.8, 1.05}},
    {kind = "log", weight = 1, spacing = 80, scale = {0.7, 1}, options = {moss = 0.5}},
    {kind = "bush", weight = 3, spacing = 50, scale = {0.6, 0.9}, colors = leaves, understory = true},
    {kind = "fern", weight = 2, spacing = 40, scale = {0.7, 1}, understory = true},
    {kind = "flower", weight = 1, spacing = 34, scale = {0.5, 0.7}, clump = {2, 3}, colors = blooms,
      understory = true, options = {flowers = 1}},
    {kind = "rock", weight = 1, spacing = 40, scale = {0.35, 0.6}, colors = stones},
    {kind = "grass", weight = 3, spacing = 24, scale = {0.8, 1.1}, clump = {2, 4}, colors = grasses, understory = true},
    {kind = "mushroom", weight = 1, spacing = 20, scale = {0.7, 1}, clump = {1, 3}, colors = mushrooms,
      understory = true},
  }},
  meadow = {density = 0.8, entries = {
    {kind = "tree", species = "oak", weight = 1, spacing = 170, scale = {0.8, 1}},
    {kind = "bush", weight = 2, spacing = 64, scale = {0.55, 0.85}, colors = leaves},
    {kind = "groundcover", weight = 1, spacing = 60, colors = grasses, understory = true, options = {style = "clover"}},
    {kind = "rock", weight = 1, spacing = 44, scale = {0.3, 0.5}, colors = stones},
    {kind = "flower", weight = 4, spacing = 34, scale = {0.5, 0.75}, clump = {2, 4}, colors = blooms, understory = true},
    {kind = "grass", weight = 5, spacing = 22, scale = {0.8, 1.2}, clump = {2, 5}, colors = grasses, understory = true},
  }},
  taiga = {entries = {
    {kind = "tree", species = "pine", weight = 4, spacing = 60, scale = {0.75, 1.1}},
    {kind = "tree", species = "cypress", weight = 2, spacing = 48, scale = {0.8, 1}},
    {kind = "log", weight = 1, spacing = 52, scale = {0.8, 1}, options = {style = "stump"}},
    {kind = "groundcover", weight = 2, spacing = 60, understory = true, options = {style = "moss"}},
    {kind = "rock", weight = 2, spacing = 50, scale = {0.4, 0.8}, colors = stones, options = {pieces = 2}},
    {kind = "bush", weight = 1, spacing = 46, scale = {0.5, 0.7}, colors = leaves},
    {kind = "fern", weight = 2, spacing = 40, scale = {0.6, 0.9}, understory = true},
    {kind = "mushroom", weight = 1, spacing = 20, scale = {0.7, 1}, clump = {1, 3}, colors = mushrooms,
      understory = true, options = {style = "cone", spots = false}},
  }},
  swamp = {entries = {
    {kind = "tree", species = "willow", weight = 3, spacing = 100, scale = {0.85, 1.1}},
    {kind = "log", weight = 1, spacing = 80, scale = {0.7, 1}, options = {moss = 0.9}},
    {kind = "bush", weight = 3, spacing = 52, scale = {0.6, 0.95}, colors = leaves, understory = true},
    {kind = "fern", weight = 2, spacing = 40, scale = {0.8, 1.1}, understory = true},
    {kind = "flower", weight = 1, spacing = 34, scale = {0.5, 0.7}, clump = {2, 3}, understory = true,
      colors = {{0.62, 0.46, 0.90}, {0.96, 0.94, 0.86}, {0.94, 0.36, 0.52}}, options = {style = "tulip", flowers = 1}},
    {kind = "grass", weight = 3, spacing = 22, scale = {0.8, 1.1}, clump = {2, 4}, colors = grasses, understory = true,
      options = {blades = 6, height = 56, width = 22}},
  }},
  desert = {theme = "desert", density = 0.6, entries = {
    {kind = "tree", species = "acacia", weight = 2, spacing = 150, scale = {0.8, 1}},
    {kind = "tree", species = "baobab", weight = 1, spacing = 130, scale = {0.8, 1}},
    {kind = "cactus", weight = 2, spacing = 55, scale = {0.8, 1.1}},
    -- Desert stone stays bare.
    {kind = "rock", weight = 4, spacing = 55, scale = {0.4, 0.9}, clump = {1, 3}, options = {moss = 0}},
    {kind = "bush", weight = 2, spacing = 45, scale = {0.4, 0.6}},
    {kind = "cactus", weight = 1, spacing = 44, scale = {0.8, 1}, options = {style = "prickly"}},
    {kind = "mineral", weight = 1, spacing = 40, scale = {0.4, 0.6}},
    {kind = "cactus", weight = 2, spacing = 32, scale = {0.7, 1}, clump = {1, 2}, options = {style = "barrel"}},
    {kind = "grass", weight = 2, spacing = 26, scale = {0.7, 1}, understory = true,
      colors = {{0.72, 0.64, 0.34}, {0.66, 0.58, 0.30}}},
  }},
  crystal = {entries = {
    {kind = "rock", weight = 3, spacing = 64, scale = {0.5, 1}, colors = stones,
      options = {pieces = 3, moss = 0.08}},
    {kind = "groundcover", weight = 2, spacing = 56, colors = stones, understory = true, options = {style = "pebbles"}},
    {kind = "mineral", weight = 4, spacing = 50, scale = {0.5, 0.9}, clump = {1, 3},
      colors = {{0.20, 0.66, 0.78}, {0.55, 0.40, 0.85}, {0.30, 0.72, 0.62}}},
  }},
}
Scatter.list = {"forest", "meadow", "taiga", "swamp", "desert", "crystal"}

local function checkRange(value, where, field, integer)
  if value == nil then return end
  assert(type(value) == "table" and type(value[1]) == "number" and type(value[2]) == "number"
    and value[1] > 0 and value[1] <= value[2], where .. " " .. field .. " must be a {min, max} range above 0")
  if integer then
    assert(value[1] % 1 == 0 and value[2] % 1 == 0, where .. " " .. field .. " must be whole numbers")
  end
end

local function checkBiome(spec, name)
  assert(type(spec) == "table" and type(spec.entries) == "table" and #spec.entries > 0,
    "polytrees: biome " .. name .. " needs a list of entries")
  assert(spec.density == nil or (type(spec.density) == "number" and spec.density > 0),
    "polytrees: biome " .. name .. " density must be above 0")
  for index, entry in ipairs(spec.entries) do
    local where = "polytrees: biome " .. name .. " entry " .. index
    assert(type(entry) == "table" and kinds[entry.kind], where .. " has an unknown kind " .. tostring(entry.kind))
    assert(entry.species == nil or (entry.kind == "tree" and type(entry.species) == "string"),
      where .. " species is only for trees")
    assert(entry.weight == nil or (type(entry.weight) == "number" and entry.weight > 0), where .. " weight must be above 0")
    assert(type(entry.spacing) == "number" and entry.spacing > 0, where .. " needs a spacing above 0")
    assert(entry.options == nil or type(entry.options) == "table", where .. " options must be a table")
    assert(entry.understory == nil or type(entry.understory) == "boolean", where .. " understory must be boolean")
    if entry.colors ~= nil then
      assert(type(entry.colors) == "table" and #entry.colors > 0, where .. " colors must be a list of colours")
      for _, color in ipairs(entry.colors) do
        assert(type(color) == "table" and #color >= 3, where .. " colors must be RGB or RGBA tables")
      end
    end
    checkRange(entry.scale, where, "scale")
    checkRange(entry.clump, where, "clump", true)
  end
end

-- A custom biome, checked; registering an existing name replaces it.
function Scatter.register(name, spec)
  assert(type(name) == "string" and name ~= "", "polytrees: a biome needs a name")
  checkBiome(spec, name)
  if not Scatter.biomes[name] then Scatter.list[#Scatter.list + 1] = name end
  Scatter.biomes[name] = spec
end

-- Options: `width` and `height` of the area, at `x`, `y` (0, 0); `biome`, a name or a biome table
-- ("forest"); `seed` (1); `density` (1), higher packs things closer; `view` ("side" or "top"; in
-- side view the area is a band of ground, and y is how far back an asset stands); `theme` (the
-- biome's own); `detail`; `avoid`, a list of {x =, y =, radius =} circles to keep clear, such as
-- paths; `mask`, a function(x, y) returning false where nothing may grow; and `variants` (12), how
-- many different assets each entry builds before reusing them, or false for every one different.
function Scatter.place(options)
  options = options or {}
  local biome = options.biome or "forest"
  local name = "custom"
  if type(biome) == "string" then
    name = biome
    biome = Scatter.biomes[name]
    assert(biome, "polytrees: unknown biome " .. name)
  else
    checkBiome(biome, name)
  end
  local x, y, width, height = options.x or 0, options.y or 0, options.width, options.height
  assert(type(width) == "number" and width > 0 and type(height) == "number" and height > 0,
    "polytrees: scatter needs a width and height above 0")
  local view = options.view or "side"
  assert(view == "side" or view == "top", "polytrees: view must be side or top")
  assert(options.density == nil or (type(options.density) == "number" and options.density > 0),
    "polytrees: density must be above 0")
  assert(options.mask == nil or type(options.mask) == "function", "polytrees: mask must be a function")
  assert(options.avoid == nil or type(options.avoid) == "table", "polytrees: avoid must be a list of circles")
  local density = (options.density or 1) * (biome.density or 1)
  local random = newRandom(options.seed or 1)
  local theme = options.theme or biome.theme
  local avoid, mask = options.avoid or {}, options.mask
  local variants = options.variants
  if variants == nil then variants = 12 end
  assert(variants == false or (type(variants) == "number" and variants >= 1),
    "polytrees: variants must be a number of at least 1, or false")

  -- Largest first, so smaller things fill the gaps; ties keep the biome's order.
  local order, totalWeight, largest = {}, 0, 0
  for index, entry in ipairs(biome.entries) do
    order[index] = {entry = entry, index = index, room = entry.spacing / math.sqrt(density)}
    totalWeight = totalWeight + (entry.weight or 1)
    largest = math.max(largest, order[index].room * (entry.scale and entry.scale[2] or 1))
  end
  table.sort(order, function(a, b)
    if a.room ~= b.room then return a.room > b.room end
    return a.index < b.index
  end)

  -- Placed points in a grid of cells as wide as the most room anything needs, so only the
  -- neighbouring cells need checking.
  local cellSize, cells, placed = largest, {}, {}
  -- Understory plants keep their own room from each other, but may grow well inside the room of
  -- larger things: grass under a tree, ferns beside a log.
  local function fits(px, py, room, under)
    if px < x or px > x + width or py < y or py > y + height then return false end
    if mask and not mask(px, py) then return false end
    for _, zone in ipairs(avoid) do
      local dx, dy, reach = px - zone.x, py - zone.y, (zone.radius or 0) + room * 0.5
      if dx * dx + dy * dy < reach * reach then return false end
    end
    local cx, cy = math.floor(px / cellSize), math.floor(py / cellSize)
    for gx = cx - 1, cx + 1 do
      for gy = cy - 1, cy + 1 do
        for _, other in ipairs(cells[gx .. ":" .. gy] or {}) do
          local dx, dy, reach = px - other.x, py - other.y, (room + other.room) * 0.5
          if under and not other.under then
            reach = room * 0.5 + other.room * 0.18
          elseif other.under and not under then
            reach = room * 0.18 + other.room * 0.5
          end
          if dx * dx + dy * dy < reach * reach then return false end
        end
      end
    end
    return true
  end
  local function place(entry, px, py, scale, room)
    local point = {x = px, y = py, room = room, entry = entry, scale = scale, under = entry.understory}
    local key = math.floor(px / cellSize) .. ":" .. math.floor(py / cellSize)
    cells[key] = cells[key] or {}
    table.insert(cells[key], point)
    placed[#placed + 1] = point
  end

  for _, item in ipairs(order) do
    local entry, room = item.entry, item.room
    local low, high = entry.scale and entry.scale[1] or 1, entry.scale and entry.scale[2] or 1
    -- About as many tries as would fill the whole area with this entry, times its share.
    local attempts = math.max(1, math.ceil(width * height / (room * room) * (entry.weight or 1) / totalWeight * 4))
    for _ = 1, attempts do
      local scale = random(low, high)
      local px, py = random(x, x + width), random(y, y + height)
      if fits(px, py, room * scale, entry.understory) then
        place(entry, px, py, scale, room * scale)
        if entry.clump then
          local count = math.floor(random(entry.clump[1], entry.clump[2] + 0.999))
          local spread = entry.clumpSpread or entry.spacing * 1.6
          for _ = 2, count do
            -- A clump huddles closer than lone plants would; in side view it spreads mostly sideways.
            for _ = 1, 6 do
              local angle, distance = random() * math.pi * 2, spread * random(0.4, 1)
              local mx = px + math.cos(angle) * distance
              local my = py + math.sin(angle) * distance * (view == "side" and 0.35 or 1)
              local memberScale = random(low, high)
              if fits(mx, my, room * memberScale * 0.6, entry.understory) then
                place(entry, mx, my, memberScale, room * memberScale * 0.6)
                break
              end
            end
          end
        end
      end
    end
  end

  return placed, random, name, theme, view, variants
end

function Scatter.new(options)
  local placed, random, name, theme, view, variants = Scatter.place(options)
  local x, y, width, height = options.x or 0, options.y or 0, options.width, options.height
  -- Each entry builds up to `variants` assets and then reuses them at other places and scales, so a
  -- meadow of hundreds of flowers builds a dozen. A random wind phase per place keeps copies from
  -- swaying together.
  local entries, pools = {}, {}
  for index, point in ipairs(placed) do
    local entry = point.entry
    local pool = pools[entry] or {}
    pools[entry] = pool
    local asset
    if variants and #pool >= variants then
      asset = pool[math.floor(random() * #pool) + 1]
    else
      local assetOptions = {}
      for key, value in pairs(entry.options or {}) do assetOptions[key] = value end
      assetOptions.seed = math.floor(random() * 999983) + index
      assetOptions.view = view
      assetOptions.theme = assetOptions.theme or theme
      assetOptions.detail = assetOptions.detail or options.detail
      if entry.colors and not assetOptions.color and not assetOptions.theme then
        assetOptions.color = entry.colors[math.floor(random() * #entry.colors) + 1]
      end
      if entry.kind == "tree" then
        assetOptions.species = assetOptions.species or entry.species
        asset = Tree.new(assetOptions)
      else
        asset = Nature.new(entry.kind, assetOptions)
      end
      pool[#pool + 1] = asset
    end
    entries[index] = {asset = asset, x = point.x, y = point.y, scale = point.scale, kind = entry.kind,
      name = entry.name or entry.species or entry.kind, phase = random() * 97}
  end
  if view == "top" then
    -- From above, taller things cover shorter ones.
    table.sort(entries, function(a, b)
      local ha, hb = (a.asset.maxHeight or 0) * a.scale, (b.asset.maxHeight or 0) * b.scale
      if ha ~= hb then return ha < hb end
      return a.y < b.y
    end)
  else
    -- From the side, things further back are drawn first.
    table.sort(entries, function(a, b)
      if a.y ~= b.y then return a.y < b.y end
      return a.x < b.x
    end)
  end
  local scene = {entries = entries, view = view, biome = name, x = x, y = y, width = width, height = height}
  if options.batch then
    Batch.build(scene, {mode = options.batch == "static" and "static" or "all", chunk = options.batchChunk})
  end
  return scene
end

return Scatter
