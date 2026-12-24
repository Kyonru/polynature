-- Local coordinates are X, Y up, Z. Solids share vertices while being shaped.
-- The builder duplicates corners on upload for crisp, flat lighting.
local triangle = require("polytrees3d.builder").triangle
local Shapes = {}
local tau = 2 * math.pi
local sin, cos, sqrt = math.sin, math.cos, math.sqrt

-- A tapered stem, a cone or a faceted prism along an arbitrary axis.
function Shapes.stem(out, a, b, radius, tip, sides, color, turn)
  local x, y, z = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local length = sqrt(x*x + y*y + z*z)
  local flat = sqrt(x*x + z*z)
  local ux, uz = 1, 0
  if flat > 0 then ux, uz = z / flat, -x / flat end
  local vx, vy, vz = -y * uz / length, -flat / length, y * ux / length
  local inside = {(a[1]+b[1])/2, (a[2]+b[2])/2, (a[3]+b[3])/2}
  local first, firstTop, last, lastTop
  for i = 0, sides do
    local p, q = first, firstTop
    if i < sides then
      local angle = (turn or 0) + tau * i / sides
      local c, s = cos(angle), sin(angle)
      local dx, dy, dz = c*ux + s*vx, s*vy, c*uz + s*vz
      p = {a[1] + dx*radius, a[2] + dy*radius, a[3] + dz*radius}
      q = tip == 0 and b or {b[1] + dx*tip, b[2] + dy*tip, b[3] + dz*tip}
    end
    if last then
      triangle(out, last, p, q, color, inside)
      triangle(out, last, p, a, color, inside)
      if tip > 0 then
        triangle(out, last, q, lastTop, color, inside)
        triangle(out, lastTop, q, b, color, inside)
      end
    else
      first, firstTop = p, q
    end
    last, lastTop = p, q
  end
end

-- Staggered rings around a vertical axis. The poles fix the exact height.
-- At normal detail two pentagons and two poles form a lumpy icosahedron.
function Shapes.blob(out, center, rx, ry, rz, color, noise)
  local rings, sides = out.level, out.level == 3 and 8 or 3 + out.level
  local turn = out.rng:random() * tau
  local low = {center[1], center[2]-ry, center[3]}
  local high = {center[1], center[2]+ry, center[3]}
  local previous
  for band = 1, rings do
    local ring = {}
    local y = 2 * band / (rings + 1) - 1
    if rings == 2 then y = y * 3 / sqrt(5) end
    local radial = sqrt(1-y*y)
    for i = 1, sides do
      local angle = turn + tau * (i + band * 0.5) / sides
      local radius = radial * (1 + (out.rng:random()*2 - 1) * noise)
      ring[i] = {
        center[1] + cos(angle)*radius*rx,
        center[2] + (y + (out.rng:random()-0.5)*noise)*ry,
        center[3] + sin(angle)*radius*rz,
      }
    end
    for i = 1, sides do
      local j = i % sides + 1
      if previous then
        triangle(out, previous[i], previous[j], ring[i], color, center)
        triangle(out, ring[i], ring[j], previous[j], color, center)
      else
        triangle(out, low, ring[i], ring[j], color, center)
      end
      if band == rings then triangle(out, high, ring[i], ring[j], color, center) end
    end
    previous = ring
  end
end

return Shapes
