-- Convert PolyTrees' top-view facets to Y-up, flat-shaded triangle rows.
-- Everything here is CPU-only. The uploader owns the GPU resources.
local Geometry = {}
local Builder = require("polytrees3d.builder")
local finite, positive, triangle = Builder.finite, Builder.positive, Builder.triangle
local sqrt = math.sqrt

-- Grow a tapered tube along the actual branch, including vertical trunks.
-- The generator stores X, map Y, altitude for each endpoint.
local function tube(out, s, color)
  local a, b = {s[1], s[3], s[2]}, {s[4], s[6], s[5]}
  local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local horizontal = sqrt(dx * dx + dz * dz)
  local length = sqrt(horizontal * horizontal + dy * dy)
  if length < 1e-8 then return end
  local ux, uz = 1, 0
  if horizontal > 0 then ux, uz = dz / horizontal, -dx / horizontal end
  local vx, vy, vz = dy * uz / length, horizontal / length, -dy * ux / length
  local count = s[7] < 2 and 4 or 7
  local lastA, lastB
  for i = 0, count do
    local angle = i * 2 * math.pi / count
    local co, si = math.cos(angle), math.sin(angle)
    local x, y, z = ux * co + vx * si, vy * si, uz * co + vz * si
    local p = {a[1] + x * s[7], a[2] + y * s[7], a[3] + z * s[7]}
    local q = {b[1] + x * s[8], b[2] + y * s[8], b[3] + z * s[8]}
    if lastA then
      triangle(out, lastA, p, q, color, "stem")
      triangle(out, lastA, q, lastB, color, "stem")
      triangle(out, a, p, lastA, color, "stem")
      triangle(out, b, lastB, q, color, "stem")
    end
    lastA, lastB = p, q
  end
end

local function facets(out, list, dx, dz, kind)
  for _, face in ipairs(list) do
    local p, h = face.points, face.relief or face.heights
    local first, previous
    for i = 1, #p / 2 do
      local height = h and h[i] or 0
      if kind == "grass" and (i == 1 or i == #p / 2) then height = 0 end
      local point = {p[i * 2 - 1] + dx, height, p[i * 2] + dz}
      if previous then triangle(out, first, previous, point, face.color, "top") end
      if first then previous = point else first = point end
    end
  end
  if list.rim and list[1] then
    local center = {dx, list.bottom, dz}
    for i, a in ipairs(list.rim) do
      local b = list.rim[i % #list.rim + 1]
      triangle(out, center, {dx + a.x, a.h, dz + a.y}, {dx + b.x, b.h, dz + b.y}, list[1].base, "bottom")
    end
  end
end

local function append(out, asset, x, z, scale, options)
  assert(asset.view == "top", 'polytrees3d: mesh needs view = "top"')
  out.x, out.z = x, z
  out.y = 0
  if options.elevation then out.y = options.elevation(x, z) end
  assert(finite(out.y), "polytrees3d: elevation must return a finite height")
  out.scale = positive(scale * asset.scale, "asset scale")
  if asset.kind == "tree" then
    if asset.segments then
      for _, segment in ipairs(asset.segments) do tube(out, segment, asset.trunkColor) end
    else
      local radius = asset.trunkWidth * 0.5
      tube(out, {0, 0, 0, 0, 0, asset.trunkHeight, radius, radius * 0.65}, asset.trunkColor)
    end
    for _, crown in ipairs(asset.canopies) do
      facets(out, crown.triangles, crown.x, crown.y)
    end
  else
    if asset.supports then
      for _, piece in ipairs(asset.supports) do tube(out, piece.segment, piece.color) end
    end
    facets(out, asset.static, 0, 0, asset.kind)
    for _, group in ipairs(asset.rigidGroups) do facets(out, group.facets, 0, 0) end
  end
end

function Geometry.build(source, options)
  options = options or {}
  local unit = 1 / positive(options.pixelsPerUnit or 32, "pixelsPerUnit")
  local out = Builder.new()
  if source.entries then
    for _, entry in ipairs(source.entries) do
      append(out, entry.asset, entry.x * unit, entry.y * unit, (entry.scale or 1) * unit, options)
    end
  else
    append(out, source, 0, 0, unit, options)
  end
  return Builder.finish(out)
end

return Geometry
