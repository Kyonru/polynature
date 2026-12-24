-- Shared CPU builder. Both generators emit one flat normal per triangle
-- and one palette per finished mesh, independent of how many assets it holds.
local Builder = {}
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

function Builder.triangle(out, a, b, c, color, side)
  local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local length = sqrt(nx * nx + ny * ny + nz * nz)
  if length == 0 or (type(side) == "string" and length < 1e-9) then return end
  -- Native solids supply an interior point for outward winding, including caps.
  if type(side) == "table" then
    local dot = nx * (a[1] - side[1]) + ny * (a[2] - side[2]) + nz * (a[3] - side[3])
    if dot < 0 then length, b, c = -length, c, b end
  end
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

Builder.finite = finite
Builder.positive = positive

function Builder.new()
  return {rows = {}, colors = {}, lookup = {}, extent = {x = 0, y = 0, z = 0}}
end

function Builder.finish(out)
  assert(#out.rows > 0, "polytrees3d: cannot build a mesh from an empty patch")
  local width = math.ceil(sqrt(#out.colors))
  local height = math.ceil(#out.colors / width)
  for _, row in ipairs(out.rows) do
    local index = row[4]
    row[4], row[5] = (index % width + 0.5) / width, (math.floor(index / width) + 0.5) / height
  end
  return out.rows, out.extent, out.colors, width, height
end

return Builder
