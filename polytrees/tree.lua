local Options = require("polytrees.options")
local Lighting = require("polytrees.lighting")
local Meshes = require("polytrees.meshes")
local Detail = require("polytrees.detail")
local Materials = require("polytrees.materials")

-- The light's share of a crown facet's shade, before its colour noise and underside shadow.
local canopyLimit = {-0.48, 0.34}

local Tree = {}
Tree.__index = Tree

local tau = math.pi * 2

local function clamp(value, low, high)
  return math.max(low, math.min(high, value))
end

local function mix(a, b, amount)
  return a + (b - a) * amount
end

-- A shaded colour remembers the colour and tone it came from, so a facet made from it can be
-- relit (see lighting.lua).
local function shade(color, amount)
  if amount >= 0 then
    return {
      mix(color[1], 1, amount),
      mix(color[2], 1, amount),
      mix(color[3], 1, amount),
      color[4] or 1,
      base = color, tone = amount,
    }
  end
  return {
    color[1] * (1 + amount),
    color[2] * (1 + amount),
    color[3] * (1 + amount),
    color[4] or 1,
    base = color, tone = amount,
  }
end

local function point(x, y)
  return {x = x, y = y}
end

local function colorDistance(seed, x, y)
  return math.sin(seed * 1.731 + x * 0.047 + y * 0.031) * 0.5 + 0.5
end

-- Point-in-polygon for a list of {x, y} points.
local function insidePolygon(x, y, polygon)
  local inside, j = false, #polygon
  for i = 1, #polygon do
    local a, b = polygon[i], polygon[j]
    if (a.y > y) ~= (b.y > y) and x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x then
      inside = not inside
    end
    j = i
  end
  return inside
end

-- Delaunay triangulation (Bowyer-Watson) of a small point set, as index triples. The
-- result is sorted so the same points always give the same triangle order.
local function delaunay(points)
  local count = #points
  local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
  for _, p in ipairs(points) do
    minX, maxX = math.min(minX, p.x), math.max(maxX, p.x)
    minY, maxY = math.min(minY, p.y), math.max(maxY, p.y)
  end
  local size = math.max(maxX - minX, maxY - minY) * 20 + 1
  local midX, midY = (minX + maxX) * 0.5, (minY + maxY) * 0.5
  local all = {}
  for index, p in ipairs(points) do all[index] = p end
  all[count + 1] = point(midX - size, midY - size)
  all[count + 2] = point(midX, midY + size)
  all[count + 3] = point(midX + size, midY - size)

  local function circumcircle(t)
    local a, b, c = all[t[1]], all[t[2]], all[t[3]]
    local d = 2 * (a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y))
    if math.abs(d) < 1e-9 then return 0, 0, math.huge end
    local a2, b2, c2 = a.x * a.x + a.y * a.y, b.x * b.x + b.y * b.y, c.x * c.x + c.y * c.y
    local ux = (a2 * (b.y - c.y) + b2 * (c.y - a.y) + c2 * (a.y - b.y)) / d
    local uy = (a2 * (c.x - b.x) + b2 * (a.x - c.x) + c2 * (b.x - a.x)) / d
    return ux, uy, (a.x - ux) ^ 2 + (a.y - uy) ^ 2
  end

  local triangles = {{count + 1, count + 2, count + 3}}
  for index = 1, count do
    local p = all[index]
    local kept, edges, order = {}, {}, {}
    for _, t in ipairs(triangles) do
      local ux, uy, r2 = circumcircle(t)
      if (p.x - ux) ^ 2 + (p.y - uy) ^ 2 < r2 then
        for k = 1, 3 do
          local e1, e2 = t[k], t[k % 3 + 1]
          local key = math.min(e1, e2) * 4096 + math.max(e1, e2)
          if edges[key] then
            edges[key].count = edges[key].count + 1
          else
            edges[key] = {e1, e2, count = 1}
            order[#order + 1] = key
          end
        end
      else
        kept[#kept + 1] = t
      end
    end
    triangles = kept
    for _, key in ipairs(order) do
      local edge = edges[key]
      if edge.count == 1 then triangles[#triangles + 1] = {edge[1], edge[2], index} end
    end
  end

  local result = {}
  for _, t in ipairs(triangles) do
    if t[1] <= count and t[2] <= count and t[3] <= count then
      local sorted = {t[1], t[2], t[3]}
      table.sort(sorted)
      result[#result + 1] = sorted
    end
  end
  table.sort(result, function(a, b)
    if a[1] ~= b[1] then return a[1] < b[1] end
    if a[2] ~= b[2] then return a[2] < b[2] end
    return a[3] < b[3]
  end)
  return result
end


local function canopyRadius(style, angle)
  local sx = style.width
  local sy = style.height
  local c, s = math.cos(angle), math.sin(angle)
  local ellipse = 1 / math.sqrt((c / sx) ^ 2 + (s / sy) ^ 2)
  if style.shape == "umbrella" then
    local flatten = s < 0 and 1 or (0.79 + math.abs(c) * 0.13)
    return ellipse * flatten
  elseif style.shape == "column" then
    return ellipse * (0.9 + 0.09 * math.cos(angle * 3))
  elseif style.shape == "pear" then
    return ellipse * (1 + 0.17 * s)
  elseif style.shape == "wild" then
    return ellipse * (0.9 + 0.10 * math.sin(angle * 5 + 0.8))
  elseif style.shape == "broad" then
    return ellipse * (0.94 + 0.08 * math.cos(angle * 4 - 0.6))
  elseif style.shape == "droop" then
    return ellipse * (0.93 + 0.10 * math.sin(angle * 3 + 1.1))
  end
  return ellipse
end

-- A low-poly crown: a lumpy silhouette filled with a few large, irregular facets, each lit as
-- a flat plane on a dome. Light on one side and shade on the other give the cut,
-- gem-like planes of hand-drawn low-poly trees, rather than rings of wedges around a hub.
local function makeCanopy(rng, style, baseColor, seed)
  local width, height = style.width, style.height
  -- Detail scales how many points build the crown; at 1 the counts are the kit's own.
  local detail = style.detail or 1

  -- The silhouette: the shape's outline, broken into soft lumps and flattened underneath.
  local outline = {}
  local count = math.max(6, math.floor(math.max(16, (style.sectors or 11) * 2) * detail + 0.5))
  -- A spiky crown takes fewer, longer points, an even number so they alternate cleanly.
  if style.shape == "spiky" and not style.top then
    count = math.max(8, math.floor(math.max(10, style.sectors or 11) * detail + 0.5))
    count = count + count % 2
  end
  local lean = rng:random(-8, 8)
  local lobePhase = rng:random() * tau
  local lobeCount = rng:random(3, 5)
  -- How deep the broad lobes cut: a wild crown is ragged, a round one nearly smooth.
  local lobeDepth = ({wild = 0.17, broad = 0.14, droop = 0.12, round = 0.07, column = 0.08})[style.shape] or 0.1
  if style.shape == "wild" then lobeCount = lobeCount + 1 end
  for index = 1, count do
    local angle = (index - 1) / count * tau + rng:random(-6, 6) / 100
    -- Broad lobes plus small bites, so the edge reads as clumps of leaves, not a gem.
    local radius = canopyRadius(style, angle) * 1.12
      * (1 - lobeDepth * 0.8 + lobeDepth * math.sin(angle * lobeCount + lobePhase))
      * (index % 2 == 0 and rng:random(84, 96) or rng:random(98, 110)) / 100
    if style.shape == "spiky" then
      radius = radius * (index % 2 == 0 and 0.7 or 1.15)
    end
    local x, y = math.cos(angle) * radius, math.sin(angle) * radius
    -- From the side the underside is flattened and the shape bends; from above a crown stays round.
    if not style.top then
      if y > 0 then y = y * 0.72 end
      x = x + lean * (-y / height)
      if style.shape == "conifer" then
        local vertical = clamp((y / height + 1) * 0.5, 0, 1)
        x = x * (0.18 + vertical * 0.95)
        y = y - height * 0.04
      elseif style.shape == "umbrella" then
        -- Wide and flat: a low dome over a flat underside.
        x = x * 1.3
        y = y < 0 and y * 0.62 or y * 0.4
      elseif style.shape == "column" then
        x, y = x * 0.64, y * 1.2
      elseif style.shape == "pear" then
        -- Narrow at the top, full at the bottom.
        -- Measured over the crown's real span: its top reaches about 1.1 heights up, and its
        -- flattened underside about 0.6 down.
        x = x * mix(1.22, 0.42, clamp((-y / height + 0.6) / 1.7, 0, 1))
      elseif style.shape == "broad" then
        x, y = x * 1.22, y * 0.84
      elseif style.shape == "windswept" then
        -- Blown to one side: the crown streams downwind and its windward side is pared back.
        if x < 0 then x = x * 0.72 end
        x = x + (-y / height + 0.4) * width * 0.38
        y = y + math.max(0, x / width - 0.2) * height * 0.22
      elseif style.shape == "droop" then
        -- Weeping: from the shoulders down, the outer edges fall away in a smooth curve, most at the
        -- sides and not at all at the top, so the crown hangs like a curtain rather than a sail.
        -- The middle of the underside lifts a little, so the hanging sides frame it.
        local reach = clamp(math.abs(x) / (width * 1.05), 0, 1)
        local lower = clamp((y / height + 0.45) / 0.6, 0, 1)
        y = y + ((1 - math.cos(reach * math.pi * 0.5)) - (1 - reach) * 0.18) * lower * height
        x = x * 1.08
      end
    end
    outline[index] = point(x, y)
  end
  -- Trim lone points that jut well past both neighbours, which read as thorns, not leaves.
  if style.shape ~= "spiky" then
    local lengths = {}
    for index, p in ipairs(outline) do lengths[index] = math.sqrt(p.x * p.x + p.y * p.y) end
    for index, p in ipairs(outline) do
      local limit = (lengths[(index - 2) % count + 1] + lengths[index % count + 1]) * 0.5 * 1.12
      if lengths[index] > limit then
        p.x, p.y = p.x * limit / lengths[index], p.y * limit / lengths[index]
      end
    end
  end

  -- A few interior points kept well apart, so the facets come out large. They are sampled over the
  -- outline's own bounds, since a shape may stretch the crown well past its width or height.
  local interior = {}
  local wanted = math.max(1, math.floor(math.max(6, (style.rings or 3) * 4 + rng:random(0, 4)) * detail + 0.5))
  local spacing = math.min(width, height) * 0.3 / math.sqrt(detail)
  local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
  for _, p in ipairs(outline) do
    minX, maxX = math.min(minX, p.x), math.max(maxX, p.x)
    minY, maxY = math.min(minY, p.y), math.max(maxY, p.y)
  end
  local middleX, middleY = (minX + maxX) * 0.5, (minY + maxY) * 0.5
  local halfWidth, halfHeight = (maxX - minX) * 0.5, (maxY - minY) * 0.5
  for _ = 1, 240 do
    if #interior >= wanted then break end
    local x = middleX + rng:random(-100, 100) / 100 * halfWidth * 0.85
    local y = middleY + rng:random(-100, 100) / 100 * halfHeight * 0.85
    if insidePolygon(x, y, outline) then
      local clear = true
      for _, p in ipairs(interior) do
        if (p.x - x) ^ 2 + (p.y - y) ^ 2 < spacing * spacing then clear = false; break end
      end
      if clear then
        for _, p in ipairs(outline) do
          if (p.x - x) ^ 2 + (p.y - y) ^ 2 < (spacing * 0.5) ^ 2 then clear = false; break end
        end
      end
      if clear then interior[#interior + 1] = point(x, y) end
    end
  end

  local points, heights = {}, {}
  for index, p in ipairs(outline) do
    points[index] = p
    heights[index] = rng:random(0, 25) / 100
  end
  -- Detail where it shows: a ring of extra points just inside the outline breaks the silhouette
  -- into small facets, while the interior keeps its few large, bold ones.
  -- Low detail leaves the silhouette as bold as the rest.
  local rimClearance = spacing * 0.35
  for index = 1, detail >= 0.75 and count or 0 do
    local a, b = outline[index], outline[index % count + 1]
    local inset = rng:random(82, 90) / 100
    local x, y = (a.x + b.x) * 0.5 * inset, (a.y + b.y) * 0.5 * inset
    local clear = insidePolygon(x, y, outline)
    for _, p in ipairs(interior) do
      if not clear then break end
      if (p.x - x) ^ 2 + (p.y - y) ^ 2 < rimClearance * rimClearance then clear = false end
    end
    if clear then
      points[#points + 1] = point(x, y)
      heights[#points] = rng:random(10, 35) / 100
    end
  end
  -- The dome peaks up and to the left of centre, towards the light.
  local peakX, peakY = -width * 0.12, -height * 0.2
  if style.top then peakX, peakY = 0, 0 end
  for _, p in ipairs(interior) do
    points[#points + 1] = p
    local dx, dy = (p.x - peakX) / width, (p.y - peakY) / height
    heights[#points] = math.max(0.25, 1 - math.sqrt(dx * dx + dy * dy) * 1.15) + rng:random(-12, 12) / 100
  end

  local triangles = {}
  local depth = math.min(width, height)
  for _, t in ipairs(delaunay(points)) do
    local a, b, c = points[t[1]], points[t[2]], points[t[3]]
    local cx, cy = (a.x + b.x + c.x) / 3, (a.y + b.y + c.y) / 3
    if insidePolygon(cx, cy, outline) then
      local az, bz, cz = heights[t[1]] * depth, heights[t[2]] * depth, heights[t[3]] * depth
      local ux, uy, uz = b.x - a.x, b.y - a.y, bz - az
      local vx, vy, vz = c.x - a.x, c.y - a.y, cz - az
      local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
      if nz < 0 then nx, ny, nz = -nx, -ny, -nz end
      local length = math.sqrt(nx * nx + ny * ny + nz * nz)
      if length < 1e-9 then nx, ny, nz, length = 0, 0, 1, 1 end
      -- Colour noise, and the lower crown sitting in its own shade, ride on top of the light,
      -- which follows the facet's normal (see lighting.lua).
      local bias = colorDistance(seed, cx, cy) * 0.14 - 0.07
      if cy > height * 0.12 and not style.top then bias = bias - 0.1 end
      triangles[#triangles + 1] = Lighting.newFacet({a.x, a.y, b.x, b.y, c.x, c.y}, baseColor,
        nx / length, ny / length, nz / length, bias, canopyLimit)
      if style.top then
        -- Seen from above, the dome is the crown's real shape: its heights sit on top of `topBase`.
        local base, thickness = style.topBase or 0, style.topThickness or height
        triangles[#triangles].heights = {
          base + heights[t[1]] * thickness, base + heights[t[2]] * thickness, base + heights[t[3]] * thickness,
        }
      end
    end
  end
  if style.top then
    -- The Scene3D adapter closes the underside along this same seeded rim.
    triangles.rim = outline
    triangles.bottom = (style.topBase or 0) - (style.topThickness or height) * 0.26
    for index, vertex in ipairs(outline) do
      vertex.h = (style.topBase or 0) + heights[index] * (style.topThickness or height)
    end
  end
  return triangles
end

-- How far up the trunk each shape's crown underside sits, as a share of the trunk's height.
local crownSeat = {
  round = 0.45, umbrella = 0.85, column = 0.22, pear = 0.35, wild = 0.45, broad = 0.55,
  droop = 0.5, conifer = 0.25, windswept = 0.5, spiky = 0.42,
}

local function copyStyle(style, overrides)
  local result = {}
  for key, value in pairs(style) do result[key] = value end
  for key, value in pairs(overrides) do result[key] = value end
  return result
end

local function addCanopy(canopies, rng, style, color, seed, x, y)
  canopies[#canopies + 1] = {
    x = x or 0,
    y = y or 0,
    triangles = makeCanopy(rng, style, color, seed),
  }
end

local function makeCanopies(rng, options)
  local canopies = {}
  if options.arrangement == "clustered" then
    local lobe = copyStyle(options, {
      shape = options.lobeShape or "wild",
      width = options.width * 0.62,
      height = options.height * 0.70,
      sectors = math.max(7, (options.sectors or 10) - 2),
      rings = options.rings or 2,
    })
    addCanopy(canopies, rng, lobe, shade(options.color, -0.10), options.seed + 31,
      -options.width * 0.34, options.height * 0.10)
    addCanopy(canopies, rng, lobe, shade(options.color, -0.03), options.seed + 67,
      options.width * 0.32, options.height * 0.13)
    addCanopy(canopies, rng, copyStyle(lobe, {
      width = lobe.width * 0.95,
      height = lobe.height * 0.94,
    }), shade(options.color, 0.07), options.seed + 101,
      options.width * 0.02, -options.height * 0.24)
  elseif options.arrangement == "tiered" then
    -- Three tiers unless asked; more tiers are each shorter and span the same height.
    local tiers = options.tiers or 3
    for tier = 1, tiers do
      local tierStyle = copyStyle(options, {
        shape = "conifer",
        width = options.width * (1 - (tier - 1) * 0.54 / tiers),
        height = options.height * 1.56 / tiers,
        sectors = math.max(7, (options.sectors or 9) - 1),
        rings = 2,
      })
      addCanopy(canopies, rng, tierStyle, shade(options.color, (tier - (tiers + 1) / 2) * 0.06),
        options.seed + tier * 43, 0, options.height * 0.30 - tier * options.height * 0.84 / tiers)
    end
  else
    addCanopy(canopies, rng, options, options.color, options.seed, 0, 0)
  end
  return canopies
end

local function segmentCorners(x1, y1, x2, y2, width1, width2)
  local dx, dy = x2 - x1, y2 - y1
  local length = math.max(1, math.sqrt(dx * dx + dy * dy))
  local nx, ny = -dy / length, dx / length
  return
    point(x1 + nx * width1, y1 + ny * width1),
    point(x1 - nx * width1, y1 - ny * width1),
    point(x2 + nx * width2, y2 + ny * width2),
    point(x2 - nx * width2, y2 - ny * width2)
end

local function addWoodFacet(facets, a, b, c, color)
  facets[#facets + 1] = Lighting.toneFacet({a.x, a.y, b.x, b.y, c.x, c.y}, color)
end

local function addWoodSegment(facets, x1, y1, x2, y2, width1, width2,
    color, flip)
  local nearLeft, nearRight, farLeft, farRight =
    segmentCorners(x1, y1, x2, y2, width1, width2)
  if flip then
    addWoodFacet(facets, nearLeft, nearRight, farRight, shade(color, 0.15))
    addWoodFacet(facets, nearLeft, farRight, farLeft, shade(color, -0.17))
  else
    addWoodFacet(facets, nearLeft, nearRight, farLeft, shade(color, 0.18))
    addWoodFacet(facets, nearRight, farRight, farLeft, shade(color, -0.19))
  end
end

local function addWoodJoint(facets, x, y, radius, color)
  local center = point(x, y)
  local left = point(x - radius, y)
  local top = point(x, y - radius * 0.82)
  local right = point(x + radius, y)
  local bottom = point(x, y + radius * 0.82)
  addWoodFacet(facets, center, left, top, shade(color, 0.16))
  addWoodFacet(facets, center, top, right, shade(color, 0.05))
  addWoodFacet(facets, center, right, bottom, shade(color, -0.19))
  addWoodFacet(facets, center, bottom, left, shade(color, -0.07))
end

local function addRoots(facets, tree, spread)
  local width = tree.trunkWidth
  addWoodFacet(facets, point(-width * 0.15, -4), point(-width * spread, 2),
    point(width * 0.12, 1), shade(tree.trunkColor, 0.08))
  addWoodFacet(facets, point(width * 0.05, -5), point(width * spread * 0.94, 2),
    point(-width * 0.10, 1), shade(tree.trunkColor, -0.20))
end

local function makeForkedWood(rng, tree, options)
  local facets = {}
  local width = tree.trunkWidth
  local height = tree.trunkHeight
  local lowerX = rng:random(-4, 4)
  local lowerY = -height * rng:random(32, 42) / 100
  local forkX = tree.lean + rng:random(-3, 3)
  local forkY = -height * rng:random(66, 75) / 100

  -- Low triangular root planes replace the old horizontal "feet" and make
  -- the base feel like the widest part of a single tapering silhouette.
  addRoots(facets, tree, 1.55)

  -- Forks are generated first so the central trunk planes overlap their
  -- bases, visually welding every limb into one continuous piece of wood.
  local branchCount = options.branches or 3
  for index = 1, branchCount do
    local side = index % 2 == 0 and 1 or -1
    local startAmount = 0.48 + index * 0.075
    local startY = -height * math.min(startAmount, 0.76)
    local startX = mix(lowerX, forkX,
      clamp((startY - lowerY) / (forkY - lowerY), 0, 1))
    local endX = tree.lean + side * options.width * rng:random(30, 49) / 100
    local endY = math.min(tree.canopyY + options.height * rng:random(10, 36) / 100,
      tree.canopyY + tree.crownBottom * 0.8)
    local elbowX = mix(startX, endX, 0.48) + side * rng:random(2, 7)
    local elbowY = mix(startY, endY, 0.48) + rng:random(-4, 3)
    addWoodSegment(facets, startX, startY, elbowX, elbowY,
      width * 0.35, width * 0.20, tree.trunkColor, index % 2 == 0)
    addWoodSegment(facets, elbowX, elbowY, endX, endY,
      width * 0.21, width * 0.055, tree.trunkColor, index % 2 ~= 0)
    addWoodJoint(facets, elbowX, elbowY, width * 0.22, tree.trunkColor)
  end

  addWoodSegment(facets, 0, 0, lowerX, lowerY,
    width, width * 0.68, tree.trunkColor, false)
  addWoodSegment(facets, lowerX, lowerY, forkX, forkY,
    width * 0.70, width * 0.43, tree.trunkColor, true)
  addWoodSegment(facets, forkX, forkY, tree.lean, tree.canopyY + options.height * 0.04,
    width * 0.44, width * 0.07, tree.trunkColor, false)
  addWoodJoint(facets, lowerX, lowerY, width * 0.70, tree.trunkColor)
  addWoodJoint(facets, forkX, forkY, width * 0.46, tree.trunkColor)
  return facets
end

local function makeClassicWood(rng, tree, options)
  local facets = {}
  local width = tree.trunkWidth
  local height = tree.trunkHeight
  local bendX = tree.lean * 0.35 + rng:random(-2, 2)
  local bendY = -height * rng:random(43, 53) / 100
  local topX = tree.lean
  local topY = math.min(tree.canopyY + options.height * 0.17, tree.canopyY + tree.crownBottom * 0.6)

  -- A quieter trunk type: one readable taper with only a couple of forks.
  -- Branches are laid down first and then covered by the trunk and joint cap.
  local branchCount = math.min(options.branches or 2, 2)
  for index = 1, branchCount do
    local side = index % 2 == 0 and 1 or -1
    local amount = 0.63 + index * 0.09
    local startX = mix(bendX, topX, amount)
    local startY = mix(bendY, topY, amount)
    local endX = topX + side * options.width * rng:random(30, 43) / 100
    -- Tucked just inside the crown's underside, so a limb shows beneath a wide crown but its tip
    -- never pokes out below it.
    local endY = math.min(tree.canopyY + options.height * rng:random(18, 38) / 100,
      tree.canopyY + tree.crownBottom * 0.8)
    addWoodSegment(facets, startX, startY, endX, endY,
      width * 0.27, width * 0.055, tree.trunkColor, index % 2 == 0)
    addWoodJoint(facets, startX, startY, width * 0.29, tree.trunkColor)
  end

  addRoots(facets, tree, 1.18)
  addWoodSegment(facets, 0, 0, bendX, bendY,
    width * 0.78, width * 0.48, tree.trunkColor, false)
  addWoodSegment(facets, bendX, bendY, topX, topY,
    width * 0.50, width * 0.075, tree.trunkColor, true)
  addWoodJoint(facets, bendX, bendY, width * 0.51, tree.trunkColor)
  return facets
end

local function makeWood(rng, tree, options)
  if tree.trunkStyle == "forked" then
    return makeForkedWood(rng, tree, options)
  end
  return makeClassicWood(rng, tree, options)
end

-- Branched crowns: a branching structure grows from the trunk and a clump of leaves sits at the
-- end of every branch, so the crown's outline, the gaps in it and the wood showing through all
-- come from one structure. `height` sets how long the first branches are and `width` how big
-- the clumps are. Each fork gives two branches, sometimes three, spread either side of their
-- parent and each shorter by `branchRatio`, until `branchDepth` forks deep.
local function growBranches(rng, tree, options)
  local depth = options.branchDepth or 3
  local spread = math.rad(options.branchSpread or 38)
  local reach = math.rad(options.branchReach or 95)
  local ratio = options.branchRatio or 0.72
  local segments, forks, tips = {}, {}, {}
  local function grow(x, y, angle, length, width, level)
    local endX, endY = x + math.sin(angle) * length, y - math.cos(angle) * length
    -- How much a limb narrows along its length; `trunkTaper` sets it for the trunk alone.
    local taper = level == 0 and (options.trunkTaper or 0.66) or 0.66
    segments[#segments + 1] = {x, y, endX, endY, width, width * taper}
    if level == depth then
      tips[#tips + 1] = {x = endX, y = endY}
      return
    end
    if level == depth - 1 then forks[#forks + 1] = {x = endX, y = endY} end
    local count = rng:random() < (options.forkChance or 0.3) and 3 or 2
    local childLength = level == 0 and options.height * (options.branchLength or 0.42) or length * ratio
    for index = 1, count do
      local side = (index - 1) / (count - 1) * 2 - 1
      local childAngle = angle + side * spread * (0.75 + rng:random() * 0.5)
        + (rng:random() - 0.5) * spread * 0.4
      grow(endX, endY, clamp(childAngle, -reach, reach), childLength * (0.8 + rng:random() * 0.35),
        width * taper, level + 1)
    end
  end
  -- The trunk is the first segment, leaning with the tree.
  grow(0, 0, math.atan(tree.lean / tree.trunkHeight), tree.trunkHeight, tree.trunkWidth * 0.5, 0)
  return segments, forks, tips
end

local function makeBranched(rng, tree, options)
  local segments, forks, tips = growBranches(rng, tree, options)
  local palette = options.palette or {options.color}
  local size = options.width * (options.clumpSize or 0.5)
  local aspect = options.clumpAspect or 0.8
  local droop = options.clumpDroop or 0
  local canopies = {}
  local function clump(x, y, scale, color, salt)
    local width = size * scale
    local style = copyStyle(options, {
      shape = options.clumpShape or "wild", width = width, height = width * aspect,
      sectors = math.max(7, options.sectors - 2), rings = 2,
    })
    local triangles = makeCanopy(rng, style, color, options.seed + salt)
    local offsetY = width * aspect * droop
    if droop > 0 then
      -- A hanging clump must still hold its branch tip. With few outline points, at low detail,
      -- its top can fall short of the tip or sit to one side, leaving the leaves floating off the
      -- branch. When the tip is not safely inside, hang the clump from its highest point instead,
      -- just overlapping the tip.
      local topX, topY = 0, math.huge
      for _, triangle in ipairs(triangles) do
        local points = triangle.points
        for k = 2, 6, 2 do
          if points[k] < topY then topX, topY = points[k - 1], points[k] end
        end
      end
      local overlap = width * aspect * 0.08
      if offsetY + topY > -overlap then
        offsetY = -topY - overlap
        x = x - topX
      end
    end
    canopies[#canopies + 1] = {x = x - tree.lean, y = y + offsetY - tree.canopyY, triangles = triangles}
  end
  -- Behind: a larger, darker clump over each of the last forks fills the crown out.
  for index, fork in ipairs(forks) do
    clump(fork.x, fork.y, 1.1 + rng:random() * 0.25, shade(palette[rng:random(#palette)], -0.14), 211 + index * 17)
  end
  -- In front: a clump at every tip, highest first, so lower clumps overlap the ones above.
  table.sort(tips, function(a, b) return a.y < b.y end)
  for index, tip in ipairs(tips) do
    clump(tip.x, tip.y, 0.8 + rng:random() * 0.4, shade(palette[rng:random(#palette)], (rng:random() - 0.5) * 0.12),
      401 + index * 29)
  end

  local wood = {}
  addRoots(wood, tree, 1.3)
  for index, segment in ipairs(segments) do
    addWoodSegment(wood, segment[1], segment[2], segment[3], segment[4], segment[5], segment[6],
      tree.trunkColor, index % 2 == 0)
  end
  addWoodJoint(wood, tree.lean, -tree.trunkHeight, tree.trunkWidth * 0.36, tree.trunkColor)
  return canopies, wood
end

-- Top view. The tree is seen from straight above: crowns sit on the ground plane around the trunk,
-- and every point records its height above the ground, so wind sways the tops further and cast
-- shadows fall away from the light by height. A crown's `width` is its diameter from above and its
-- `height` how deep it is.
local function topStyle(options, overrides)
  local style = copyStyle(options, overrides)
  style.top = true
  style.height = style.width
  return style
end

-- A trunk's shadow: a spine from the ground to `top`, drawn edge-on so it covers nothing from above,
-- which a cast shadow stretches out along the ground. Two spines, across each other, so one always
-- shows whichever way the light falls.
local function trunkSpine(wood, tree, x, y, top)
  local w = tree.trunkWidth * 0.35
  for _, axis in ipairs({{1, 0}, {0, 1}}) do
    local ax, ay = axis[1] * w, axis[2] * w
    local spine = Lighting.newFacet({x - ax, y - ay, x + ax, y + ay, x + ax, y + ay, x - ax, y - ay},
      tree.trunkColor, 0, 0, 1)
    spine.heights = {0, 0, top, top}
    wood[#wood + 1] = spine
  end
end

local function makeTopTrunk(tree)
  local wood = {}
  trunkSpine(wood, tree, 0, 0, tree.trunkHeight)
  local points, heights = {}, {}
  for index = 1, 8 do
    local angle = (index - 1) / 8 * tau
    points[#points + 1] = math.cos(angle) * tree.trunkWidth * 0.5
    points[#points + 1] = math.sin(angle) * tree.trunkWidth * 0.5
    heights[index] = tree.trunkHeight * 0.6
  end
  local disc = Lighting.newFacet(points, shade(tree.trunkColor, 0.08), 0, 0, 1)
  disc.heights = heights
  wood[#wood + 1] = disc
  return wood
end

-- A tiered conifer from above: a stepped pyramid of three or four broad needle stars, each smaller,
-- higher and clearly lighter than the one below and turned half a point, so every layer shows as a
-- band of points around the next. A dark ring just outside each upper tier is the shade it casts on
-- the tier beneath, which marks the step between layers.
local function makeTopTiers(rng, tree, options)
  local facets = {}
  local tiers = clamp(math.floor(options.tiers or 4), 3, 4)
  local detail = options.detail or 1
  local points = math.max(5, math.floor(7 * math.sqrt(detail) + 0.5))
  local radius = options.width * 0.8
  local turn = rng:random() * tau
  local depth = options.height / tiers
  local function add(list, color, heights, nx, ny, nz)
    local item = Lighting.newFacet(list, color, nx, ny, nz)
    item.heights = heights
    facets[#facets + 1] = item
  end
  for tier = 1, tiers do
    local share = (tier - 1) / tiers
    local outer = radius * (1 - share * 0.8)
    local inner = outer * 0.74
    local base = tree.trunkHeight * 0.45 + options.height * share
    local peak = base + depth * 1.35
    local color = shade(options.color, 0.02 + share * 0.5)
    local angle0 = turn + (tier % 2) * tau / points * 0.5
    if tier > 1 then
      -- Round, so it fans into triangles cleanly.
      local ring, heights = {}, {}
      for index = 1, points * 2 do
        local angle = angle0 + (index - 1) / (points * 2) * tau
        ring[#ring + 1], ring[#ring + 2] = math.cos(angle) * outer * 1.08, math.sin(angle) * outer * 1.08
        heights[index] = base - depth * 0.2
      end
      add(ring, shade(options.color, -0.4), heights, 0, 0, 1)
    end
    for index = 1, points do
      local angle = angle0 + (index - 1) / points * tau + (rng:random() - 0.5) * 0.1
      local halfStep = tau / points * 0.5
      local reach = outer * (0.94 + rng:random() * 0.12)
      local c, s = math.cos(angle), math.sin(angle)
      local tipX, tipY = c * reach, s * reach
      local leftX, leftY = math.cos(angle - halfStep) * inner, math.sin(angle - halfStep) * inner
      local rightX, rightY = math.cos(angle + halfStep) * inner, math.sin(angle + halfStep) * inner
      local px, py = -s, c
      local tone = shade(color, (rng:random() - 0.5) * 0.04)
      local lowInner = base + depth * 0.4
      -- Gently tilted, so light models each point without drowning the step between tiers.
      add({0, 0, leftX, leftY, tipX, tipY}, tone, {peak, lowInner, base},
        Lighting.unit(c * 0.32 - px * 0.22, s * 0.32 - py * 0.22, 1))
      add({0, 0, tipX, tipY, rightX, rightY}, tone, {peak, base, lowInner},
        Lighting.unit(c * 0.32 + px * 0.22, s * 0.32 + py * 0.22, 1))
    end
  end
  -- The leader at the very top.
  local tuft, top = radius * 0.1, tree.trunkHeight * 0.45 + options.height + depth * 0.35
  for index = 1, 4 do
    local angle = turn + (index - 1) / 4 * tau
    local c, s = math.cos(angle), math.sin(angle)
    local c2, s2 = math.cos(angle + tau / 4), math.sin(angle + tau / 4)
    add({0, 0, c * tuft, s * tuft, c2 * tuft, s2 * tuft}, shade(options.color, 0.5),
      {top, top - depth * 0.4, top - depth * 0.4}, Lighting.unit((c + c2) * 0.3, (s + s2) * 0.3, 1))
  end
  return facets
end

local function makeTopCanopies(rng, tree, options)
  local canopies = {}
  local function add(style, color, seed, x, y)
    canopies[#canopies + 1] = {x = x, y = y, triangles = makeCanopy(rng, style, color, seed)}
  end
  if options.arrangement == "tiered" then
    canopies[1] = {x = 0, y = 0, triangles = makeTopTiers(rng, tree, options)}
  elseif options.arrangement == "clustered" then
    local turn = rng:random() * tau
    for index = 1, 3 do
      local angle = turn + (index - 1) / 3 * tau
      add(topStyle(options, {
        shape = options.lobeShape or "wild", width = options.width * 0.62,
        sectors = math.max(7, (options.sectors or 10) - 2), rings = options.rings or 2,
        topBase = tree.trunkHeight * 0.75 + index * options.height * 0.08, topThickness = options.height * 0.7,
      }), shade(options.color, (index - 2) * 0.06), options.seed + 31 * index,
        math.cos(angle) * options.width * 0.3, math.sin(angle) * options.width * 0.3)
    end
  else
    add(topStyle(options, {
      shape = options.shape == "conifer" and "spiky" or options.shape,
      topBase = tree.trunkHeight * 0.75, topThickness = options.height,
    }), options.color, options.seed, 0, 0)
  end
  return canopies
end

-- Branched crowns from above: the same kind of branching, grown in three dimensions. Each fork turns
-- its branches around the trunk as well as away from it, so they spread out in every direction,
-- and clumps are drawn lowest first.
local function makeTopBranched(rng, tree, options)
  local depth = options.branchDepth or 3
  local spread = math.rad(options.branchSpread or 38)
  local reach = math.rad(options.branchReach or 95)
  local ratio = options.branchRatio or 0.72
  local segments, forks, tips = {}, {}, {}
  local function grow(x, y, h, elevation, azimuth, length, width, level)
    local across = math.sin(elevation) * length
    local endX, endY = x + math.cos(azimuth) * across, y + math.sin(azimuth) * across
    local endH = h + math.cos(elevation) * length
    local taper = level == 0 and (options.trunkTaper or 0.66) or 0.66
    segments[#segments + 1] = {x, y, h, endX, endY, endH, width, width * taper}
    if level == depth then
      tips[#tips + 1] = {x = endX, y = endY, h = endH}
      return
    end
    if level == depth - 1 then forks[#forks + 1] = {x = endX, y = endY, h = endH} end
    local count = rng:random() < (options.forkChance or 0.3) and 3 or 2
    local childLength = level == 0 and options.height * (options.branchLength or 0.42) or length * ratio
    local turn = rng:random() * tau
    for index = 1, count do
      local childAzimuth
      if level == 0 then
        childAzimuth = turn + (index - 1) / count * tau
      else
        childAzimuth = azimuth + ((index - 1) / (count - 1) * 2 - 1) * 0.9 + (rng:random() - 0.5) * 0.5
      end
      local childElevation = clamp(elevation + spread * (0.75 + rng:random() * 0.5), 0, reach)
      grow(endX, endY, endH, childElevation, childAzimuth, childLength * (0.8 + rng:random() * 0.35),
        width * taper, level + 1)
    end
  end
  grow(0, 0, 0, 0, 0, tree.trunkHeight, tree.trunkWidth * 0.5, 0)

  local palette = options.palette or {options.color}
  local size = options.width * (options.clumpSize or 0.5)
  local aspect = options.clumpAspect or 0.8
  local droop = options.clumpDroop or 0
  -- Hanging foliage, a willow's curtains, spreads around its branch from above, so drooping clumps
  -- cover more ground than their width alone.
  local cover = 1 + droop * math.min(aspect, 4) * 0.5
  local clumps = {}
  local function clump(spot, scale, color, salt)
    local width = size * scale
    local style = topStyle(options, {
      shape = options.clumpShape or "wild", width = width * cover, sectors = math.max(7, options.sectors - 2),
      rings = 2, topBase = spot.h - width * aspect * (0.4 + droop), topThickness = width * aspect * 0.8,
    })
    clumps[#clumps + 1] = {x = spot.x, y = spot.y, base = style.topBase,
      triangles = makeCanopy(rng, style, color, options.seed + salt)}
  end
  for index, fork in ipairs(forks) do
    clump(fork, 1.1 + rng:random() * 0.25, shade(palette[rng:random(#palette)], -0.14), 211 + index * 17)
  end
  for index, tip in ipairs(tips) do
    clump(tip, 0.8 + rng:random() * 0.4, shade(palette[rng:random(#palette)], (rng:random() - 0.5) * 0.12),
      401 + index * 29)
  end
  table.sort(clumps, function(a, b) return a.base < b.base end)

  -- Branches from above: each split along its length, the halves tilted to their own sides, so a
  -- branch reads as round.
  local wood = {}
  trunkSpine(wood, tree, 0, 0, tree.trunkHeight)
  for _, s in ipairs(segments) do
    local dx, dy = s[4] - s[1], s[5] - s[2]
    local length = math.sqrt(dx * dx + dy * dy)
    if length > 0.5 then
      local px, py = -dy / length, dx / length
      local w1, w2 = s[7], s[8]
      local left = Lighting.newFacet({s[1], s[2], s[1] + px * w1, s[2] + py * w1, s[4] + px * w2, s[5] + py * w2,
        s[4], s[5]}, tree.trunkColor, Lighting.unit(px * 0.7, py * 0.7, 1))
      left.heights = {s[3], s[3], s[6], s[6]}
      local right = Lighting.newFacet({s[1], s[2], s[4], s[5], s[4] - px * w2, s[5] - py * w2,
        s[1] - px * w1, s[2] - py * w1}, tree.trunkColor, Lighting.unit(-px * 0.7, -py * 0.7, 1))
      right.heights = {s[3], s[6], s[6], s[3]}
      wood[#wood + 1] = left
      wood[#wood + 1] = right
    end
  end
  return clumps, wood, segments
end

function Tree.new(options)
  options = Options.normalize(options)
  options.detail = Detail.resolve(options.detail)
  local self = setmetatable({}, Tree)
  local rng = love.math.newRandomGenerator(options.seed)
  self.kind = "tree"
  self.seed = options.seed
  self.name = options.name
  self.trunkStyle = options.trunkStyle or "classic"
  self.scale = options.scale or 1
  self.shadow = options.shadow
  self.lean = rng:random(-5, 5)
  -- A windswept tree leans downwind, with its crown.
  if options.shape == "windswept" and options.arrangement == nil then self.lean = 10 + math.abs(self.lean) * 2 end
  self.trunkHeight = options.trunkHeight or rng:random(62, 78)
  self.trunkWidth = options.trunkWidth or rng:random(8, 12)
  self.trunkColor = options.trunkColor or {0.32, 0.18, 0.09, 1}
  -- Conifers keep their needles through winter unless told otherwise.
  self.evergreen = options.evergreen
  if self.evergreen == nil then self.evergreen = options.arrangement == "tiered" or options.shape == "conifer" end
  -- A young tree is shorter and thinner, with a smaller crown, fewer forks and fewer tiers.
  local growth = options.growth or 1
  if growth < 1 then
    self.trunkHeight = self.trunkHeight * (0.25 + 0.75 * growth)
    self.trunkWidth = self.trunkWidth * (0.35 + 0.65 * growth)
    options.width = options.width * (0.3 + 0.7 * growth)
    options.height = options.height * (0.3 + 0.7 * growth)
    if options.arrangement == "branched" then
      options.branchDepth = math.max(1, (options.branchDepth or 3) - math.floor((1 - growth) * 2.5))
    elseif options.arrangement == "tiered" then
      options.tiers = math.max(2, math.floor((options.tiers or 3) * (0.5 + 0.5 * growth) + 0.5))
    end
  end
  local branched = options.arrangement == "branched"
  self.view = options.view or "side"
  if self.view == "top" then
    -- Seen from above, crowns are placed on the ground plane around the trunk's base.
    self.lean, self.canopyY = 0, 0
    if branched then
      self.canopies, self.wood, self.segments = makeTopBranched(rng, self, options)
    else
      self.canopies = makeTopCanopies(rng, self, options)
      self.wood = makeTopTrunk(self)
    end
  elseif branched then
    -- Clumps sit where the branches end; the crown space starts at the top of the trunk.
    self.canopyY = -self.trunkHeight
    self.canopies, self.wood = makeBranched(rng, self, options)
  else
    self.canopies = makeCanopies(rng, options)
    -- Each shape seats its crown at its own height: an umbrella high on a long bare trunk, a column
    -- low over it. The crown's underside rests that share of the way up the trunk, and `canopyLift`
    -- (5 by default) raises or lowers it from there.
    local bottom = 0
    for _, canopy in ipairs(self.canopies) do
      for _, triangle in ipairs(canopy.triangles) do
        for k = 2, #triangle.points, 2 do bottom = math.max(bottom, canopy.y + triangle.points[k]) end
      end
    end
    local seat = options.arrangement == "tiered" and 0.25 or crownSeat[options.shape] or 0.45
    self.canopyY = -self.trunkHeight * seat - bottom - ((options.canopyLift or 5) - 5)
  end
  -- The crown's vertical extent, relative to the trunk top, so wind can bend the top the most.
  local crownTop, crownBottom = math.huge, -math.huge
  for _, canopy in ipairs(self.canopies) do
    for _, triangle in ipairs(canopy.triangles) do
      for k = 2, 6, 2 do
        local y = canopy.y + triangle.points[k]
        crownTop, crownBottom = math.min(crownTop, y), math.max(crownBottom, y)
      end
    end
  end
  self.crownTop, self.crownBottom = crownTop, crownBottom
  if not branched and self.view ~= "top" then self.wood = makeWood(rng, self, options) end
  Lighting.shape(self.wood)
  -- The tallest point, which wind in top view sways by its full lean.
  local maxHeight = 1
  for _, list in ipairs({self.wood}) do
    for _, facet in ipairs(list) do
      for _, h in ipairs(facet.heights or {}) do maxHeight = math.max(maxHeight, h) end
    end
  end
  for _, canopy in ipairs(self.canopies) do
    for _, facet in ipairs(canopy.triangles) do
      for _, h in ipairs(facet.heights or {}) do maxHeight = math.max(maxHeight, h) end
    end
  end
  self.maxHeight = maxHeight
  return self
end

-- A soft shadow on the ground: a flat ellipse from the side, a round pool under the crown from
-- above, `width` across.
local function drawSoftShadow(width, top)
  for layer = 5, 1, -1 do
    local amount = (6 - layer) / 5
    if top then
      love.graphics.setColor(0.13, 0.15, 0.16, 0.012 + amount * 0.02)
      love.graphics.ellipse("fill", 3, 4, width * 0.75 + layer * 3, width * 0.75 + layer * 3)
    else
      love.graphics.setColor(0.13, 0.15, 0.16, 0.018 + amount * 0.035)
      love.graphics.ellipse("fill", 0, 4, width + layer * 5, 5 + layer * 2)
    end
  end
end

-- The wood, then every crown in drawing order, placed in tree space.
local function treeParts(tree)
  -- Wood, then foliage that turns and falls with the seasons, or evergreen that stays.
  local foliage = tree.evergreen and 2 or 1
  local parts = {{tree.wood, 0, 0, 0}}
  local top, bottom = tree.crownTop or 0, tree.crownBottom or 0
  local span = math.max(1, bottom - top)
  for index, canopy in ipairs(tree.canopies) do
    -- Each clump sways on its own phase (see Tree:draw), those higher in the crown further.
    local weight = tree.view == "top" and 1 or 0.55 + 0.45 * clamp((bottom - canopy.y) / span, 0, 1)
    parts[#parts + 1] = {canopy.triangles, tree.lean + canopy.x, tree.canopyY + canopy.y, foliage,
      sway = {(tree.seed % 97) * 0.37 + index * 1.93, weight}}
  end
  return parts
end

-- Left, top, right and bottom around the base of the trunk, at the tree's own scale and before
-- any wind, for callers that skip drawing what is off screen.
function Tree:bounds()
  if not self.boundsCache then
    local left, top, right, bottom = Meshes.bounds(treeParts(self))
    self.boundsCache = {left * self.scale, top * self.scale, right * self.scale, bottom * self.scale}
  end
  local cache = self.boundsCache
  return cache[1], cache[2], cache[3], cache[4]
end

-- The parts a scene batch can merge (see batch.lua) and the tree's height: from above only, where the
-- whole tree sways by height; from the side the crown bends apart from the trunk, so the tree is
-- drawn on its own. `phase` is the entry's wind phase.
function Tree:batchParts(phase)
  if self.view ~= "top" then return nil end
  local parts = treeParts(self)
  -- The tree's own phases only: its lean, and each clump's. A copy's own phase is added per instance
  -- when the batch draws it, so one mesh serves every copy.
  local assetPhase = (self.seed % 997) / 71
  for _, part in ipairs(parts) do
    part.sway = {assetPhase, 1, part.sway and part.sway[1] or 0}
  end
  return parts, self.maxHeight
end

-- How many triangles the tree draws.
function Tree:triangleCount()
  return Meshes.triangles(treeParts(self))
end

-- The tree's soft ground shadow alone, for batches that draw the tree itself in a shared mesh.
function Tree:drawGroundShadow(x, groundY, fitScale)
  if not self.shadow then return end
  love.graphics.push()
  love.graphics.translate(x, groundY)
  love.graphics.scale(self.scale * (fitScale or 1))
  if self.view == "top" then
    local left, top, right, bottom = self:bounds()
    drawSoftShadow(math.min(right - left, bottom - top) * 0.5 / self.scale, true)
  else
    drawSoftShadow(31)
  end
  love.graphics.pop()
end

function Tree:draw(x, groundY, fitScale, rendering)
  -- One mesh for the whole tree, built on first draw; the material lights it on the GPU.
  -- Built with the sway attribute, which carries each clump's own phase.
  if not self.mesh then self.mesh = Meshes.build(treeParts(self), true) end
  local material = rendering and rendering.material or Materials.default()
  love.graphics.push()
  love.graphics.translate(x, groundY)
  love.graphics.scale(self.scale * (fitScale or 1))

  if self.shadow and not (rendering and (rendering.shadowPass or rendering.softShadow == false)) then
    if self.view == "top" then
      local left, top, right, bottom = self:bounds()
      drawSoftShadow(math.min(right - left, bottom - top) * 0.5 / self.scale, true)
    else
      drawSoftShadow(31)
    end
  end

  if material then
    -- Wind bends the mesh the same way in both render modes; pixel mode only snaps the movement
    -- to its grid. The crown shears like a sheet of leaves: the bottom of the crown stays put
    -- and everything above leans in proportion to its height, so the branches inside bend with
    -- their clumps and the trunk below stands still.
    local lean = 0
    if rendering and rendering.wind then
      local time, strength = rendering.elapsed or 0, rendering.windStrength or 0
      local phase = ((self.seed + (rendering.phase or 0)) % 997) / 71
      local breeze = math.sin(time * 1.65 + phase) + math.sin(time * 0.47 + phase * 1.73) * 0.38
      -- Still air sways evenly both ways; a wind direction leans the crown downwind, and gusts
      -- push it further rather than back.
      local direction = rendering.windDirection or 0
      lean = (breeze * (1 - math.abs(direction)) + direction * (1 + 0.45 * breeze)) * strength * 1.6
    end
    -- Pushed aside by a passer-by or a burst; a crown gives less than a stem.
    if rendering and rendering.pushX then lean = lean + rendering.pushX * 0.35 end
    local send = Materials.send
    if self.view == "top" then
      local leanX, leanY = Materials.topLean(rendering,
        (self.seed % 997) / 71 + (rendering and rendering.phase or 0))
      if rendering and rendering.pushX then
        leanX, leanY = leanX + rendering.pushX * 0.35, leanY + rendering.pushY * 0.35
      end
      send(material, "windMode", 3)
      send(material, "topLean", {leanX, leanY})
      send(material, "heightSpan", self.maxHeight)
      send(material, "topView", 1)
    else
      send(material, "windMode", 1)
      send(material, "lean", lean)
      send(material, "lift", 0)
      send(material, "bendBase", self.canopyY + self.crownBottom)
      send(material, "bendSpan", math.max(1, self.crownBottom - self.crownTop))
      send(material, "ease", 0)
      send(material, "topView", 0)
      -- The tree's height, for occlusion.
      if not self.sideHeight then
        local _, top = Meshes.bounds(treeParts(self))
        self.sideHeight = math.max(1, -top)
      end
      send(material, "heightSpan", self.sideHeight)
    end
    send(material, "grid", rendering and rendering.pixelWind and (rendering.pixelGrid or 3) or 0)
    send(material, "groundOffset", 0)
    -- Every clump also sways a little on its own, like a bush's lobes.
    local wind = rendering and rendering.wind
    send(material, "clumpSway", wind and 0.45 or 0)
    if wind then
      send(material, "strength", rendering.windStrength or 0)
      send(material, "elapsed", rendering.elapsed or 0)
      send(material, "phase", rendering.phase or 0)
      send(material, "direction", rendering.windDirection or 0)
    end
    love.graphics.setShader(material)
  end
  love.graphics.setColor(1, 1, 1, 1)
  if self.mesh then love.graphics.draw(self.mesh.mesh) end
  love.graphics.setShader()

  love.graphics.pop()
end

return Tree
