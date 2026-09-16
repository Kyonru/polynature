-- Facet lighting shared by every asset. A facet keeps a base colour and a unit normal, and its
-- colour follows how squarely that normal faces the light. Screen space throughout: x right,
-- y down, z towards the viewer, so the default light is up and to the left, in front.
--
-- Tree crowns have real normals from their geometry. Everything else was shaded by hand, with
-- a lighter or darker tone per facet chosen for that default light. Those facets are given a
-- shape (see Lighting.shape): each leans outwards from the middle of the part it belongs to, like
-- a dome, and then tilts towards the default light or away from it by as much as its tone needs.
-- They look exactly as authored under the default light, and turn with any other.
local Lighting = {}

local function unit(x, y, z)
  local length = math.sqrt(x * x + y * y + z * z)
  assert(length > 1e-9, "polytrees: a light direction needs a nonzero length")
  return x / length, y / length, z / length
end
Lighting.unit = unit

Lighting.defaultX, Lighting.defaultY, Lighting.defaultZ = unit(-0.55, -0.62, 0.56)
-- How strongly facing the light brightens a facet. A facet facing the viewer head-on is
-- unshaded under the default light.
Lighting.gain = 1.35
-- How far a hand-shaded facet at the edge of its part leans outwards.
Lighting.dome = 0.9

-- Colour style: how light and shade change a colour.
--   "rich"     lit faces lean towards a warm light, shaded faces darken towards a cool shadow
--              rather than grey, and mid-tones keep their saturation, as painted low-poly art does.
--   "classic"  blends towards white and black, which washes lit faces out and greys the shade.
-- The style is shared by every asset; changing it bumps `version`, which renderers check, so
-- everything drawn afterwards is recoloured.
Lighting.style = "rich"
Lighting.styles = {rich = true, classic = true}
Lighting.version = 0
Lighting.warm = {1.0, 0.9, 0.62}    -- the colour lit faces lean towards
Lighting.cool = {0.26, 0.34, 0.66}  -- the colour shaded faces lean towards
Lighting.warmth = 0.95              -- how far a fully lit face goes towards `warm`
Lighting.shadowDepth = 0.85         -- how dark a fully shaded face gets
Lighting.coolness = 0.6             -- how far shade shifts towards `cool`
Lighting.saturation = 0.28          -- extra saturation for faces between light and shade

function Lighting.setStyle(style)
  -- Any registered style is valid; PolyTrees.setColorStyle checks the name. The CPU blend
  -- below knows classic and rich, and treats any other style as rich.
  assert(type(style) == "string", "polytrees: a color style is a name")
  if style ~= Lighting.style then
    Lighting.style = style
    Lighting.version = Lighting.version + 1
  end
end

local function clamp01(value)
  return value < 0 and 0 or (value > 1 and 1 or value)
end

-- A base colour lit by a shade amount (-1 to 1). Writes into `out`.
local function blend(out, base, amount)
  local r, g, b = base[1], base[2], base[3]
  if Lighting.style == "classic" then
    if amount >= 0 then
      r, g, b = r + (1 - r) * amount, g + (1 - g) * amount, b + (1 - b) * amount
    else
      r, g, b = r * (1 + amount), g * (1 + amount), b * (1 + amount)
    end
  else
    if amount >= 0 then
      local warm, t = Lighting.warm, amount * Lighting.warmth
      r, g, b = r + (warm[1] - r) * t, g + (warm[2] - g) * t, b + (warm[3] - b) * t
    else
      local t = -amount
      local dark = 1 - t * Lighting.shadowDepth
      -- The cool colour as a tint that keeps brightness, applied in proportion to the shade.
      local cool = Lighting.cool
      local coolLuma = 0.299 * cool[1] + 0.587 * cool[2] + 0.114 * cool[3]
      local shift = t * Lighting.coolness
      r = r * dark * (1 + (cool[1] / coolLuma - 1) * shift)
      g = g * dark * (1 + (cool[2] / coolLuma - 1) * shift)
      b = b * dark * (1 + (cool[3] / coolLuma - 1) * shift)
    end
    -- Keep colour in the mid-tones, where blending towards light or shade dulls it most.
    local luma = 0.299 * r + 0.587 * g + 0.114 * b
    local boost = 1 + Lighting.saturation * (1 - math.min(1, math.abs(amount) * 2))
    r, g, b = luma + (r - luma) * boost, luma + (g - luma) * boost, luma + (b - luma) * boost
  end
  out[1], out[2], out[3] = clamp01(r), clamp01(g), clamp01(b)
  out[4] = base[4] or 1
  return out
end
Lighting.blend = blend

-- The shade amount for a facet under a unit light.
function Lighting.amount(facet, lx, ly, lz)
  local facing = facet.nx * lx + facet.ny * ly + facet.nz * lz
  local amount = (facing - Lighting.defaultZ) * Lighting.gain
  local limit = facet.limit
  if limit then amount = math.max(limit[1], math.min(limit[2], amount)) end
  return math.max(-1, math.min(1, amount + (facet.bias or 0)))
end

local toneNormals = {}
-- A unit normal the default light shades by `tone`, for a facet already leaning by (dx, dy). The
-- lean is tilted along the light's screen direction by s: facing rises to a single peak and falls
-- again along that line, so the peak is found first and the tilt for the tone by bisection below
-- it. Unleaned results are kept, since tones repeat a lot.
function Lighting.normalForTone(tone, dx, dy)
  dx, dy = dx or 0, dy or 0
  local key = dx == 0 and dy == 0 and math.floor(tone * 10000 + 0.5)
  local cached = key and toneNormals[key]
  if cached then return cached[1], cached[2], cached[3] end
  local px, py, z = Lighting.defaultX, Lighting.defaultY, Lighting.defaultZ
  local p = math.sqrt(px * px + py * py)
  local ux, uy = px / p, py / p
  local function facing(s)
    local x, y = dx + s * ux, dy + s * uy
    return (x * px + y * py + z) / math.sqrt(1 + x * x + y * y)
  end
  local low, high = -50, 50
  for _ = 1, 64 do
    local a, b = low + (high - low) * 0.382, low + (high - low) * 0.618
    if facing(a) < facing(b) then low = a else high = b end
  end
  local peak = (low + high) * 0.5
  local target = tone / Lighting.gain + z
  local s = peak
  if target < facing(peak) then
    low, high = -50, peak
    if target <= facing(low) then
      s = low
    else
      for _ = 1, 48 do
        s = (low + high) * 0.5
        if facing(s) < target then low = s else high = s end
      end
    end
  end
  local nx, ny, nz = unit(dx + s * ux, dy + s * uy, 1)
  if key then toneNormals[key] = {nx, ny, nz} end
  return nx, ny, nz
end

-- A facet with its own normal. `bias` is added after the light (colour noise, a shaded
-- underside), and `limit` clamps the light's part before it.
--
-- A hand-shaded colour is taken apart rather than used as it arrives: the colour it was shaded
-- from becomes the facet's, and its tone joins the bias, so the colour style shades it the way it
-- shades everything else. Used as it arrives, the tone would already have been mixed towards white
-- or black before any light reached it, which is the one thing a warm light and a cool shade are
-- there to avoid.
function Lighting.newFacet(points, base, nx, ny, nz, bias, limit)
  local tone = base.tone
  if tone then base = base.base end
  local facet = {points = points, base = {base[1], base[2], base[3], base[4] or 1},
    nx = nx, ny = ny, nz = nz, bias = (bias or 0) + (tone or 0), limit = limit, color = {}}
  blend(facet.color, facet.base, Lighting.amount(facet, Lighting.defaultX, Lighting.defaultY, Lighting.defaultZ))
  return facet
end

-- A facet from a hand-shaded colour. Colours from the assets' shade carry the colour they were
-- shaded from and their tone; any other colour faces the viewer. The colour is copied, since
-- relighting writes into it and a plain colour may be shared.
function Lighting.toneFacet(points, color)
  local base = color.base or color
  local tone = color.tone or 0
  local nx, ny, nz = Lighting.normalForTone(tone)
  local facet = Lighting.newFacet(points, base, nx, ny, nz)
  facet.tone = tone
  return facet
end

-- Shapes the hand-shaded facets of one list once they are all built. Facets sharing a corner
-- make one part (a crystal, a lump of a bush, a bloom, a length of trunk), and each facet leans
-- outwards from the middle of its part's bounds, keeping its tone under the default light.
function Lighting.shape(facets)
  local parent, owner = {}, {}
  local function find(i)
    while parent[i] ~= i do
      parent[i] = parent[parent[i]]
      i = parent[i]
    end
    return i
  end
  for i in ipairs(facets) do parent[i] = i end
  for i, facet in ipairs(facets) do
    if facet.tone then
      local points = facet.points
      for k = 1, #points - 1, 2 do
        local corner = math.floor(points[k] * 4 + 0.5) .. ":" .. math.floor(points[k + 1] * 4 + 0.5)
        local other = owner[corner]
        if other then
          local a, b = find(i), find(other)
          if a ~= b then parent[a] = b end
        else
          owner[corner] = i
        end
      end
    end
  end
  local bounds = {}
  for i, facet in ipairs(facets) do
    if facet.tone then
      local root = find(i)
      local box = bounds[root] or {math.huge, math.huge, -math.huge, -math.huge}
      bounds[root] = box
      local points = facet.points
      for k = 1, #points - 1, 2 do
        box[1], box[3] = math.min(box[1], points[k]), math.max(box[3], points[k])
        box[2], box[4] = math.min(box[2], points[k + 1]), math.max(box[4], points[k + 1])
      end
    end
  end
  for i, facet in ipairs(facets) do
    if facet.tone then
      local box, points = bounds[find(i)], facet.points
      local cx, cy, corners = 0, 0, 0
      for k = 1, #points - 1, 2 do
        cx, cy, corners = cx + points[k], cy + points[k + 1], corners + 1
      end
      cx, cy = cx / corners, cy / corners
      local halfWidth = math.max((box[3] - box[1]) * 0.5, 1e-6)
      local halfHeight = math.max((box[4] - box[2]) * 0.5, 1e-6)
      local dx = (cx - (box[1] + box[3]) * 0.5) / halfWidth * Lighting.dome
      local dy = (cy - (box[2] + box[4]) * 0.5) / halfHeight * Lighting.dome
      facet.nx, facet.ny, facet.nz = Lighting.normalForTone(facet.tone, dx, dy)
    end
  end
  Lighting.relight(facets, Lighting.defaultX, Lighting.defaultY, Lighting.defaultZ)
end

-- Recolours facets in place for a unit light. Facets without a normal are left alone.
function Lighting.relight(facets, lx, ly, lz)
  for _, facet in ipairs(facets) do
    if facet.nx then blend(facet.color, facet.base, Lighting.amount(facet, lx, ly, lz)) end
  end
end

return Lighting
