local Tree = require("tree")

local palettes = {
  {name="Spring", color={0.26,0.62,0.18,1}, shape="round", width=45,height=52,sectors=11,rings=3},
  {name="Citrus", color={0.88,0.34,0.045,1}, shape="pear", arrangement="clustered",width=48,height=53,sectors=9,rings=2},
  {name="Crimson", color={0.61,0.10,0.18,1}, shape="column",width=37,height=60,sectors=9,rings=3},
  {name="Golden", color={0.94,0.58,0.02,1}, shape="wild",arrangement="clustered",width=43,height=44,sectors=8,rings=2},
  {name="Blossom", color={0.83,0.45,0.66,1}, shape="windswept",width=59,height=34,sectors=10,rings=2},
  {name="Midnight", color={0.25,0.12,0.33,1}, shape="broad",width=50,height=50,sectors=8,rings=2,trunkWidth=13},
  {name="Rose", color={0.86,0.40,0.60,1}, shape="droop",width=49,height=48,sectors=9,rings=2},
  {name="Moss", color={0.35,0.47,0.10,1}, shape="umbrella",arrangement="clustered",width=57,height=44,sectors=9,rings=2,trunkWidth=12},
  {name="Ember", color={0.66,0.23,0.06,1}, shape="broad",width=52,height=46,sectors=8,rings=2},
  {name="Lavender", color={0.30,0.37,0.78,1}, shape="wild",arrangement="clustered",width=52,height=48,sectors=8,rings=2},
  {name="Candy", color={0.81,0.35,0.66,1}, shape="droop",width=45,height=56,sectors=8,rings=2},
  {name="Honey", color={0.84,0.56,0.16,1}, shape="pear",width=45,height=51,sectors=8,rings=2},
  {name="Flame", color={0.96,0.30,0.025,1}, shape="wild",arrangement="clustered",width=51,height=55,sectors=8,rings=2},
  {name="Lime", color={0.42,0.69,0.18,1}, shape="broad",width=52,height=48,sectors=7,rings=2,trunkColor={0.28,0.29,0.30,1}},
  {name="Copper", color={0.50,0.18,0.09,1}, shape="round",arrangement="clustered",width=45,height=51,sectors=8,rings=2},
  {name="Harvest", color={0.45,0.48,0.08,1}, shape="wild",width=48,height=51,sectors=9,rings=3},
  {name="Cypress", color={0.27,0.36,0.12,1}, shape="conifer",arrangement="tiered",width=35,height=63,sectors=8,rings=2,trunkHeight=58},
  {name="Boxwood", color={0.22,0.38,0.10,1}, shape="broad",arrangement="clustered",width=59,height=29,sectors=8,rings=2,trunkHeight=18,trunkWidth=9,branches=1,canopyLift=0},
  {name="Bonfire", color={0.89,0.29,0.025,1}, shape="wild",arrangement="clustered",width=52,height=50,sectors=7,rings=2},
  {name="Plum", color={0.34,0.18,0.31,1}, shape="umbrella",arrangement="clustered",width=55,height=42,sectors=8,rings=2},
  {name="Wisteria", color={0.42,0.42,0.78,1}, shape="droop",arrangement="clustered",width=59,height=42,sectors=8,rings=2},
  {name="Olive", color={0.34,0.40,0.09,1}, shape="windswept",width=62,height=38,sectors=9,rings=2,trunkWidth=12},
  {name="Tangerine", color={0.93,0.37,0.02,1}, shape="broad",arrangement="clustered",width=50,height=45,sectors=7,rings=2},
  {name="Azure", color={0.05,0.50,0.68,1}, shape="droop",arrangement="clustered",width=55,height=45,sectors=8,rings=2,trunkColor={0.25,0.20,0.19,1}},
}

local trees = {}
local seedOffset = 0
local selected = nil
local hovered = nil
local layout = {}
local titleFont, labelFont, smallFont
local captureRequested = os.getenv("TREES_CAPTURE") ~= nil
local captureQueued = false
local captureFrames = 0
local elapsed = 0
local pixelMode = os.getenv("TREES_PIXEL") ~= nil
local pixelScale = 3
local pixelCanvas
local windEnabled = os.getenv("TREES_NO_WIND") == nil
local windStrength = 3.2
local windShader

local function screenshotName()
  return "procedural-trees-" .. os.date("%Y%m%d-%H%M%S") .. ".png"
end

local function rebuildTrees()
  trees = {}
  for index = 1, 24 do
    local preset = palettes[index]
    trees[index] = Tree.new({
      seed = 1709 + index * 103 + seedOffset,
      name = preset.name,
      color = preset.color,
      shape = preset.shape,
      width = preset.width,
      height = preset.height,
      rings = preset.rings,
      sectors = preset.sectors,
      scale = 0.88 + (index % 4) * 0.035,
      trunkHeight = preset.trunkHeight or 56 + index % 5 * 5,
      trunkWidth = preset.trunkWidth or 7 + index % 4,
      trunkColor = preset.trunkColor,
      branches = preset.branches or 2 + index % 3,
      arrangement = preset.arrangement,
      lobeShape = preset.lobeShape,
      canopyLift = preset.canopyLift,
      trunkStyle = preset.trunkStyle or (index % 3 == 0 and "forked" or "classic"),
    })
  end
end

local function makeFonts()
  titleFont = love.graphics.newFont(24)
  labelFont = love.graphics.newFont(13)
  smallFont = love.graphics.newFont(12)
end

function love.load()
  love.graphics.setBackgroundColor(0.955, 0.948, 0.925)
  love.graphics.setLineStyle("smooth")
  love.graphics.setDefaultFilter("linear", "linear")
  makeFonts()
  local ok, shader = pcall(love.graphics.newShader, "wind.glsl")
  if ok then
    windShader = shader
  else
    windEnabled = false
    print("Wind shader unavailable: " .. tostring(shader))
  end
  rebuildTrees()
end

function love.resize()
  pixelCanvas = nil
end

local function calculateLayout(width, height)
  local marginX = math.max(28, width * 0.035)
  local top = 104
  local bottom = 42
  local columns, rows = 6, 4
  local cellWidth = (width - marginX * 2) / columns
  local cellHeight = (height - top - bottom) / rows
  layout = {}
  for index = 1, #trees do
    local column = (index - 1) % columns
    local row = math.floor((index - 1) / columns)
    layout[index] = {
      x = marginX + cellWidth * (column + 0.5),
      groundY = top + cellHeight * (row + 0.78),
      left = marginX + cellWidth * column,
      top = top + cellHeight * row,
      width = cellWidth,
      height = cellHeight,
    }
  end
end

local function treeAt(x, y)
  for index, box in ipairs(layout) do
    if x >= box.left and x < box.left + box.width
      and y >= box.top and y < box.top + box.height then
      return index
    end
  end
end

function love.mousemoved(x, y)
  hovered = treeAt(x, y)
end

function love.mousepressed(x, y, button)
  if button == 1 then selected = treeAt(x, y) end
end

function love.keypressed(key)
  if key == "escape" then love.event.quit() end
  if key == "space" or key == "r" then
    seedOffset = seedOffset + 10000
    rebuildTrees()
  elseif key == "s" then
    love.graphics.captureScreenshot(screenshotName())
  elseif key == "p" then
    pixelMode = not pixelMode
  elseif key == "w" and windShader then
    windEnabled = not windEnabled
  elseif key == "[" then
    windStrength = math.max(0, windStrength - 0.8)
  elseif key == "]" then
    windStrength = math.min(12, windStrength + 0.8)
  end
end

function love.update(dt)
  elapsed = elapsed + dt
  if captureQueued then
    captureFrames = captureFrames + 1
    if captureFrames >= 120 then love.event.quit() end
  end
end

local function drawHeader(width)
  love.graphics.setColor(0.105, 0.13, 0.12, 1)
  love.graphics.setFont(titleFont)
  love.graphics.print("LOW-POLY ARBORETUM", 34, 25)
  love.graphics.setFont(smallFont)
  love.graphics.setColor(0.30, 0.34, 0.31, 1)
  local renderer = pixelMode and "PIXEL" or "VECTOR"
  local wind = windEnabled and string.format("WIND %.1f", windStrength) or "WIND OFF"
  love.graphics.print("SPACE regenerate  ·  P render  ·  W wind  ·  [ ] strength  ·  S screenshot", 36, 59)
  love.graphics.setColor(0.12, 0.38, 0.30, 1)
  love.graphics.printf(renderer .. "  ·  " .. wind, 0, 31, width - 35, "right")
  love.graphics.setColor(0.17, 0.32, 0.27, 0.18)
  love.graphics.rectangle("fill", 34, 83, width - 68, 1)
end

local function drawGallery()
  local rendering = {
    -- LÖVE's immediate polygon batches are not dependable when a custom
    -- position shader targets a downscaled Canvas. Pixel mode uses snapped
    -- canopy displacement; vector mode keeps the articulated vertex shader.
    windShader = windEnabled and not pixelMode and windShader or nil,
    pixelWind = windEnabled and pixelMode,
    pixelGrid = pixelScale,
    windStrength = windStrength,
    elapsed = elapsed,
  }
  for index, tree in ipairs(trees) do
    local box = layout[index]
    local fitScale = math.min(1, box.height * 0.78 / (145 * tree.scale))
    if hovered == index then
      love.graphics.setColor(1, 1, 1, 0.55)
      love.graphics.rectangle("fill", box.left + 5, box.top + 4,
        box.width - 10, box.height - 8, 12, 12)
    end
    tree:draw(box.x, box.groundY, selected == index, fitScale, rendering)
  end
end

local function drawInterface(width)
  drawHeader(width)
  for index, tree in ipairs(trees) do
    local box = layout[index]
    love.graphics.setFont(labelFont)
    love.graphics.setColor(0.27, 0.30, 0.27, hovered == index and 0.95 or 0.58)
    love.graphics.printf(string.format("%02d  %s", index, tree.name),
      box.left, box.top + box.height - 22, box.width, "center")
  end

  if selected then
    local tree = trees[selected]
    love.graphics.setColor(0.08, 0.11, 0.10, 0.92)
    love.graphics.rectangle("fill", width - 212, 23, 178, 48, 9, 9)
    love.graphics.setColor(0.93, 0.95, 0.91, 1)
    love.graphics.setFont(smallFont)
    love.graphics.printf(string.format("%s · %s trunk\nseed %d",
      tree.name, tree.trunkStyle, tree.seed),
      width - 202, 31, 158, "center")
  end
end

local function drawScene(width, height)
  calculateLayout(width, height)
  drawGallery()
  drawInterface(width)
end

local function ensurePixelCanvas(width, height)
  local canvasWidth = math.ceil(width / pixelScale)
  local canvasHeight = math.ceil(height / pixelScale)
  if not pixelCanvas or pixelCanvas:getWidth() ~= canvasWidth
    or pixelCanvas:getHeight() ~= canvasHeight then
    pixelCanvas = love.graphics.newCanvas(canvasWidth, canvasHeight)
    pixelCanvas:setFilter("nearest", "nearest")
  end
end

function love.draw()
  local width, height = love.graphics.getDimensions()
  if pixelMode then
    calculateLayout(width, height)
    ensurePixelCanvas(width, height)
    love.graphics.setCanvas(pixelCanvas)
    love.graphics.clear(0.955, 0.948, 0.925, 1)
    love.graphics.push()
    love.graphics.scale(1 / pixelScale)
    drawGallery()
    love.graphics.pop()
    love.graphics.setCanvas()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(pixelCanvas, 0, 0, 0, pixelScale, pixelScale)
    drawInterface(width)
  else
    drawScene(width, height)
  end

  if captureRequested and not captureQueued then
    captureQueued = true
    love.graphics.captureScreenshot(screenshotName())
  end
end
