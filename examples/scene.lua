-- A small scene that uses the kit the way a game would: a long side-view strip scattered from a
-- biome and batched, a walker who pushes plants aside, a camera that culls what is off screen, and
-- a day that keeps running. Run it from the parent directory with: love trees --scene
local PolyTrees = require("polytrees")

local worldWidth, depth = 6000, 90
local renderer, scene
local biomeIndex = 1
local walker = {x = 400, speed = 220}
local camera = 0
local drawn = 0

local function clamp(value, low, high)
  return math.max(low, math.min(high, value))
end

local function buildScene()
  scene = PolyTrees.scatter({
    biome = PolyTrees.biomes[biomeIndex], seed = 7, width = worldWidth, height = depth,
    -- Stone, wood and cacti share meshes; plants stay apart, so the walker can push them.
    batch = "static",
  })
end

function love.load()
  love.window.setTitle("PolyTrees scene example")
  renderer = PolyTrees.newRenderer({windStrength = 3, occlusion = 0.5, timeOfDay = 0.32})
  buildScene()
end

function love.update(dt)
  renderer:update(dt)
  renderer:setTimeOfDay(renderer:getTimeOfDay() + dt * 0.008)
  local direction = (love.keyboard.isDown("right", "d") and 1 or 0) - (love.keyboard.isDown("left", "a") and 1 or 0)
  walker.x = clamp(walker.x + direction * walker.speed * dt, 0, worldWidth)
  camera = clamp(walker.x - love.graphics.getWidth() / 2, 0, worldWidth - love.graphics.getWidth())
  renderer:setPushers({{x = walker.x, y = depth * 0.6, radius = 55, strength = 14}})
end

function love.keypressed(key)
  if key == "escape" then
    love.event.quit()
  elseif key == "space" then
    renderer:addImpulse({x = walker.x, y = depth * 0.6, radius = 170, strength = 42})
  elseif key == "b" then
    biomeIndex = biomeIndex % #PolyTrees.biomes + 1
    buildScene()
  elseif key == "n" then
    renderer:setSeason(renderer:getSeason() + 0.25)
  elseif key == "t" then
    renderer:setTimeOfDay(renderer:getTimeOfDay() + 0.1)
  end
end

function love.draw()
  local width, height = love.graphics.getDimensions()
  local sr, sg, sb = renderer:getSkyColor()
  love.graphics.clear(sr, sg, sb)
  local horizon = height * 0.62

  love.graphics.push()
  love.graphics.translate(-math.floor(camera), horizon)
  -- The ground: earth tinted by the sky, starting just behind the strip everything stands in.
  love.graphics.setColor(0.36 * 0.7 + sr * 0.3, 0.44 * 0.7 + sg * 0.3, 0.26 * 0.7 + sb * 0.3)
  love.graphics.rectangle("fill", camera, -6, width, height)
  drawn = renderer:drawScene(scene, {shadows = "cast", cull = {x = camera, y = -height, width = width, height = height * 2}})
  -- The walker, standing in the middle of the band.
  local feet = depth * 0.6
  love.graphics.setColor(0.16, 0.18, 0.22)
  love.graphics.rectangle("fill", walker.x - 6, feet - 30, 12, 26, 5, 5)
  love.graphics.circle("fill", walker.x, feet - 38, 8)
  love.graphics.rectangle("fill", walker.x - 6, feet - 6, 4, 6)
  love.graphics.rectangle("fill", walker.x + 2, feet - 6, 4, 6)
  love.graphics.pop()

  love.graphics.setColor(0, 0, 0, 0.55)
  love.graphics.rectangle("fill", 12, 12, 520, 58, 8, 8)
  love.graphics.setColor(1, 1, 1, 0.92)
  love.graphics.print("A / D or arrows walk  ·  Space burst  ·  B biome  ·  N season  ·  T time  ·  Esc quit", 24, 22)
  love.graphics.print(string.format("%s  ·  drawn %d of %d assets  ·  %d fps", PolyTrees.biomes[biomeIndex],
    drawn, #scene.entries, love.timer.getFPS()), 24, 44)
end
