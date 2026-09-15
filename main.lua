local PolyTrees = require("polytrees")

local overview = {
  {name="Spring", color={0.26,0.62,0.18,1}, shape="round", width=45,height=52,sectors=11,rings=3},
  {name="Citrus", color={0.88,0.34,0.045,1}, shape="pear", arrangement="clustered",width=48,height=53,sectors=9,rings=2},
  {name="Crimson", color={0.61,0.10,0.18,1}, shape="column",width=37,height=60,sectors=9,rings=3},
  {name="Golden", color={0.94,0.58,0.02,1}, shape="wild",arrangement="clustered",width=43,height=44,sectors=8,rings=2},
  {name="Blossom", color={0.83,0.45,0.66,1}, shape="windswept",width=59,height=34,sectors=10,rings=2},
  {name="Midnight", color={0.25,0.12,0.33,1}, shape="broad",width=50,height=50,sectors=8,rings=2,trunkWidth=13},
  {name="Cypress", color={0.27,0.36,0.12,1}, shape="conifer",arrangement="tiered",width=35,height=63,sectors=8,rings=2,trunkHeight=58},
  {name="Boxwood", color={0.22,0.38,0.10,1}, shape="broad",arrangement="clustered",width=59,height=29,sectors=8,rings=2,trunkHeight=18,trunkWidth=9,branches=1,canopyLift=0},
  {kind="bush",name="Fern",color={0.22,0.48,0.11,1},width=82,height=42,lobes=4},
  {kind="bush",name="Berry",color={0.38,0.53,0.10,1},width=76,height=47,lobes=5},
  {kind="bush",name="Heather",color={0.47,0.25,0.45,1},width=72,height=44,lobes=3},
  {kind="bush",name="Golden shrub",color={0.65,0.57,0.10,1},width=85,height=39,lobes=4},
  {kind="flower",name="Poppy",color={0.93,0.12,0.18,1},centerColor={0.18,0.10,0.11,1},
    flowers=1,bloomSize=28,height=76,style="tulip"},
  {kind="flower",name="Aster",color={0.48,0.35,0.82,1},centerColor={0.96,0.65,0.08,1},
    petals=11,flowers=1,bloomSize=28,height=72,style="star"},
  {kind="flower",name="Sun bloom",color={0.96,0.48,0.04,1},centerColor={1.0,0.70,0.12,1},
    flowers=1,bloomSize=27,height=70,style="lotus"},
  {kind="flower",name="Wild rose",color={0.92,0.43,0.58,1},centerColor={0.98,0.74,0.12,1},
    petals=7,flowers=2,bloomSize=20,style="daisy"},
  {kind="rock",name="River stone",color={0.24,0.26,0.27,1},width=78,height=42,sectors=7},
  {kind="rock",name="Standing rock",color={0.20,0.22,0.23,1},width=52,height=65,sectors=7},
  {kind="rock",name="Rock cluster",color={0.28,0.30,0.30,1},width=90,height=54,pieces=7,sectors=7},
  {kind="rock",name="Warm granite",color={0.39,0.31,0.27,1},width=84,height=45,pieces=3,sectors=8},
  {kind="mineral",name="Quartz",color={0.72,0.79,0.85,1},baseColor={0.38,0.39,0.39,1},crystals=4,style="prism"},
  {kind="mineral",name="Amethyst",color={0.48,0.22,0.67,1},baseColor={0.31,0.27,0.34,1},crystals=5},
  {kind="mineral",name="Citrine",color={0.92,0.58,0.10,1},baseColor={0.39,0.34,0.25,1},crystals=4,style="pointed"},
  {kind="mineral",name="Azurite",color={0.08,0.44,0.75,1},baseColor={0.22,0.29,0.34,1},crystals=6,style="diamond"},
}

local colors = {
  {0.24,0.58,0.16,1},{0.56,0.68,0.14,1},{0.91,0.43,0.04,1},
  {0.69,0.14,0.20,1},{0.76,0.36,0.62,1},{0.34,0.31,0.72,1},
  {0.12,0.48,0.55,1},{0.31,0.22,0.36,1},
}

local function treePresets()
  local result={}
  local shapes={"round","umbrella","column","pear","wild","broad","droop","conifer","windswept","spiky"}
  for index=1,24 do
    local shape=shapes[(index-1)%#shapes+1]
    local arrangement=nil
    if index%8==0 then arrangement="tiered"
    elseif index%5==0 then arrangement="clustered" end
    result[index]={kind="tree",name=shape:gsub("^%l",string.upper).." "..index,
      color=colors[(index-1)%#colors+1],shape=shape,arrangement=arrangement,
      lobeShape=index%2==0 and "wild" or "broad",
      width=36+(index*11)%29,height=38+(index*7)%29,
      sectors=7+index%6,rings=2+index%2,trunkHeight=48+(index*9)%35,
      trunkWidth=7+index%6,branches=1+index%4,
      trunkStyle=index%3==0 and "forked" or "classic"}
  end
  return result
end

local function bushPresets()
  local result={}
  for index=1,24 do
    result[index]={kind="bush",name="Shrub "..index,
      color=colors[(index+1)%#colors+1],width=58+(index*13)%40,
      height=29+(index*7)%27,lobes=1+(index-1)%5,sectors=6+index%7,
      stemWidth=1.2+(index%5)*0.45,shadow=index%8~=0,
      stemColor={0.27,0.20,0.10,1}}
  end
  return result
end

local function flowerPresets()
  local result={}
  local styles={"daisy","star","lotus","tulip","spike","puff"}
  local centers={{0.98,0.70,0.08,1},{0.25,0.11,0.06,1},{0.92,0.88,0.42,1}}
  for index=1,24 do
    local style=styles[(index-1)%#styles+1]
    result[index]={kind="flower",name=style:gsub("^%l",string.upper).." "..index,
      style=style,color=colors[(index+2)%#colors+1],
      centerColor=centers[(index-1)%#centers+1],height=58+(index*7)%28,
      bloomSize=18+(index*5)%11,petals=6+index%7,
      stemWidth=1.0+(index%5)*0.42,leaves=(index-1)%4,
      leafSize=0.72+(index%4)*0.18,shadow=index%8~=0,
      flowers=index%6==0 and 3 or (index%4==0 and 2 or 1),
      spread=36+(index*9)%25}
  end
  return result
end

local function rockPresets()
  local result={}
  local stoneColors={{0.20,0.22,0.23,1},{0.34,0.36,0.35,1},{0.42,0.34,0.29,1},{0.28,0.32,0.35,1}}
  local facePalette={{0.20,0.30,0.39,1},{0.43,0.27,0.20,1},{0.33,0.40,0.29,1}}
  local pieceCounts={1,1,1,2,3,5,7,2}
  for index=1,24 do
    local pieces=pieceCounts[(index-1)%#pieceCounts+1]
    result[index]={kind="rock",name=(pieces==1 and "Stone " or "Pile ")..index,
      color=stoneColors[(index-1)%#stoneColors+1],pieces=pieces,
      width=56+(index*13)%42,height=30+(index*11)%42,
      palette=index%6==0 and facePalette or false,shadow=index%8~=0,
      sectors=6+index%7,mergeChance=({0,0.12,0.24,0.42})[(index-1)%4+1]}
  end
  return result
end

local function mineralPresets()
  local result={}
  local styles={"pointed","prism","diamond","mixed"}
  local gems={{0.70,0.82,0.88,1},{0.48,0.20,0.70,1},{0.94,0.56,0.08,1},
    {0.06,0.43,0.77,1},{0.19,0.67,0.51,1},{0.88,0.30,0.48,1}}
  for index=1,24 do
    local style=styles[(index-1)%#styles+1]
    result[index]={kind="mineral",name=style:gsub("^%l",string.upper).." "..index,
      style=style,color=gems[(index-1)%#gems+1],crystals=1+(index-1)%7,
      width=48+(index*7)%24,height=57+(index*11)%32,
      baseVisible=index%5~=0,baseHeight=0.10+(index%5)*0.045,
      shadow=index%8~=0,
      baseColor={0.27,0.28,0.29,1}}
  end
  return result
end

local function speciesPresets()
  local result={}
  for _,species in ipairs(PolyTrees.species) do
    for variant=1,3 do
      result[#result+1]={kind="tree",species=species,
        name=species:gsub("^%l",string.upper).." "..variant}
    end
  end
  return result
end

-- The Seeds page shows one subject across 30 seeds, where sameness that one asset at a time
-- hides is plain to see. V cycles the subject: every species, then every overview preset.
-- TREES_SEEDS picks the starting subject by name, for captures.
local seedSubjects = {}
for _,species in ipairs(PolyTrees.species) do
  seedSubjects[#seedSubjects+1]={kind="tree",species=species,name=species:gsub("^%l",string.upper)}
end
for _,preset in ipairs(overview) do seedSubjects[#seedSubjects+1]=preset end
local seedSubject=1
-- The first match wins: species come first, and an overview preset can share a species' name.
for index,subject in ipairs(seedSubjects) do
  if subject.name:lower()==(os.getenv("TREES_SEEDS") or ""):lower() then
    seedSubject=index
    break
  end
end

local function seedPresets()
  local result={}
  for index=1,30 do
    local preset={}
    for key,value in pairs(seedSubjects[seedSubject]) do preset[key]=value end
    preset.name="seed "..index
    preset.fixedScale=0.9
    result[index]=preset
  end
  return result
end

local pages = {
  {name="Overview",presets=overview},
  {name="Trees",presets=treePresets()},
  {name="Species",presets=speciesPresets()},
  {name="Bushes",presets=bushPresets()},
  {name="Flowers",presets=flowerPresets()},
  {name="Rocks",presets=rockPresets()},
  {name="Minerals",presets=mineralPresets()},
  {name="Seeds",presets={}},
}
local seedsPage = #pages
local function refreshSeeds()
  pages[seedsPage].presets = seedPresets()
  pages[seedsPage].name = "Seeds: " .. seedSubjects[seedSubject].name
end
refreshSeeds()

local trees = {}
local currentPage = math.max(1,math.min(#pages,tonumber(os.getenv("TREES_PAGE")) or 1))
local pageRects = {}
local hoveredPage = nil
local seedOffset = 0
-- Triangles on the current page, for the header.
local pageTriangles = 0
local selected = nil
local hovered = nil
local layout = {}
local titleFont, labelFont, smallFont
local captureRequested = os.getenv("TREES_CAPTURE") ~= nil
-- TREES_SELECT selects an asset by its number on the page, for captures.
local selectOnStart = tonumber(os.getenv("TREES_SELECT") or "")
-- TREES_DETAIL starts at another detail, for captures; T cycles it.
if os.getenv("TREES_DETAIL") then PolyTrees.setDetail(tonumber(os.getenv("TREES_DETAIL"))) end
local detailSteps = {0.25, 0.5, 1, 1.5, 2}
-- Post effect chains B cycles through; TREES_POST picks one by its label, for captures.
local postChains = {
  {label = "NONE"}, {label = "OUTLINE", "outline"}, {label = "PAINT", "paint"},
  {label = "PAINT+OUTLINE", "paint", "outline"},
}
local postIndex = 1
-- Themes G cycles through; TREES_THEME starts with one, for captures.
local themeNames = {false, "spring", "autumn", "night", "desert"}
local themeIndex = 1
local activeTheme
local post
local sceneCanvas
local captureQueued = false
local captureFrames = 0
local pixelMode = os.getenv("TREES_PIXEL") ~= nil
local pixelScale = 3
local pixelCanvas
local renderer

local function screenshotName()
  -- Page names can hold spaces and colons ("Seeds: Oak"), which are not valid in a filename.
  return "polytrees-" .. pages[currentPage].name:lower():gsub("[^%w]+", "-")
    .. "-" .. os.date("%Y%m%d-%H%M%S") .. ".png"
end

local function rebuildTrees()
  trees = {}
  local presets=pages[currentPage].presets
  for index, preset in ipairs(presets) do
    local kind=preset.kind or "tree"
    if kind=="tree" and preset.species then
      trees[index] = PolyTrees.new({
        seed = 1709 + index * 103 + seedOffset, name = preset.name, species = preset.species,
        scale = preset.fixedScale or 0.88 + (index % 4) * 0.035, theme = activeTheme,
      })
    elseif kind=="tree" then
      trees[index] = PolyTrees.new({
      seed = 1709 + index * 103 + seedOffset,
      name = preset.name,
      -- Under a theme the preset's own colours step aside, so the theme shows.
      color = not activeTheme and preset.color or nil,
      theme = activeTheme,
      shape = preset.shape,
      width = preset.width,
      height = preset.height,
      rings = preset.rings,
      sectors = preset.sectors,
      scale = preset.fixedScale or 0.88 + (index % 4) * 0.035,
      trunkHeight = preset.trunkHeight or 56 + index % 5 * 5,
      trunkWidth = preset.trunkWidth or 7 + index % 4,
      trunkColor = not activeTheme and preset.trunkColor or nil,
      branches = preset.branches or 2 + index % 3,
      arrangement = preset.arrangement,
      lobeShape = preset.lobeShape,
      canopyLift = preset.canopyLift,
      trunkStyle = preset.trunkStyle or (index % 3 == 0 and "forked" or "classic"),
      })
    else
      local options = {}
      for key, value in pairs(preset) do
        if key ~= "kind" and key ~= "fixedScale" then options[key] = value end
      end
      options.seed = 1709 + index * 103 + seedOffset
      if activeTheme then
        options.theme = activeTheme
        for _, key in ipairs({"color", "stemColor", "centerColor", "baseColor", "palette"}) do options[key] = nil end
      end
      options.scale = preset.fixedScale or kind == "flower"
        and (1.10 + (index % 3) * 0.035)
        or (0.92 + (index % 3) * 0.04)
      local constructors = {
        bush=PolyTrees.newBush, flower=PolyTrees.newFlower,
        rock=PolyTrees.newRock, mineral=PolyTrees.newMineral,
      }
      trees[index] = constructors[kind](options)
    end
  end
  pageTriangles = 0
  for _, object in ipairs(trees) do pageTriangles = pageTriangles + object:triangleCount() end
end

local function setPage(index)
  currentPage=(index-1)%#pages+1
  selected=nil
  hovered=nil
  rebuildTrees()
end

local function makeFonts()
  titleFont = love.graphics.newFont(24)
  labelFont = love.graphics.newFont(13)
  smallFont = love.graphics.newFont(12)
end

-- The light circles the scene in the screen plane: an angle in degrees (0 from the right, 90
-- from below, 225 up and to the left) and a height towards the viewer. TREES_LIGHT sets the
-- starting angle, for captures.
local lightAngle = tonumber(os.getenv("TREES_LIGHT") or "") or math.deg(math.atan2(-0.62, -0.55)) % 360
local lightHeight = 0.56
local function applyLight()
  local radians = math.rad(lightAngle)
  renderer:setLight(math.cos(radians) * 0.83, math.sin(radians) * 0.83, lightHeight)
end

function love.load()
  love.graphics.setBackgroundColor(0.955, 0.948, 0.925)
  love.graphics.setLineStyle("smooth")
  love.graphics.setDefaultFilter("linear", "linear")
  makeFonts()
  renderer = PolyTrees.newRenderer({
    windEnabled = os.getenv("TREES_NO_WIND") == nil,
    windStrength = 3.2,
    pixelMode = pixelMode,
    pixelGrid = pixelScale,
  })
  applyLight()
  -- TREES_COLOR and TREES_SURFACE start with another colour style or surface, for captures.
  if os.getenv("TREES_COLOR") then PolyTrees.setColorStyle(os.getenv("TREES_COLOR")) end
  if os.getenv("TREES_SURFACE") then renderer:setSurface(os.getenv("TREES_SURFACE")) end
  for index, name in ipairs(themeNames) do
    if name and name == os.getenv("TREES_THEME") then
      themeIndex, activeTheme = index, PolyTrees.newTheme(name)
      renderer:setTheme(activeTheme)
    end
  end
  for index, chain in ipairs(postChains) do
    if chain.label == (os.getenv("TREES_POST") or ""):upper() then
      postIndex = index
      post = index > 1 and PolyTrees.newPost(chain) or nil
    end
  end
  if renderer.shaderError then
    print("Wind shader unavailable: " .. renderer.shaderError)
  end
  rebuildTrees()
  selected = selectOnStart
end

function love.resize()
  pixelCanvas = nil
end

local function calculateLayout(width, height)
  local marginX = math.max(28, width * 0.035)
  local top = 132
  local bottom = 42
  local columns = 6
  local rows = math.max(4, math.ceil(#trees / columns))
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
  hoveredPage=nil
  for index,rect in ipairs(pageRects) do
    if x>=rect.x and x<rect.x+rect.width and y>=rect.y and y<rect.y+rect.height then
      hoveredPage=index
      break
    end
  end
  hovered = treeAt(x, y)
end

function love.mousepressed(x, y, button)
  if button == 1 then
    for index,rect in ipairs(pageRects) do
      if x>=rect.x and x<rect.x+rect.width and y>=rect.y and y<rect.y+rect.height then
        setPage(index)
        return
      end
    end
    -- Clicking the selected asset again, or empty space, clears the selection.
    local hit = treeAt(x, y)
    selected = hit ~= selected and hit or nil
  end
end

function love.keypressed(key)
  if key == "escape" then love.event.quit() end
  if key=="left" or key=="a" then
    setPage(currentPage-1)
  elseif key=="right" or key=="d" or key=="tab" then
    setPage(currentPage+1)
  elseif tonumber(key) and tonumber(key)>=1 and tonumber(key)<=#pages then
    setPage(tonumber(key))
  elseif key == "space" or key == "r" then
    seedOffset = seedOffset + 10000
    rebuildTrees()
  elseif key == "s" then
    love.graphics.captureScreenshot(screenshotName())
  elseif key == "p" then
    pixelMode = not pixelMode
    renderer:setPixelMode(pixelMode)
  elseif key == "w" then
    renderer:toggleWind()
  elseif key == "[" then
    renderer:setWindStrength(renderer.windStrength - 0.8)
  elseif key == "]" then
    renderer:setWindStrength(renderer.windStrength + 0.8)
  elseif key == "t" then
    local current, nextDetail = PolyTrees.getDetail(), detailSteps[1]
    for _, step in ipairs(detailSteps) do
      if step > current + 1e-6 then nextDetail = step; break end
    end
    PolyTrees.setDetail(nextDetail)
    rebuildTrees()
  elseif key == "c" then
    local styles = {rich = "classic", classic = "toon", toon = "rich"}
    PolyTrees.setColorStyle(styles[PolyTrees.getColorStyle()] or "rich")
  elseif key == "g" then
    themeIndex = themeIndex % #themeNames + 1
    activeTheme = themeNames[themeIndex] and PolyTrees.newTheme(themeNames[themeIndex]) or nil
    renderer:setTheme(activeTheme)
    rebuildTrees()
  elseif key == "b" then
    postIndex = postIndex % #postChains + 1
    post = postIndex > 1 and PolyTrees.newPost(postChains[postIndex]) or nil
  elseif key == "o" then
    renderer:setSurface(renderer:getSurface() == "plain" and "facets" or "plain")
  elseif key == "v" then
    seedSubject = seedSubject % #seedSubjects + 1
    refreshSeeds()
    setPage(seedsPage)
  elseif key == "," or key == "." then
    lightAngle = (lightAngle + (key == "." and 22.5 or -22.5)) % 360
    applyLight()
  elseif key == "-" or key == "=" then
    lightHeight = math.max(-0.4, math.min(2, lightHeight + (key == "=" and 0.2 or -0.2)))
    applyLight()
  end
end

function love.update(dt)
  renderer:update(dt)
  if captureQueued then
    captureFrames = captureFrames + 1
    if captureFrames >= 120 then love.event.quit() end
  end
end

local function drawHeader(width)
  love.graphics.setColor(0.105, 0.13, 0.12, 1)
  love.graphics.setFont(titleFont)
  love.graphics.print("LOW-POLY NATURE KIT", 34, 25)
  love.graphics.setFont(smallFont)
  love.graphics.setColor(0.30, 0.34, 0.31, 1)
  local rendererLabel = pixelMode and "PIXEL" or "VECTOR"
  local wind = renderer.windEnabled
    and string.format("WIND %.1f", renderer.windStrength) or "WIND OFF"
  love.graphics.print("LEFT / RIGHT or A / D pages  ·  SPACE regenerate  ·  P render  ·  W wind  ·  , . light  ·  - = light height  ·  V seeds  ·  C color  ·  O surface  ·  B post  ·  G theme  ·  T detail  ·  S screenshot", 36, 59)
  love.graphics.setColor(0.12, 0.38, 0.30, 1)
  local light = string.format("%s COLOR  ·  %s SURFACE  ·  %s POST  ·  %s THEME  ·  DETAIL %.2f  ·  %d TRIANGLES",
    PolyTrees.getColorStyle():upper(), renderer:getSurface():upper(), postChains[postIndex].label,
    (themeNames[themeIndex] or "no"):upper(), PolyTrees.getDetail(), pageTriangles)
  love.graphics.printf(rendererLabel .. "  ·  " .. wind .. "  ·  " .. light, 0, 31, width - 35, "right")
  pageRects={}
  local x=34
  for index,page in ipairs(pages) do
    local tabWidth=smallFont:getWidth(page.name)+28
    pageRects[index]={x=x,y=87,width=tabWidth,height=29}
    if index==currentPage then
      love.graphics.setColor(0.12,0.38,0.30,0.13)
      love.graphics.rectangle("fill",x,87,tabWidth,29,8,8)
    elseif index==hoveredPage then
      love.graphics.setColor(1,1,1,0.58)
      love.graphics.rectangle("fill",x,87,tabWidth,29,8,8)
    end
    love.graphics.setColor(0.16,0.31,0.26,index==currentPage and 1 or 0.58)
    love.graphics.printf(string.format("%d  %s",index,page.name),x,95,tabWidth,"center")
    x=x+tabWidth+5
  end
  love.graphics.setColor(0.17, 0.32, 0.27, 0.18)
  love.graphics.rectangle("fill", 34, 124, width - 68, 1)
end

-- The selected asset gets an outline in the gallery's green, the silhouette traced by the outline
-- post effect: the asset is drawn alone into a transparent canvas the size of the current target,
-- and the effect draws it back with its outline.
local selectionPost, selectionCanvas
local function drawSelected(tree, box, fitScale)
  local target = love.graphics.getCanvas()
  local width, height = love.graphics.getDimensions()
  if target then width, height = target:getDimensions() end
  if not selectionCanvas or selectionCanvas:getWidth() ~= width or selectionCanvas:getHeight() ~= height then
    selectionCanvas = love.graphics.newCanvas(width, height)
    selectionCanvas:setFilter("nearest", "nearest")
  end
  selectionPost = selectionPost or PolyTrees.newPost({{"outline", {outlineColor = {0.12, 0.44, 0.37, 1}}}})
  selectionPost:setValue("outlineWidth", pixelMode and 1 or 2)
  love.graphics.push("all")
  love.graphics.setCanvas(selectionCanvas)
  love.graphics.clear(0, 0, 0, 0)
  renderer:draw(tree, box.x, box.groundY, {scale = fitScale})
  love.graphics.pop()
  love.graphics.push("all")
  love.graphics.origin()
  selectionPost:apply(selectionCanvas, 0, 0)
  love.graphics.pop()
end

local function drawGallery()
  local visualHeights = {tree=145,bush=66,flower=104,rock=72,mineral=104}
  for index, tree in ipairs(trees) do
    local box = layout[index]
    local fitScale = math.min(1, box.height * 0.72 /
      ((visualHeights[tree.kind] or 145) * tree.scale))
    if hovered == index and selected ~= index then
      love.graphics.setColor(1, 1, 1, 0.3)
      love.graphics.rectangle("fill", box.left + 5, box.top + 4,
        box.width - 10, box.height - 8, 12, 12)
    end
    if selected == index then
      drawSelected(tree, box, fitScale)
    else
      renderer:draw(tree, box.x, box.groundY, {scale = fitScale})
    end
  end
end

local function drawInterface(width)
  drawHeader(width)
  for index, tree in ipairs(trees) do
    local box = layout[index]
    love.graphics.setFont(labelFont)
    if selected == index then
      love.graphics.setColor(0.12, 0.44, 0.37, 1)
      love.graphics.printf(string.format("%02d  %s  ·  seed %d", index, tree.name, tree.seed),
        box.left, box.top + box.height - 22, box.width, "center")
    else
      love.graphics.setColor(0.27, 0.30, 0.27, hovered == index and 0.95 or 0.58)
      love.graphics.printf(string.format("%02d  %s", index, tree.name),
        box.left, box.top + box.height - 22, box.width, "center")
    end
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
    -- Transparent under a post effect, so it can find the assets' silhouettes.
    if post then love.graphics.clear(0, 0, 0, 0) else love.graphics.clear(0.955, 0.948, 0.925, 1) end
    love.graphics.push()
    love.graphics.scale(1 / pixelScale)
    drawGallery()
    love.graphics.pop()
    love.graphics.setCanvas()
    love.graphics.setColor(1, 1, 1, 1)
    if post then
      post:apply(pixelCanvas, 0, 0, pixelScale, pixelScale)
    else
      love.graphics.draw(pixelCanvas, 0, 0, 0, pixelScale, pixelScale)
    end
    drawInterface(width)
  elseif post then
    calculateLayout(width, height)
    if not sceneCanvas or sceneCanvas:getWidth() ~= width or sceneCanvas:getHeight() ~= height then
      sceneCanvas = love.graphics.newCanvas(width, height)
    end
    love.graphics.setCanvas(sceneCanvas)
    love.graphics.clear(0, 0, 0, 0)
    drawGallery()
    love.graphics.setCanvas()
    post:apply(sceneCanvas, 0, 0)
    drawInterface(width)
  else
    drawScene(width, height)
  end

  if captureRequested and not captureQueued then
    captureQueued = true
    love.graphics.captureScreenshot(screenshotName())
  end
end
