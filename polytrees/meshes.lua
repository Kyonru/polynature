-- Meshes for generated assets. Every facet of a list is fanned into triangles, and each vertex
-- carries what the material shader needs to light and style its facet (see shaders/material.glsl).
-- Lighting happens on the GPU, so meshes are built once, on first draw, and never change: moving
-- the light or changing the colour style costs nothing. Parts are {facets, dx, dy}: a facet list
-- and the offset its points are drawn at. A built mesh is a handle, {mesh = Mesh}.
local Meshes = {}

local hasFFI, ffi = pcall(require, "ffi")

Meshes.format = {
  {"VertexPosition", "float", 2},
  {"FacetBase", "float", 4},    -- base colour, before light
  {"FacetNormal", "float", 3},  -- unit direction the facet faces
  {"FacetShade", "float", 4},   -- bias, lowest and highest share of the light, per-facet random
  {"FacetCorner", "float", 3},  -- which corner of its triangle; see each()
  {"FacetHeight", "float", 1},  -- height above the ground, for top-view assets (0 in side view)
  {"FacetMaterial", "float", 1}, -- what the facet is, for seasons and snow; see Meshes.build
}
local stride = 18      -- floats per vertex, in the order above
local unlimited = 1000 -- a light share no facet reaches, for facets without limits

-- Calls emit(x, y, facet, random, cornerX, cornerY, cornerZ, height, material) for every vertex. A facet polygon is
-- fanned from its first point, and each triangle's corners are (1,0,0), (0,1,0) and (0,0,1), so a
-- surface can tell how near a pixel is to an edge. The edges a fan adds inside a polygon get that
-- corner value pushed past 1, so styles that draw along edges show only the facet's own outline.
local function each(parts, emit)
  for _, part in ipairs(parts) do
    local dx, dy = part[2] or 0, part[3] or 0
    for _, facet in ipairs(part[1]) do
      local p = facet.points
      local triangles = #p / 2 - 2
      local random = (math.sin(p[1] * 12.9898 + p[2] * 78.233) * 43758.5453) % 1
      local heights = facet.heights
      local material = facet.material or part[4] or 0
      for t = 1, triangles do
        local k = 2 * t + 1
        local innerFirst = t > 1 and 1 or 0         -- the fan's first point to this triangle's second
        local innerLast = t < triangles and 1 or 0  -- this triangle's third point back to the first
        emit(p[1] + dx, p[2] + dy, facet, random, 1, innerLast, innerFirst, heights and heights[1] or 0, material)
        emit(p[k] + dx, p[k + 1] + dy, facet, random, 0, 1 + innerLast, innerFirst,
          heights and heights[(k + 1) / 2] or 0, material)
        emit(p[k + 2] + dx, p[k + 3] + dy, facet, random, 0, innerLast, 1 + innerFirst,
          heights and heights[(k + 3) / 2] or 0, material)
      end
    end
  end
end

local function vertexCount(parts)
  local total = 0
  for _, part in ipairs(parts) do
    for _, facet in ipairs(part[1]) do total = total + (#facet.points / 2 - 2) * 3 end
  end
  return total
end

-- A mesh handle for the parts, or nil when there is nothing to draw. A part's fourth value is what
-- its facets are made of, for seasons and snow, unless a facet has its own `material`: 0 wood, stone
-- and anything else, 1 broadleaf foliage, 2 evergreen foliage, 3 grass and herbs, 4 blooms.
function Meshes.build(parts)
  local count = vertexCount(parts)
  if count == 0 then return nil end
  local mesh
  if hasFFI and love.data and love.data.newByteData then
    local data = love.data.newByteData(count * stride * 4)
    local floats = ffi.cast("float*", data:getFFIPointer())
    local i = 0
    each(parts, function(x, y, facet, random, cornerX, cornerY, cornerZ, height, material)
      local base, limit = facet.base, facet.limit
      floats[i + 16], floats[i + 17] = height, material
      floats[i], floats[i + 1] = x, y
      floats[i + 2], floats[i + 3], floats[i + 4], floats[i + 5] = base[1], base[2], base[3], base[4] or 1
      floats[i + 6], floats[i + 7], floats[i + 8] = facet.nx, facet.ny, facet.nz
      floats[i + 9] = facet.bias or 0
      floats[i + 10] = limit and limit[1] or -unlimited
      floats[i + 11] = limit and limit[2] or unlimited
      floats[i + 12] = random
      floats[i + 13], floats[i + 14], floats[i + 15] = cornerX, cornerY, cornerZ
      i = i + stride
    end)
    mesh = love.graphics.newMesh(Meshes.format, count, "triangles", "static")
    mesh:setVertices(data)
  else
    local list = {}
    each(parts, function(x, y, facet, random, cornerX, cornerY, cornerZ, height, material)
      local base, limit = facet.base, facet.limit
      list[#list + 1] = {
        x, y, base[1], base[2], base[3], base[4] or 1, facet.nx, facet.ny, facet.nz,
        facet.bias or 0, limit and limit[1] or -unlimited, limit and limit[2] or unlimited, random,
        cornerX, cornerY, cornerZ, height, material,
      }
    end)
    mesh = love.graphics.newMesh(Meshes.format, list, "triangles", "static")
  end
  return {mesh = mesh}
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
