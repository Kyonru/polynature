-- Meshes for generated assets. Every facet of a list is fanned into triangles with per-vertex
-- colours, so an asset draws in a few calls instead of one per triangle. Assets build their
-- meshes on first draw, since meshes need a graphics context, and refresh the colours in place
-- after a relight. Parts are {facets, dx, dy}: a facet list and the offset its points are
-- drawn at. A built mesh is a handle, {mesh = Mesh, ...}; draw handle.mesh.
local Meshes = {}

-- With LuaJIT's FFI, a handle keeps its vertices in a byte buffer, and a relight writes the new
-- colours straight into it rather than building a table per vertex again.
local hasFFI, ffi = pcall(require, "ffi")

local format = {{"VertexPosition", "float", 2}, {"VertexColor", "float", 4}}

local function vertices(parts)
  local result = {}
  for _, part in ipairs(parts) do
    local dx, dy = part[2] or 0, part[3] or 0
    for _, facet in ipairs(part[1]) do
      local p, c = facet.points, facet.color
      local r, g, b, a = c[1], c[2], c[3], c[4] or 1
      local firstX, firstY = p[1] + dx, p[2] + dy
      for k = 3, #p - 3, 2 do
        result[#result + 1] = {firstX, firstY, r, g, b, a}
        result[#result + 1] = {p[k] + dx, p[k + 1] + dy, r, g, b, a}
        result[#result + 1] = {p[k + 2] + dx, p[k + 3] + dy, r, g, b, a}
      end
    end
  end
  return result
end

-- A mesh handle for the parts, or `handle` refreshed with their current colours; the parts
-- must hold the same facets they were built from. nil when there is nothing to draw.
function Meshes.build(parts, handle)
  if handle and handle.floats then
    local floats, index = handle.floats, 0
    for _, part in ipairs(parts) do
      for _, facet in ipairs(part[1]) do
        local c = facet.color
        local r, g, b, a = c[1], c[2], c[3], c[4] or 1
        for _ = 1, (#facet.points / 2 - 2) * 3 do
          floats[index + 2], floats[index + 3], floats[index + 4], floats[index + 5] = r, g, b, a
          index = index + 6
        end
      end
    end
    handle.mesh:setVertices(handle.data)
    return handle
  end
  local list = vertices(parts)
  if #list == 0 then return nil end
  if handle then
    handle.mesh:setVertices(list)
    return handle
  end
  handle = {mesh = love.graphics.newMesh(format, list, "triangles", "dynamic")}
  if hasFFI and love.data and love.data.newByteData then
    -- Two float positions and four float colours: 24 bytes a vertex, as the mesh lays them out.
    local data = love.data.newByteData(#list * 24)
    local floats = ffi.cast("float*", data:getFFIPointer())
    for index, vertex in ipairs(list) do
      local base = (index - 1) * 6
      for k = 1, 6 do floats[base + k - 1] = vertex[k] end
    end
    handle.data, handle.floats = data, floats
  end
  return handle
end

-- How many triangles the parts draw.
function Meshes.triangles(parts)
  local total = 0
  for _, part in ipairs(parts) do
    for _, facet in ipairs(part[1]) do total = total + #facet.points / 2 - 2 end
  end
  return total
end

-- The parts' bounds as left, top, right, bottom; all zero when they are empty.
function Meshes.bounds(parts)
  local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
  for _, part in ipairs(parts) do
    local dx, dy = part[2] or 0, part[3] or 0
    for _, facet in ipairs(part[1]) do
      local p = facet.points
      for k = 1, #p - 1, 2 do
        left, right = math.min(left, p[k] + dx), math.max(right, p[k] + dx)
        top, bottom = math.min(top, p[k + 1] + dy), math.max(bottom, p[k + 1] + dy)
      end
    end
  end
  if left == math.huge then return 0, 0, 0, 0 end
  return left, top, right, bottom
end

return Meshes
