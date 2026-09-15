-- Batches: a scene's assets merged into shared meshes, so a big scene draws in a handful of calls.
-- Entries are grouped into chunks of the scene (and from above, into bands by height, so tall things
-- still cover short ones), and within each chunk consecutive entries that can share a mesh are
-- merged, keeping the scene's drawing order inside the chunk. Plants in a batch sway on the GPU from
-- their own phase, but take no pushers or impulses; mode "static" leaves plants and trees out of
-- batches, so they still react.
local Meshes = require("polytrees.meshes")

local Batch = {}

local moving = {tree = true, bush = true, flower = true, grass = true, fern = true}
-- From above, height bands in scene units: ground cover, low plants and stones, shrubs, trees.
local bands = {6, 30, 80}

-- Builds scene.drawList, which renderer:drawScene draws instead of the entries. Options: `mode`,
-- "all" (the default) or "static"; `chunk`, the chunk size in scene units (512); `size`, the most
-- entries in one batch (400). Build again after changing the entries.
function Batch.build(scene, options)
  options = options or {}
  local mode = options.mode or "all"
  assert(mode == "all" or mode == "static", "polytrees: batch mode must be all or static")
  local chunk, size = options.chunk or 512, options.size or 400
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
    if #run.items == 1 then
      list[#list + 1] = {entry = run.items[1].entry}
    else
      local parts, members = {}, {}
      for index, item in ipairs(run.items) do
        local entry = item.entry
        members[index] = entry
        local scale = (entry.scale or 1) * (entry.asset.scale or 1)
        for _, part in ipairs(item.parts) do
          -- An asset drawn alone bends in its own units and is then scaled, so in a batch, whose
          -- points are already scaled, the bend is scaled with them.
          local sway = part.sway and {part.sway[1], part.sway[2] * scale}
          parts[#parts + 1] = {part[1], part[2], part[3], part[4], sway = sway, span = part.span or item.span, flat = part.flat,
            scale = scale, originX = entry.x, originY = entry.y, view = entry.asset.view}
        end
      end
      list[#list + 1] = {batch = {mesh = Meshes.build(parts, true), entries = members, view = top and "top" or "side",
        left = run.left, top = run.top, right = run.right, bottom = run.bottom}}
    end
    run = nil
  end
  for _, bucket in ipairs(order) do
    for _, entry in ipairs(bucket.entries) do
      local parts, span
      if entry.asset.batchParts and not (mode == "static" and moving[entry.asset.kind]) then
        parts, span = entry.asset:batchParts(entry.phase)
      end
      if parts then
        local scale = entry.scale or 1
        local left, upper, right, bottom = entry.asset:bounds()
        left, upper = entry.x + left * scale, entry.y + upper * scale
        right, bottom = entry.x + right * scale, entry.y + bottom * scale
        run = run or {items = {}, left = left, top = upper, right = right, bottom = bottom}
        run.items[#run.items + 1] = {entry = entry, parts = parts, span = span}
        run.left, run.top = math.min(run.left, left), math.min(run.top, upper)
        run.right, run.bottom = math.max(run.right, right), math.max(run.bottom, bottom)
        if #run.items >= size then flush() end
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
