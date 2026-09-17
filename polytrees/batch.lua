-- Batches: a scene drawn by instancing, so a big scene costs a handful of draws and one mesh for
-- each different asset rather than a copy of every asset's triangles. Scatter builds a pool of
-- variants per entry, so a forest of thousands draws from a few dozen meshes, each drawn once for
-- every copy of it with that copy's place, size and wind phase attached per instance.
--
-- Entries are grouped into chunks of the scene (and from above, into bands by height, so tall things
-- still cover short ones); inside a chunk, runs of entries that can be instanced are grouped by
-- asset, so the scene keeps its drawing order apart from copies of one asset drawing together.
-- Instanced plants take no pushers or impulses; mode "static" leaves plants and trees out, so they
-- keep them.
local Meshes = require("polytrees.meshes")

local Batch = {}

local moving = {tree = true, bush = true, flower = true, grass = true, fern = true}
-- From above, height bands in scene units: ground cover, low plants and stones, shrubs, trees.
local bands = {6, 30, 80}

-- One mesh per asset, in the asset's own units, built once and shared by every copy of it. False
-- means the asset has to be drawn on its own (see Nature:batchParts and Tree:batchParts).
local function assetMesh(asset)
  if asset.batchMesh == nil then
    -- Called on its own line: `and` would keep only the first of the two returns, losing the span
    -- every vertex's share of its asset's height is measured against.
    local parts, span
    if asset.batchParts then parts, span = asset:batchParts() end
    if parts then
      for _, part in ipairs(parts) do
        part.span = part.span or span
        part.view = asset.view
      end
      asset.batchMesh = Meshes.build(parts, true) or false
    else
      asset.batchMesh = false
    end
  end
  return asset.batchMesh or nil
end

-- Builds scene.drawList, which renderer:drawScene draws instead of the entries. Options: `mode`,
-- "all" (the default) or "static"; `chunk`, the chunk size in scene units (the whole scene, or 2048
-- if it has no size), which sets how finely a scene culls; `size`, the most copies in one group
-- (10000). A smaller chunk culls more finely and draws more groups. Build again after changing the
-- entries. Chunks are wide because each one draws once per different asset it holds, and a scene
-- holds far more copies than different assets.
function Batch.build(scene, options)
  options = options or {}
  local mode = options.mode or "all"
  assert(mode == "all" or mode == "static", "polytrees: batch mode must be all or static")
  -- Each chunk draws once for every different asset it holds, so a chunk that buys no culling
  -- costs draw calls for nothing: splitting a 3,000 unit scene in two across doubled the groups
  -- (272 against 152) and a quarter of the frame. The default is one chunk over a scene that knows
  -- its own size, and a caller drawing a small view out of a large scene passes a smaller `chunk`.
  local span = math.max(scene.width or 0, scene.height or 0)
  local chunk, size = options.chunk or math.max(2048, span), options.size or 10000
  assert(type(chunk) == "number" and chunk > 0, "polytrees: batch chunk must be above 0")
  local entries = scene.entries or scene
  local first = entries[1]
  local top = (scene.view or (first and first.asset.view)) == "top"

  local buckets, order = {}, {}
  for _, entry in ipairs(entries) do
    local band = 0
    if top then
      local height = (entry.asset.maxHeight or 0) * (entry.scale or 1) * (entry.asset.scale or 1)
      band = #bands
      for index, limit in ipairs(bands) do
        if height < limit then band = index - 1; break end
      end
    end
    local cx, cy = math.floor(entry.x / chunk), top and math.floor(entry.y / chunk) or 0
    local key = band .. ":" .. cy .. ":" .. cx
    local bucket = buckets[key]
    if not bucket then
      bucket = {band = band, cx = cx, cy = cy, entries = {}}
      buckets[key] = bucket
      order[#order + 1] = bucket
    end
    bucket.entries[#bucket.entries + 1] = entry
  end
  table.sort(order, function(a, b)
    if a.band ~= b.band then return a.band < b.band end
    if a.cy ~= b.cy then return a.cy < b.cy end
    return a.cx < b.cx
  end)

  local list, run = {}, nil
  local function flush()
    if not run then return end
    for _, group in ipairs(run.groups) do
      if #group.rows == 1 then
        list[#list + 1] = {entry = group.entries[1]}
      else
        list[#list + 1] = {batch = {mesh = group.mesh, instances = Meshes.instances(group.rows),
          count = #group.rows, entries = group.entries, view = top and "top" or "side",
          left = group.left, top = group.top, right = group.right, bottom = group.bottom}}
      end
    end
    run = nil
  end
  for _, bucket in ipairs(order) do
    for _, entry in ipairs(bucket.entries) do
      local mesh
      if not (mode == "static" and moving[entry.asset.kind]) then mesh = assetMesh(entry.asset) end
      if mesh then
        run = run or {groups = {}, byAsset = {}, count = 0}
        local group = run.byAsset[entry.asset]
        if not group then
          group = {mesh = mesh, rows = {}, entries = {},
            left = math.huge, top = math.huge, right = -math.huge, bottom = -math.huge}
          run.byAsset[entry.asset] = group
          run.groups[#run.groups + 1] = group
        end
        local scale = entry.scale or 1
        -- The mesh is in the asset's own units, so an instance carries the asset's scale as well.
        group.rows[#group.rows + 1] = {entry.x, entry.y, scale * (entry.asset.scale or 1), entry.phase or 0}
        group.entries[#group.entries + 1] = entry
        local left, upper, right, bottom = entry.asset:bounds()
        left, upper = entry.x + left * scale, entry.y + upper * scale
        right, bottom = entry.x + right * scale, entry.y + bottom * scale
        group.left, group.top = math.min(group.left, left), math.min(group.top, upper)
        group.right, group.bottom = math.max(group.right, right), math.max(group.bottom, bottom)
        run.count = run.count + 1
        if run.count >= size then flush() end
      else
        flush()
        list[#list + 1] = {entry = entry}
      end
    end
    flush()
  end
  scene.drawList = list
  return scene
end

return Batch
