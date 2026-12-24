-- Convert PolyTrees' top-view facets to Y-up, flat-shaded triangle rows.
-- Everything here is CPU-only. The uploader owns the GPU resources.
local Geometry = {}
local abs, max, sqrt = math.abs, math.max, math.sqrt

local function finite(n)
  return type(n) == "number" and abs(n) < math.huge
end

local function positive(n, name)
  assert(finite(n) and n > 0, "polytrees3d: " .. name .. " must be finite and positive")
  return n
end

-- One palette texel per distinct shaded color, shared across the entire patch.
local function channel(value)
  return math.floor(math.min(1, max(0, value)) * 255 + 0.5)
end

local function paletteIndex(out, color, shade)
  local r, g, b = channel(color[1] * shade), channel(color[2] * shade), channel(color[3] * shade)
  local key = r * 65536 + g * 256 + b
  local found = out.lookup[key]
  if found then return found end
  local index = #out.colors
  out.colors[index + 1] = {r / 255, g / 255, b / 255}
  out.lookup[key] = index
  return index
end

local function vertex(out, point, index, nx, ny, nz)
  local x = out.x + point[1] * out.scale
  local y = out.y + point[2] * out.scale
  local z = out.z + point[3] * out.scale
  local e = out.extent
  e.x, e.y, e.z = max(e.x, abs(x)), max(e.y, abs(y)), max(e.z, abs(z))
  out.rows[#out.rows + 1] = {x, y, z, index, 0, nx, ny, nz}
end

local function triangle(out, a, b, c, color, side)
  local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local length = sqrt(nx * nx + ny * ny + nz * nz)
  if length < 1e-9 then return end
  if (side == "top" and ny < 0) or (side == "bottom" and ny > 0) then
    length, b, c = -length, c, b
  end
  nx, ny, nz = nx / length, ny / length, nz / length
  local shade = 1
  if side == "bottom" then
    shade = 0.68
  elseif side == "stem" then
    shade = 0.83 + 0.27 * (-nx + ny - nz)
  end
  local index = paletteIndex(out, color, shade)
  vertex(out, a, index, nx, ny, nz)
  vertex(out, b, index, nx, ny, nz)
  vertex(out, c, index, nx, ny, nz)
end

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
  local out = {rows = {}, colors = {}, lookup = {}, extent = {x = 0, y = 0, z = 0}}
  if source.entries then
    for _, entry in ipairs(source.entries) do
      append(out, entry.asset, entry.x * unit, entry.y * unit, (entry.scale or 1) * unit, options)
    end
  else
    append(out, source, 0, 0, unit, options)
  end
  assert(#out.rows > 0, "polytrees3d: cannot build a mesh from an empty patch")
  local width = math.ceil(sqrt(#out.colors))
  local height = math.ceil(#out.colors / width)
  for _, row in ipairs(out.rows) do
    local index = row[4]
    row[4], row[5] = (index % width + 0.5) / width, (math.floor(index / width) + 0.5) / height
  end
  return out.rows, out.extent, out.colors, width, height
end

return Geometry
