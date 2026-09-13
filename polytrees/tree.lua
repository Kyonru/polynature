local Options = require("polytrees.options")

local Tree = {}
Tree.__index = Tree

local tau = math.pi * 2

local function clamp(value, low, high)
  return math.max(low, math.min(high, value))
end

local function mix(a, b, amount)
  return a + (b - a) * amount
end

local function shade(color, amount)
  if amount >= 0 then
    return {
      mix(color[1], 1, amount),
      mix(color[2], 1, amount),
      mix(color[3], 1, amount),
      color[4] or 1,
    }
  end
  return {
    color[1] * (1 + amount),
    color[2] * (1 + amount),
    color[3] * (1 + amount),
    color[4] or 1,
  }
end

local function point(x, y)
  return {x = x, y = y}
end

local function colorDistance(seed, x, y)
  return math.sin(seed * 1.731 + x * 0.047 + y * 0.031) * 0.5 + 0.5
end

local function addTriangle(triangles, a, b, c, base, seed)
  local centerX = (a.x + b.x + c.x) / 3
  local centerY = (a.y + b.y + c.y) / 3
  -- The imagined light lives above-left. Spatial light plus deterministic noise
  -- makes adjacent facets read as planes instead of a flat mosaic.
  local directional = clamp((-centerX * 0.004 - centerY * 0.005), -0.22, 0.22)
  local noise = colorDistance(seed, centerX, centerY) * 0.34 - 0.18
  triangles[#triangles + 1] = {
    points = {a.x, a.y, b.x, b.y, c.x, c.y},
    color = shade(base, clamp(directional + noise, -0.38, 0.32)),
  }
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

local function makeCanopy(rng, style, baseColor, seed)
  local sectors = style.sectors or 13
  local rings = style.rings or 3
  local vertices = {}
  local profile = {}
  local rawProfile = {}
  local angleJitter = {}
  local crownSkew = rng:random(-11, 11)
  local crownLift = rng:random(-6, 4)
  local lobePhase = rng:random() * tau
  local lobeCount = rng:random(2, 5)
  local dent = rng:random(1, sectors)

  for index = 1, sectors do
    rawProfile[index] = rng:random(73, 119) / 100
    angleJitter[index] = rng:random(-12, 12) / 100
  end
  -- Smooth neighboring radii just enough to make broad lobes, while preserving
  -- a deliberate bite and a few sharp polygonal corners in the silhouette.
  for index = 1, sectors do
    local previous = rawProfile[(index - 2) % sectors + 1]
    local current = rawProfile[index]
    local following = rawProfile[index % sectors + 1]
    profile[index] = (previous + current * 2 + following) / 4
    profile[index] = profile[index]
      * (0.94 + 0.09 * math.sin((index - 1) / sectors * tau * lobeCount + lobePhase))
  end
  profile[dent] = profile[dent] * rng:random(68, 80) / 100
  profile[dent % sectors + 1] = profile[dent % sectors + 1] * rng:random(82, 92) / 100

  vertices[1] = {point(crownSkew * 0.28 + rng:random(-4, 4), crownLift + rng:random(-3, 3))}

  for ring = 1, rings do
    vertices[ring + 1] = {}
    local fraction = ring / rings
    -- The inner rings are deliberately uneven so triangles do not converge
    -- into a conspicuous regular star.
    for index = 1, sectors do
      local angle = (index - 1) / sectors * tau
        + (ring % 2 == 0 and 0.11 or -0.04)
        + angleJitter[index] * fraction
        + rng:random(-5, 5) / 100
      local edge = canopyRadius(style, angle)
      local radialJitter = ring == rings and profile[index]
        or rng:random(69, 116) / 100
      local radius = edge * fraction * radialJitter
      local x = math.cos(angle) * radius + crownSkew * fraction ^ 1.7
      local y = math.sin(angle) * radius + crownLift * fraction
      if style.shape == "conifer" then
        local vertical = clamp((y / style.height + 1) * 0.5, 0, 1)
        x = x * (0.25 + vertical * 0.88)
        y = y - style.height * 0.04
      elseif style.shape == "windswept" then
        x = x + (-y / style.height) * style.width * 0.27
        y = y + math.max(0, math.abs(x) / style.width - 0.30) * style.height * 0.12
      elseif style.shape == "droop" then
        y = y + math.abs(x / style.width) ^ 1.7 * style.height * 0.24
      end
      -- Pull inner vertices away from a single hub to break the starburst.
      if ring < rings then
        x = x + math.sin(index * 2.17 + seed) * style.width * 0.045
        y = y + math.cos(index * 1.63 + seed) * style.height * 0.045
      end
      vertices[ring + 1][index] = point(x, y)
    end
  end

  local triangles = {}
  local center = vertices[1][1]
  for index = 1, sectors do
    local nextIndex = index % sectors + 1
    addTriangle(triangles, center, vertices[2][index], vertices[2][nextIndex], baseColor, seed + index)
  end
  for ring = 2, rings do
    local inner, outer = vertices[ring], vertices[ring + 1]
    for index = 1, sectors do
      local nextIndex = index % sectors + 1
      if (index + ring) % 2 == 0 then
        addTriangle(triangles, inner[index], outer[index], outer[nextIndex], baseColor, seed + index * 3 + ring)
        addTriangle(triangles, inner[index], outer[nextIndex], inner[nextIndex], baseColor, seed + index * 7 + ring)
      else
        addTriangle(triangles, inner[index], outer[index], inner[nextIndex], baseColor, seed + index * 5 + ring)
        addTriangle(triangles, inner[nextIndex], outer[index], outer[nextIndex], baseColor, seed + index * 11 + ring)
      end
    end
  end
  return triangles
end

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
    for tier = 1, 3 do
      local tierStyle = copyStyle(options, {
        shape = "conifer",
        width = options.width * (1 - (tier - 1) * 0.18),
        height = options.height * 0.52,
        sectors = math.max(7, (options.sectors or 9) - 1),
        rings = 2,
      })
      addCanopy(canopies, rng, tierStyle, shade(options.color, (tier - 2) * 0.06),
        options.seed + tier * 43, 0, options.height * 0.30 - tier * options.height * 0.28)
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
  facets[#facets + 1] = {
    points = {a.x, a.y, b.x, b.y, c.x, c.y},
    color = color,
  }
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
    local endY = tree.canopyY + options.height * rng:random(10, 36) / 100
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
  local topY = tree.canopyY + options.height * 0.17

  -- A quieter trunk type: one readable taper with only a couple of forks.
  -- Branches are laid down first and then covered by the trunk and joint cap.
  local branchCount = math.min(options.branches or 2, 2)
  for index = 1, branchCount do
    local side = index % 2 == 0 and 1 or -1
    local amount = 0.63 + index * 0.09
    local startX = mix(bendX, topX, amount)
    local startY = mix(bendY, topY, amount)
    local endX = topX + side * options.width * rng:random(30, 43) / 100
    local endY = tree.canopyY + options.height * rng:random(18, 38) / 100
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

function Tree.new(options)
  options = Options.normalize(options)
  local self = setmetatable({}, Tree)
  local rng = love.math.newRandomGenerator(options.seed)
  self.kind = "tree"
  self.seed = options.seed
  self.name = options.name
  self.trunkStyle = options.trunkStyle or "classic"
  self.scale = options.scale or 1
  self.shadow = options.shadow
  self.lean = rng:random(-5, 5)
  self.trunkHeight = options.trunkHeight or rng:random(62, 78)
  self.trunkWidth = options.trunkWidth or rng:random(8, 12)
  self.trunkColor = options.trunkColor or {0.32, 0.18, 0.09, 1}
  self.canopyY = -self.trunkHeight - (options.canopyLift or 5)
  self.canopies = makeCanopies(rng, options)
  self.wood = makeWood(rng, self, options)
  return self
end

local function drawSoftShadow(width)
  for layer = 5, 1, -1 do
    local amount = (6 - layer) / 5
    love.graphics.setColor(0.13, 0.15, 0.16, 0.018 + amount * 0.035)
    love.graphics.ellipse("fill", 0, 4, width + layer * 5, 5 + layer * 2)
  end
end

function Tree:draw(x, groundY, selected, fitScale, rendering)
  love.graphics.push()
  love.graphics.translate(x, groundY)
  love.graphics.scale(self.scale * (fitScale or 1))

  if self.shadow then drawSoftShadow(31) end

  local trunkTopX = self.lean
  for _, facet in ipairs(self.wood) do
    love.graphics.setColor(facet.color)
    love.graphics.polygon("fill", facet.points)
  end

  love.graphics.push()
  love.graphics.translate(trunkTopX, self.canopyY)
  if rendering and rendering.pixelWind then
    local phase = (self.seed % 997) / 71
    local breeze = math.sin((rendering.elapsed or 0) * 1.65 + phase)
    local gust = math.sin((rendering.elapsed or 0) * 0.47 + phase * 1.73) * 0.38
    local grid = rendering.pixelGrid or 3
    local offset = (breeze + gust) * (rendering.windStrength or 0) * 0.72
    love.graphics.translate(math.floor(offset / grid + 0.5) * grid, 0)
  end
  if rendering and rendering.windShader then
    rendering.windShader:send("elapsed", rendering.elapsed or 0)
    rendering.windShader:send("strength", rendering.windStrength or 0)
    rendering.windShader:send("phase", (self.seed % 997) / 71)
    love.graphics.setShader(rendering.windShader)
  end
  for _, canopy in ipairs(self.canopies) do
    love.graphics.push()
    love.graphics.translate(canopy.x, canopy.y)
    for _, triangle in ipairs(canopy.triangles) do
      love.graphics.setColor(triangle.color)
      love.graphics.polygon("fill", triangle.points)
    end
    love.graphics.pop()
  end
  love.graphics.setShader()
  love.graphics.pop()

  if selected then
    love.graphics.setColor(0.12, 0.44, 0.37, 0.9)
    love.graphics.setLineWidth(1.5 / (self.scale * (fitScale or 1)))
    love.graphics.circle("line", 0, -self.trunkHeight * 0.62, 67)
  end
  love.graphics.pop()
end

return Tree
