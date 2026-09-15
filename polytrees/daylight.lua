-- Daylight: how a time of day looks. A time from 0 to 1 (0 midnight, 0.25 dawn, 0.5 noon, 0.75
-- sunset) blends between keyframes into a light direction, multipliers for the warm and cool light
-- colours, a colour grade, how strong cast shadows are, and a sky colour for the background. The
-- renderer layers these over its theme and grade. Pure Lua.
local Daylight = {}

local white = {1, 1, 1}

-- Light directions are in screen space, as renderer:setLight takes them: the sun rises low on the
-- left, stands high at noon and sets low on the right; the moon lights the night from up and left.
Daylight.keys = {
  {time = 0.00, light = {-0.35, -0.80, 0.50}, warm = {0.62, 0.72, 1.00}, cool = {0.75, 0.80, 1.05},
    brightness = 0.52, saturation = 0.55, tint = {0.45, 0.55, 0.95}, tintAmount = 0.34, shadow = 0.35,
    sky = {0.10, 0.13, 0.24}},
  {time = 0.22, light = {-0.95, -0.20, 0.35}, warm = {0.90, 0.80, 0.85}, cool = {0.85, 0.85, 1.00},
    brightness = 0.72, saturation = 0.80, tint = {0.75, 0.65, 0.85}, tintAmount = 0.22, shadow = 0.5,
    sky = {0.42, 0.40, 0.55}},
  {time = 0.28, light = {-0.95, -0.30, 0.30}, warm = {1.00, 0.82, 0.62}, cool = {0.95, 0.90, 1.00},
    brightness = 0.92, saturation = 1.08, tint = {1.00, 0.72, 0.50}, tintAmount = 0.16, shadow = 0.8,
    sky = {0.96, 0.74, 0.58}},
  {time = 0.38, light = {-0.60, -0.62, 0.55}, warm = white, cool = white,
    brightness = 1.00, saturation = 1.00, tint = white, tintAmount = 0, shadow = 1,
    sky = {0.72, 0.84, 0.94}},
  {time = 0.50, light = {-0.15, -0.90, 0.75}, warm = white, cool = white,
    brightness = 1.04, saturation = 1.00, tint = white, tintAmount = 0, shadow = 0.9,
    sky = {0.62, 0.80, 0.96}},
  {time = 0.62, light = {0.55, -0.65, 0.55}, warm = white, cool = white,
    brightness = 1.00, saturation = 1.00, tint = white, tintAmount = 0, shadow = 1,
    sky = {0.70, 0.82, 0.94}},
  {time = 0.72, light = {0.95, -0.30, 0.30}, warm = {1.00, 0.74, 0.50}, cool = {0.95, 0.85, 1.00},
    brightness = 0.90, saturation = 1.10, tint = {1.00, 0.62, 0.42}, tintAmount = 0.20, shadow = 0.85,
    sky = {0.98, 0.62, 0.44}},
  {time = 0.80, light = {0.90, -0.35, 0.35}, warm = {0.85, 0.72, 0.90}, cool = {0.80, 0.80, 1.00},
    brightness = 0.68, saturation = 0.80, tint = {0.60, 0.50, 0.85}, tintAmount = 0.28, shadow = 0.5,
    sky = {0.36, 0.30, 0.50}},
}

local function mix(a, b, t)
  return a + (b - a) * t
end

local function mixColor(a, b, t)
  return {mix(a[1], b[1], t), mix(a[2], b[2], t), mix(a[3], b[3], t)}
end

-- How the time of day looks: {lightX, lightY, lightZ, warm, cool, brightness, saturation, tint,
-- tintAmount, shadow, sky}. The light direction is not normalised.
function Daylight.at(time)
  assert(type(time) == "number", "polytrees: time of day must be a number")
  local keys = Daylight.keys
  local t = time % 1
  local from, to = keys[#keys], keys[1]
  local start, finish = from.time - 1, to.time
  for index = 1, #keys do
    local nextKey = keys[index + 1]
    if t >= keys[index].time and (not nextKey or t < nextKey.time) then
      from, to = keys[index], nextKey or keys[1]
      start, finish = from.time, nextKey and nextKey.time or 1 + keys[1].time
      break
    end
  end
  local share = finish > start and (t - start) / (finish - start) or 0
  share = share * share * (3 - 2 * share)
  return {
    lightX = mix(from.light[1], to.light[1], share),
    lightY = mix(from.light[2], to.light[2], share),
    lightZ = mix(from.light[3], to.light[3], share),
    warm = mixColor(from.warm, to.warm, share),
    cool = mixColor(from.cool, to.cool, share),
    brightness = mix(from.brightness, to.brightness, share),
    saturation = mix(from.saturation, to.saturation, share),
    tint = mixColor(from.tint, to.tint, share),
    tintAmount = mix(from.tintAmount, to.tintAmount, share),
    shadow = mix(from.shadow, to.shadow, share),
    sky = mixColor(from.sky, to.sky, share),
  }
end

return Daylight
