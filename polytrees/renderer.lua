-- Renderer: shared drawing state for any number of assets. It holds the wind, the light and the
-- colour style and surface, and draws each asset with the matching material (see materials.lua).
-- Wind and light are shader uniforms, so changing either costs nothing per asset.
local Lighting = require("polytrees.lighting")
local Materials = require("polytrees.materials")
local Theme = require("polytrees.theme")
local Daylight = require("polytrees.daylight")

local Renderer = {}
Renderer.__index = Renderer

function Renderer.new(options)
  options = options or {}
  local self = setmetatable({}, Renderer)
  self.elapsed = 0
  self.pushers, self.impulses = {}, {}
  self.windStrength = options.windStrength or 3.2
  self.windEnabled = options.windEnabled ~= false
  self.pixelMode = options.pixelMode or false
  self.pixelGrid = options.pixelGrid or 3
  local wind = options.windDirection
  if type(wind) == "table" then
    self:setWindDirection(wind.x or wind[1] or 0, wind.y or wind[2] or 0)
  else
    self:setWindDirection(wind or 0, 0)
  end
  self.shaderPath = options.shaderPath
  -- nil follows PolyTrees.setColorStyle.
  self.colorStyle = options.colorStyle
  self.surface = options.surface or "plain"
  -- Values for the colour style's and surface's own uniforms, starting from the built-in defaults.
  self.styleValues = {}
  for name, value in pairs(Materials.values) do self.styleValues[name] = value end
  for name, value in pairs(options.styleValues or {}) do self.styleValues[name] = value end
  -- The light colours and grade set directly or by a theme, which a time of day layers over.
  self.lightBase = {warm = {Lighting.warm[1], Lighting.warm[2], Lighting.warm[3]},
    cool = {Lighting.cool[1], Lighting.cool[2], Lighting.cool[3]}}
  self.baseGrade = {}
  self.lightStamp = 0
  local light = options.light or {}
  self:setLight(light.x or light[1] or Lighting.defaultX, light.y or light[2] or Lighting.defaultY,
    light.z or light[3] or Lighting.defaultZ)
  self:setSeason(options.season or 0.25)
  if options.snow then self:setSnow(options.snow) end
  if options.timeOfDay then self:setTimeOfDay(options.timeOfDay) end
  if options.occlusion then self:setOcclusion(options.occlusion) end
  if not self:getMaterial() then self.windEnabled = false end
  return self
end

-- The material for this renderer's colour style and surface, or nil and the reason it failed
-- (also kept in `shaderError`).
function Renderer:getMaterial()
  local style = self.colorStyle or Lighting.style
  if self.materialStyle ~= style or self.materialSurface ~= self.surface
      or self.materialGeneration ~= Materials.generation then
    self.material, self.shaderError = Materials.shader(style, self.surface, self.shaderPath)
    self.materialStyle, self.materialSurface = style, self.surface
    self.materialGeneration = Materials.generation
  end
  return self.material, self.shaderError
end

function Renderer:update(dt)
  self.elapsed = self.elapsed + dt
  for index = #self.impulses, 1, -1 do
    local impulse = self.impulses[index]
    impulse.age = impulse.age + dt
    if impulse.age >= impulse.duration then table.remove(self.impulses, index) end
  end
end

-- Things that push plants aside as they pass, such as a player walking through grass: a list of
-- {x =, y =, radius = 60, strength = 12}, in the coordinates assets are drawn at, replacing the
-- last list. Plants within `radius` lean away by up to `strength` pixels at their tops, and trees
-- bend less. Call it whenever the pushers move.
function Renderer:setPushers(list)
  self.pushers = list or {}
end

-- A burst that shoves plants away and lets them spring back, such as an explosion or a landing:
-- {x =, y =, radius = 80, strength = 24, duration = 1.2}. It fades out over `duration` seconds.
function Renderer:addImpulse(impulse)
  assert(type(impulse) == "table" and type(impulse.x) == "number" and type(impulse.y) == "number",
    "polytrees: an impulse needs x and y")
  self.impulses[#self.impulses + 1] = {x = impulse.x, y = impulse.y, radius = impulse.radius or 80,
    strength = impulse.strength or 24, duration = impulse.duration or 1.2, age = 0}
end

-- How far pushers and impulses shove an asset drawn at (x, y), in the asset's own units: away from
-- each source, most at its middle and fading to nothing at its radius. From the side, how far
-- back or forward a source stands counts for less than how far across.
local function pushAt(self, object, x, y, scale)
  if #self.pushers == 0 and #self.impulses == 0 then return nil, nil end
  local depth = object.view == "top" and 1 or 0.4
  local px, py = 0, 0
  local function add(source, strength)
    local radius = source.radius or 60
    local dx, dy = x - source.x, (y - source.y) * depth
    local distance = math.sqrt(dx * dx + dy * dy)
    if distance >= radius or distance < 0.001 then return end
    local reach = 1 - distance / radius
    local amount = strength * reach * reach * (3 - 2 * reach)
    px, py = px + dx / distance * amount, py + dy / distance * amount
  end
  for _, pusher in ipairs(self.pushers) do add(pusher, pusher.strength or 12) end
  for _, impulse in ipairs(self.impulses) do
    local fade = 1 - impulse.age / impulse.duration
    add(impulse, impulse.strength * fade * fade * math.cos(impulse.age * 9))
  end
  local total = (object.scale or 1) * (scale or 1)
  return px / total, py / total
end

function Renderer:setPixelMode(enabled)
  self.pixelMode = not not enabled
end

-- How coarse the wind's steps are in pixel mode, in scene units: give it the same number the
-- drawing is scaled down by, so a swaying leaf lands on the pixels it is drawn with rather than
-- crawling between them.
function Renderer:setPixelGrid(size)
  assert(type(size) == "number" and size > 0, "polytrees: pixel grid must be above 0")
  self.pixelGrid = size
end

function Renderer:setWindEnabled(enabled)
  self.windEnabled = not not enabled and self:getMaterial() ~= nil
end

function Renderer:toggleWind()
  self:setWindEnabled(not self.windEnabled)
end

function Renderer:setWindStrength(strength)
  self.windStrength = math.max(0, math.min(12, strength))
end

-- Which way the wind blows, each axis from -1 to 1: x across the screen and y into it. 0 sways
-- evenly both ways; otherwise everything leans that way, as far as the size says, and gusts push
-- it further. Side view uses x; y is for views that look down on the ground.
function Renderer:setWindDirection(x, y)
  self.windDirection = math.max(-1, math.min(1, x or 0))
  self.windDirectionY = math.max(-1, math.min(1, y or 0))
end

function Renderer:getWindDirection()
  return self.windDirection, self.windDirectionY
end

-- Where the light comes from, as a direction in screen space: x right, y down, z towards the
-- viewer. Only the direction counts, not the length. The default is up and to the left, in front.
-- Free to change every frame.
function Renderer:setLight(x, y, z)
  self.lightX, self.lightY, self.lightZ = Lighting.unit(x, y, z)
  self.lightStamp = self.lightStamp + 1
end

function Renderer:getLight()
  return self.lightX, self.lightY, self.lightZ
end

-- The time of year, from 0 to 1: 0 spring, 0.25 summer (the assets' own colours, the default),
-- 0.5 autumn and 0.75 winter, wrapping round. Broadleaf crowns turn and drop their leaves, grass
-- dries and evergreens dull. Free to change every frame.
function Renderer:setSeason(season)
  assert(type(season) == "number", "polytrees: season must be a number")
  self.season = season % 1
  for name, value in pairs(Materials.seasonValues(self.season)) do self:setStyleValue(name, value) end
end

function Renderer:getSeason()
  return self.season
end

-- How much snow lies on everything, from 0 to 1, settling first on what faces up (or from above,
-- on what stands highest); `color` changes its colour. Free to change every frame.
function Renderer:setSnow(amount, color)
  assert(type(amount) == "number", "polytrees: snow must be a number")
  self:setStyleValue("snow", math.max(0, math.min(1, amount)))
  if color then self:setStyleValue("snowColor", {color[1], color[2], color[3]}) end
end

function Renderer:getSnow()
  return self.styleValues.snow
end

-- This renderer's colour style, or nil to follow PolyTrees.setColorStyle.
function Renderer:setColorStyle(style)
  assert(style == nil or Materials.colorStyles[style], "polytrees: unknown colour style " .. tostring(style))
  self.colorStyle = style
end

function Renderer:getColorStyle()
  return self.colorStyle or Lighting.style
end

-- What a lit pixel finally looks like: "plain", "facets" (a line along every facet edge), or a
-- surface registered with PolyTrees.registerSurface.
function Renderer:setSurface(surface)
  assert(Materials.surfaces[surface], "polytrees: unknown surface " .. tostring(surface))
  self.surface = surface
end

function Renderer:getSurface()
  return self.surface
end

-- A value for a colour style's or surface's uniform, such as toonBands, outlineColor or
-- outlineWidth, or one a custom style declares. Free to change every frame.
function Renderer:setStyleValue(name, value)
  self.styleValues[name] = value
  self.lightStamp = self.lightStamp + 1
end

function Renderer:getStyleValue(name)
  return self.styleValues[name]
end

-- Sends the light colours and grade: those set directly or by a theme, with the time of day's
-- layered over them when there is one. Their tints blend by how strongly each applies.
local function applyColors(self)
  local day = self.daylight
  local warm, cool = self.lightBase.warm, self.lightBase.cool
  if day then
    warm = {warm[1] * day.warm[1], warm[2] * day.warm[2], warm[3] * day.warm[3]}
    cool = {cool[1] * day.cool[1], cool[2] * day.cool[2], cool[3] * day.cool[3]}
  end
  self:setStyleValue("warm", {warm[1], warm[2], warm[3]})
  self:setStyleValue("cool", {cool[1], cool[2], cool[3]})
  local grade = self.baseGrade
  local saturation, brightness = grade.saturation or 1, grade.brightness or 1
  local tint, amount = grade.tint or {1, 1, 1}, grade.tintAmount or 0
  if day then
    saturation, brightness = saturation * day.saturation, brightness * day.brightness
    local total = amount + day.tintAmount
    if total > 0 then
      tint = {(tint[1] * amount + day.tint[1] * day.tintAmount) / total,
        (tint[2] * amount + day.tint[2] * day.tintAmount) / total,
        (tint[3] * amount + day.tint[3] * day.tintAmount) / total}
    end
    amount = 1 - (1 - amount) * (1 - day.tintAmount)
  end
  self:setStyleValue("gradeSaturation", saturation)
  self:setStyleValue("gradeBrightness", brightness)
  self:setStyleValue("gradeTint", {tint[1], tint[2], tint[3]})
  self:setStyleValue("gradeTintAmount", amount)
end

-- A colour grade for everything this renderer draws: {saturation =, brightness =, tint = {r, g, b},
-- tintAmount =}. Missing fields go back to no change (1, 1, white, 0). Free to change every frame,
-- for a dusk or a storm; a time of day layers over it.
function Renderer:setGrade(grade)
  grade = grade or {}
  local tint = grade.tint
  self.baseGrade = {saturation = grade.saturation, brightness = grade.brightness, tintAmount = grade.tintAmount,
    tint = tint and {tint[1], tint[2], tint[3]}}
  applyColors(self)
end

-- The time of day, from 0 to 1: 0 midnight, 0.25 dawn, 0.5 noon, 0.75 sunset, wrapping round. It
-- sets the light's direction, tints the light colours and grade over the theme's, and weakens cast
-- shadows at night (see polytrees/daylight.lua). Free to change every frame. nil stops it, leaving
-- the light where it is and the colours as set without it.
function Renderer:setTimeOfDay(time)
  if time == nil then
    self.timeOfDay, self.daylight = nil, nil
  else
    assert(type(time) == "number", "polytrees: time of day must be a number")
    self.timeOfDay = time % 1
    self.daylight = Daylight.at(self.timeOfDay)
    self:setLight(self.daylight.lightX, self.daylight.lightY, self.daylight.lightZ)
  end
  applyColors(self)
end

function Renderer:getTimeOfDay()
  return self.timeOfDay
end

-- A sky colour for the time of day, for a background to match; noon's when none is set.
function Renderer:getSkyColor()
  local sky = (self.daylight or Daylight.at(0.5)).sky
  return sky[1], sky[2], sky[3]
end

-- How much darker assets grow towards their base, from 0 (the default, none) to 1, as though the
-- ground and their own mass shade their lower parts. From the side it follows height above the
-- ground, from above the height of each facet.
function Renderer:setOcclusion(amount)
  assert(type(amount) == "number", "polytrees: occlusion must be a number")
  self:setStyleValue("occlusion", math.max(0, math.min(1, amount)))
end

function Renderer:getOcclusion()
  return self.styleValues.occlusion or 0
end

-- The light's colours for the rich and toon styles: {warm = {r, g, b}, cool = {r, g, b}, warmth =,
-- shadowDepth =, coolness =, saturation =}. Only the fields given change.
function Renderer:setLightColors(colors)
  for _, name in ipairs({"warm", "cool"}) do
    local color = colors[name]
    if color then self.lightBase[name] = {color[1], color[2], color[3]} end
  end
  for _, name in ipairs({"warmth", "shadowDepth", "coolness", "saturation"}) do
    if colors[name] then self:setStyleValue(name, colors[name]) end
  end
  applyColors(self)
end

-- A theme's light colours and grade (a preset name, a table, or nil for the defaults). Assets take
-- the same theme as their `theme` option for their own colours.
function Renderer:setTheme(theme)
  theme = theme and Theme.new(theme) or {}
  self:setLightColors({warm = theme.warm or Lighting.warm, cool = theme.cool or Lighting.cool})
  self:setGrade(theme.grade)
  self.theme = theme.isTheme and theme or nil
end

local function rendering(self, material, softShadow, shadowPass, phase, pushX, pushY)
  return {
    phase = phase,
    pushX = pushX,
    pushY = pushY,
    material = material,
    wind = self.windEnabled,
    pixelWind = self.windEnabled and self.pixelMode,
    pixelGrid = self.pixelGrid,
    windStrength = self.windStrength,
    windDirection = self.windDirection,
    windDirectionY = self.windDirectionY,
    elapsed = self.elapsed,
    softShadow = softShadow,
    shadowPass = shadowPass,
  }
end

-- Draws an asset. Options: `scale`, an extra scale multiplier; `shadow = false` to leave out the
-- asset's own soft ground shadow, as when drawing cast shadows instead; and `phase`, an offset for
-- the wind's timing, so the same asset drawn in several places does not sway in step.
function Renderer:draw(object, x, groundY, options)
  options = options or {}
  -- An asset sends the wind for itself, so whatever the batches left standing is no longer there.
  self.batchStamp = nil
  local material = self:getMaterial()
  if material then
    Materials.useLighting(material, self, self.lightStamp, self.lightX, self.lightY, self.lightZ, self.styleValues)
  end
  local pushX, pushY = pushAt(self, object, x, groundY, options.scale)
  object:draw(x, groundY, options.scale, rendering(self, material, options.shadow, nil, options.phase, pushX, pushY))
end

-- Shadow uniforms for the renderer's light: from the side a skew along the ground, from above an
-- offset per unit of height.
local function sendShadowUniforms(self, material)
  -- A light up and to the left throws shadows to the right, longer as the light gets lower. Capped,
  -- so a low sun lays long shadows without streaking across the whole scene.
  local skew = math.max(-1.8, math.min(1.8, -self.lightX / math.max(-self.lightY, 0.35)))
  Materials.send(material, "shadowSkew", skew * (self.styleValues.shadowLength or 0.6))
  -- From above, a shadow falls away from the light along the ground, further the lower it is;
  -- shorter by default than from the side, so tall assets still read as standing on their shadow.
  local height = math.max(self.lightZ, 0.2)
  local reach = self.styleValues.topShadowLength or 0.3
  Materials.send(material, "shadowOffset", {-self.lightX / height * reach, -self.lightY / height * reach})
  Materials.send(material, "shadowPass", 1)
end

-- Draws one batch of a batched scene (see polytrees/batch.lua): the asset's own mesh, once for every
-- copy of it, with each copy's place, size and wind phase attached per instance. In the shadow pass
-- when `shadowPass`.
-- What every batch of a scene sends alike: the wind, the view and the ground. A scene of five
-- thousand assets draws a few hundred groups, and sending these for each of them costs more than
-- the drawing does, so they are sent once and left until something changes them. `elapsed` is in
-- the stamp, so a new frame sends them again, and anything drawn that is not a batch clears it.
local function batchUniforms(self, material, view, shadowPass)
  local top = view == "top" and 1 or 0
  local strength = self.windEnabled and self.windStrength or 0
  local grid = self.windEnabled and self.pixelMode and self.pixelGrid or 0
  -- Batched trees sway clump by clump too, from the phase each clump carries.
  local clump = self.windEnabled and 0.45 or 0
  local stamp = self.batchStamp
  if stamp and stamp.material == material and stamp.top == top and stamp.elapsed == self.elapsed
      and stamp.strength == strength and stamp.grid == grid and stamp.clump == clump
      and stamp.direction == self.windDirection and stamp.directionY == self.windDirectionY then
    return
  end
  local send = Materials.send
  send(material, "windMode", 0)
  send(material, "topView", top)
  send(material, "groundOffset", 0)
  send(material, "grid", grid)
  send(material, "elapsed", self.elapsed)
  send(material, "strength", strength)
  send(material, "direction", self.windDirection)
  send(material, "directionY", self.windDirectionY)
  send(material, "phase", 0)
  send(material, "clumpSway", clump)
  self.batchStamp = {material = material, top = top, elapsed = self.elapsed, strength = strength,
    grid = grid, clump = clump, direction = self.windDirection, directionY = self.windDirectionY}
end

local function drawBatch(self, batch, shadowPass)
  local material = self:getMaterial()
  if not material or not batch.mesh or not batch.instances then return end
  Materials.useLighting(material, self, self.lightStamp, self.lightX, self.lightY, self.lightZ, self.styleValues)
  batchUniforms(self, material, batch.view, shadowPass)
  local send = Materials.send
  -- These are put back after every draw, so anything drawn next does not inherit them, which is
  -- why they cannot be left standing with the rest.
  send(material, "batched", 1)
  send(material, "instanced", 1)
  if shadowPass then sendShadowUniforms(self, material) end
  local mesh = batch.mesh.mesh
  -- The rows differ from group to group while the asset's mesh is shared between them, so these
  -- are attached for each draw rather than once when the group was built.
  mesh:attachAttribute("InstanceOffset", batch.instances, "perinstance")
  mesh:attachAttribute("InstanceScale", batch.instances, "perinstance")
  mesh:attachAttribute("InstancePhase", batch.instances, "perinstance")
  love.graphics.setShader(material)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.drawInstanced(mesh, batch.count)
  love.graphics.setShader()
  send(material, "batched", 0)
  send(material, "instanced", 0)
  if shadowPass then send(material, "shadowPass", 0) end
end

-- Draws a scene from PolyTrees.scatter, or any list of {asset =, x =, y =, scale =} entries, in
-- order, under the current transform. Options: `shadows`, "none" (the default), "soft" (each
-- asset's own ground shadow) or "cast"; and `cull`, {x =, y =, width =, height =} in the scene's own
-- coordinates, to skip entries wholly outside it, widened by `cullMargin` (32). Returns how many
-- entries were drawn.
function Renderer:drawScene(scene, options)
  options = options or {}
  local shadows = options.shadows or "none"
  assert(shadows == "none" or shadows == "soft" or shadows == "cast", "polytrees: shadows must be none, soft or cast")
  -- A batched scene's draw list, or one item per entry.
  local items = scene.drawList
  if not items then
    items = {}
    for index, entry in ipairs(scene.entries or scene) do items[index] = {entry = entry} end
  end
  local visible = items
  local cull = options.cull
  if cull then
    local margin = options.cullMargin or 32
    visible = {}
    for _, item in ipairs(items) do
      local left, top, right, bottom
      if item.batch then
        left, top, right, bottom = item.batch.left, item.batch.top, item.batch.right, item.batch.bottom
      else
        local entry = item.entry
        local scale = entry.scale or 1
        left, top, right, bottom = entry.asset:bounds()
        left, top = entry.x + left * scale, entry.y + top * scale
        right, bottom = entry.x + right * scale, entry.y + bottom * scale
      end
      if right >= cull.x - margin and left <= cull.x + cull.width + margin
          and bottom >= cull.y - margin and top <= cull.y + cull.height + margin then
        visible[#visible + 1] = item
      end
    end
  end
  if shadows == "cast" then
    self:beginShadows()
    for _, item in ipairs(visible) do
      if item.batch then
        drawBatch(self, item.batch, true)
      else
        local entry = item.entry
        self:drawShadow(entry.asset, entry.x, entry.y, {scale = entry.scale, phase = entry.phase})
      end
    end
    self:endShadows()
  end
  local soft, drawn = shadows == "soft", 0
  for _, item in ipairs(visible) do
    if item.batch then
      if soft then
        for _, entry in ipairs(item.batch.entries) do entry.asset:drawGroundShadow(entry.x, entry.y, entry.scale) end
      end
      drawBatch(self, item.batch, false)
      drawn = drawn + #item.batch.entries
    else
      local entry = item.entry
      self:draw(entry.asset, entry.x, entry.y, {scale = entry.scale, shadow = soft, phase = entry.phase})
      drawn = drawn + 1
    end
  end
  return drawn
end

-- Starts collecting cast shadows: they go to a canvas the size of the current target, so shadows
-- that overlap darken the ground once. Draw every asset's shadow, call endShadows, then draw the
-- assets themselves.
function Renderer:beginShadows()
  local target = love.graphics.getCanvas()
  local width, height = love.graphics.getDimensions()
  if target then width, height = target:getDimensions() end
  if not self.shadowCanvas or self.shadowCanvas:getWidth() ~= width or self.shadowCanvas:getHeight() ~= height then
    self.shadowCanvas = love.graphics.newCanvas(width, height)
    self.shadowCanvas:setFilter("nearest", "nearest")
  end
  self.shadowTarget = target
  love.graphics.setCanvas(self.shadowCanvas)
  love.graphics.clear(0, 0, 0, 0)
end

-- An asset's cast shadow: its silhouette laid flat on the ground and stretched away from the
-- light, swaying with the wind. Call between beginShadows and endShadows.
function Renderer:drawShadow(object, x, groundY, options)
  options = options or {}
  local material = self:getMaterial()
  if not material then return end
  Materials.useLighting(material, self, self.lightStamp, self.lightX, self.lightY, self.lightZ, self.styleValues)
  sendShadowUniforms(self, material)
  local pushX, pushY = pushAt(self, object, x, groundY, options.scale)
  object:draw(x, groundY, options.scale, rendering(self, material, false, true, options.phase, pushX, pushY))
  Materials.send(material, "shadowPass", 0)
end

-- Lays the collected shadows over the ground at `shadowOpacity`.
function Renderer:endShadows()
  love.graphics.setCanvas(self.shadowTarget)
  self.shadowTarget = nil
  love.graphics.push("all")
  love.graphics.origin()
  love.graphics.setBlendMode("alpha", "premultiplied")
  local opacity = (self.styleValues.shadowOpacity or 0.3) * (self.daylight and self.daylight.shadow or 1)
  love.graphics.setColor(opacity, opacity, opacity, opacity)
  love.graphics.draw(self.shadowCanvas, 0, 0)
  love.graphics.pop()
end

return Renderer
