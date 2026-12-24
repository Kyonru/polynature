-- Native, unit-height forms. The builder applies the world height and origin.
local Shapes = require("polytrees3d.shapes")
local triangle = require("polytrees3d.builder").triangle
local stem, blob = Shapes.stem, Shapes.blob
local cos, sin, tau = math.cos, math.sin, math.pi * 2
local origin = {0, 0, 0}
local unpack = table.unpack or unpack
local Forms = {}

local function radial(angle, distance, y)
  return {cos(angle) * distance, y, sin(angle) * distance}
end

-- Tua Island proportions at detail 1. Each tier overlaps the one below
-- and turns by one radian. The top of the last tier is exactly one unit.
local function pine(out, needles, wood, tiers)
  local unit = 1 / (1.5 + (tiers - 1) * 0.55)
  local sides = out.level * 2 + 2
  stem(out, origin, {0, 0.6*unit, 0}, 0.16*unit, 0.1*unit, sides-1, wood, out.turn)
  for tier = 0, tiers - 1 do
    local y = (0.45 + tier*0.55) * unit
    local radius = (0.95 - tier*0.48/(tiers-1)) * unit
    stem(out, {0, y, 0}, {0, y + 1.05*unit, 0}, radius, 0, sides, needles, out.turn+tier)
  end
end

-- Trunk radius, fork height, crown radius, crown depth, branch reach.
local crowns = {
  oak =     {0.065, 0.38, 0.32, 0.30, 0.27},
  birch =   {0.029, 0.49, 0.15, 0.28, 0.13},
  maple =   {0.052, 0.40, 0.27, 0.31, 0.24},
  willow =  {0.060, 0.43, 0.22, 0.43, 0.33},
  acacia =  {0.055, 0.47, 0.37, 0.14, 0.46},
  baobab =  {0.150, 0.56, 0.19, 0.15, 0.32},
  cypress = {0.037, 0.22, 0.13, 0.40, 0.05},
}

function Forms.tree(out, leaves, o, style)
  local species = o.species or "oak"
  local wood = o.trunkColor or style.trunkColor or {0.52, 0.35, 0.26}
  if species == "pine" then
    local tiers = o.tiers or 3
    assert(tiers >= 2 and tiers <= 8 and tiers % 1 == 0, "polytrees3d: expected 2 to 8 pine tiers")
    return pine(out, leaves, wood, tiers)
  end
  local profile = assert(crowns[species], "polytrees3d: unknown tree species " .. tostring(species))
  local radius, fork, width, depth, reach = unpack(profile)
  local sides = out.level + 3
  local hub = {0, fork, 0}
  stem(out, origin, hub, radius, radius*0.68, sides, wood, out.turn)
  local center = {0, 1-depth, 0}
  stem(out, hub, center, radius*0.68, radius*0.24, sides, wood)
  blob(out, center, width, depth, width, leaves, 0.15)
  local count = out.level + 2
  for i = 1, count do
    local angle = out.turn + tau * (i + out.rng:random()*0.33) / count
    local y = math.max(depth*0.88, 1 - depth - (0.03 + out.rng:random()*0.13))
    local tip = radial(angle, reach * (0.8 + out.rng:random()*0.35), y)
    local elbow = radial(angle, reach*0.55, fork + (y-fork)*0.36)
    stem(out, hub, elbow, radius*0.46, radius*0.3, sides-1, wood)
    stem(out, elbow, tip, radius*0.3, radius*0.14, sides-1, wood)
    local r = width * (0.72 + out.rng:random()*0.27)
    local color = leaves
    if not o.color and style.palette then color = style.palette[i % #style.palette + 1] end
    blob(out, tip, r, depth*0.88, r, color, 0.14)
  end
end

function Forms.bush(out, color)
  blob(out, {0, 0.5, 0}, 0.76, 0.5, 0.7, color, 0.17)
  for i = 1, out.level + 1 do
    local center = radial(out.turn + i*2.4, 0.54, 0.34)
    blob(out, center, 0.47, 0.34, 0.43, color, 0.17)
  end
end

function Forms.rock(out, color)
  blob(out, {0, 0.5, 0}, 0.94, 0.5, 0.78, color, 0.25)
end

function Forms.mineral(out, color, o, style)
  blob(out, {0, 0.095, 0}, 0.48, 0.095, 0.42, style.baseColor or {0.34, 0.3, 0.45}, 0.21)
  local sides = out.level + 3
  for i = 0, out.level + 1 do
    local angle = out.turn + i*2.4
    local height = i == 0 and 1 or 0.38 + out.rng:random()*0.38
    local width = i == 0 and 0.16 or 0.1
    local reach = i == 0 and 0 or 0.36
    local base = radial(angle, reach*0.55, 0.08)
    local shoulder = radial(angle, reach, height*0.8)
    local tip = radial(angle, reach*1.14, height)
    stem(out, base, shoulder, width, width, sides, color, angle)
    stem(out, shoulder, tip, width, 0, sides, color, angle)
  end
end

-- A strip narrows toward the tip. Extra segments follow the curve at higher detail.
local function blade(out, angle, height, reach, width, color, fern)
  local dx, dz = cos(angle), sin(angle)
  local steps = out.level + 1
  local peak = math.floor(steps*0.8 + 0.5) / steps
  local bend = 2.6*peak - 1.65*peak*peak
  local left, right
  for i = 0, steps do
    local t = i / steps
    local r = reach * t * t
    local y = height * (fern and (2.6*t - 1.65*t*t)/bend or t)
    local w = width * (1 - t)
    local l = {dx*r - dz*w, y, dz*r + dx*w}
    local h = {dx*r + dz*w, y, dz*r - dx*w}
    if left then
      triangle(out, left, right, l, color, "top")
      if i < steps then triangle(out, l, right, h, color, "top") end
      if fern and i < steps then
        for _, side in ipairs({-1, 1}) do
          local tip = {dx*(r+0.12) + dz*side*0.26, y*0.94, dz*(r+0.12) - dx*side*0.26}
          if side < 0 then
            triangle(out, left, l, tip, color, "top")
          else
            triangle(out, right, h, tip, color, "top")
          end
        end
      end
    end
    left, right = l, h
  end
end

local function tuft(out, color, fern)
  for i = 1, 3 + 2*out.level do
    local angle = out.turn + i*2.4
    local h = i == 1 and 1 or 0.55 + 0.4*out.rng:random()
    local reach = (fern and 1.05 or 0.33) * (0.7 + out.rng:random())
    blade(out, angle, h, reach, fern and 0.04 or 0.062, color, fern)
  end
end

function Forms.grass(out, color)
  tuft(out, color, false)
end

function Forms.fern(out, color)
  tuft(out, color, true)
end

function Forms.flower(out, color, o, style)
  local green = style.stemColor or {0.3, 0.56, 0.18}
  stem(out, origin, {0, 0.94, 0}, 0.027, 0.018, 3, green)
  blade(out, out.turn, 0.53, 0.31, 0.12, green)
  blade(out, out.turn + 3, 0.4, 0.22, 0.1, green)
  local count = out.level + 4
  for i = 1, count do
    local a = out.turn + tau*i/count
    local root, tip = {0, 0.93, 0}, radial(a, 0.32, 0.99)
    for _, side in ipairs({-1, 1}) do
      triangle(out, root, tip, radial(a+side*0.46, 0.21, 0.94), color, "top")
    end
  end
  stem(out, {0, 0.9, 0}, {0, 1, 0}, 0.11, 0.08, count, style.centerColor or {1, 0.72, 0.14})
end

function Forms.mushroom(out, color)
  stem(out, origin, {0, 0.69, 0}, 0.135, 0.085, out.level+3, {0.97, 0.86, 0.68})
  blob(out, {0, 0.78, 0}, 0.51, 0.22, 0.51, color, 0.08)
end

function Forms.log(out, color)
  local a, b = radial(out.turn, -1.55, 0.5), radial(out.turn, 1.55, 0.5)
  local sides = 4 * out.level
  stem(out, a, b, 0.5, 0.46, sides, color)
  for _, side in ipairs({-1, 1}) do
    local cut = radial(out.turn, side*1.56, 0.5)
    stem(out, radial(out.turn, side*1.54, 0.5), cut, 0.35, 0.35, sides, {0.89, 0.68, 0.45})
  end
end

function Forms.cactus(out, color)
  local sides = out.level+4
  stem(out, origin, {0, 0.93, 0}, 0.108, 0.106, sides, color)
  blob(out, {0, 0.92, 0}, 0.11, 0.08, 0.11, color, 0.02)
  for _, side in ipairs({-1, 1}) do
    local y = 0.39 + side*0.07
    local elbow = radial(out.turn, side*0.25, y)
    local tip = radial(out.turn, side*0.25, y+0.28)
    stem(out, {0, y, 0}, elbow, 0.066, 0.065, sides, color)
    stem(out, radial(out.turn, side*0.25, y-0.05), tip, 0.065, 0.064, sides, color)
    blob(out, tip, 0.066, 0.06, 0.066, color, 0.03)
  end
end

function Forms.groundcover(out, color)
  for i = 1, out.level + 3 do
    local h = i == 1 and 0.5 or 0.2 + out.rng:random()*0.24
    blob(out, radial(out.turn + i*2.4, (i-1)*0.76, h), h*2.3, h, h*1.7, color, 0.18)
  end
end

return Forms
