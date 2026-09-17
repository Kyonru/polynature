-- `love trees --scene` runs the example scene in examples/scene.lua instead of the gallery, and
-- `love trees --test` runs the kit's checks in tests/ and quits.
for _, value in ipairs(arg or {}) do
  if value == "--scene" then
    require("examples.scene")
    return
  end
  if value == "--test" then
    require("tests")()
    return
  end
end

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
    local style=({"mound","spreading","upright"})[(index-1)%3+1]
    local berries={{0.80,0.14,0.20,1},{0.30,0.26,0.62,1},{0.96,0.62,0.12,1}}
    result[index]={kind="bush",name=style:gsub("^%l",string.upper).." "..index,
      color=colors[(index+1)%#colors+1],width=58+(index*13)%40,
      height=29+(index*7)%27,lobes=1+(index-1)%5,sectors=6+index%7,
      stemWidth=1.2+(index%5)*0.45,shadow=index%8~=0,
      stemColor={0.27,0.20,0.10,1},style=style,
      berries=index%4==0 and 9 or 0,berryColor=berries[(index/4-1)%3+1]}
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
      sectors=6+index%7,mergeChance=({0,0.12,0.24,0.42})[(index-1)%4+1],
      moss=({0,0.2,0.4,0.6})[(index-1)%4+1],rubble=(index-1)%4}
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

local function undergrowthPresets()
  return {
    {kind="grass",name="Meadow grass",fixedScale=1.8},
    {kind="grass",name="Tall grass",blades=12,height=44,width=30,color={0.46,0.62,0.22,1},fixedScale=1.6},
    {kind="grass",name="Dry grass",blades=8,color={0.72,0.64,0.34,1},fixedScale=1.8},
    {kind="grass",name="Reeds",blades=6,height=56,width=22,color={0.40,0.52,0.24,1},fixedScale=1.5},
    {kind="fern",name="Fern",fixedScale=1.3},
    {kind="fern",name="Lady fern",fronds=9,width=76,height=48,color={0.34,0.58,0.22,1},fixedScale=1.2},
    {kind="fern",name="Small fern",fronds=5,width=44,height=30,fixedScale=1.6},
    {kind="fern",name="Dark fern",fronds=8,color={0.18,0.40,0.20,1},fixedScale=1.3},
    {kind="mushroom",name="Fly agaric",fixedScale=1.8},
    {kind="mushroom",name="Cluster",caps=3,color={0.66,0.46,0.28,1},spots=false,style="flat",fixedScale=1.7},
    {kind="mushroom",name="Cone caps",caps=2,style="cone",color={0.52,0.40,0.30,1},spots=false,fixedScale=1.8},
    {kind="mushroom",name="Violet",caps=4,color={0.52,0.34,0.66,1},fixedScale=1.6},
    {kind="log",name="Log",fixedScale=1.3},
    {kind="log",name="Bare log",moss=false,width=110,fixedScale=1.1},
    {kind="log",name="Mossy log",moss=0.8,width=110,fixedScale=1.1},
    {kind="log",name="Stump",style="stump",fixedScale=1.5},
    {kind="log",name="Birch stump",style="stump",color={0.85,0.83,0.77,1},moss=0,fixedScale=1.5},
    {kind="cactus",name="Saguaro"},
    {kind="cactus",name="Tall saguaro",arms=3,height=92,bloom=false},
    {kind="cactus",name="Barrel",style="barrel",fixedScale=1.5},
    {kind="cactus",name="Prickly pear",style="prickly",arms=2,fixedScale=1.3},
    {kind="groundcover",name="Clover",style="clover",fixedScale=1.6},
    {kind="groundcover",name="Moss",style="moss",color={0.30,0.50,0.20,1},fixedScale=1.6},
    {kind="groundcover",name="Pebbles",style="pebbles",color={0.46,0.46,0.44,1},fixedScale=1.6},
    {kind="groundcover",name="Fallen leaves",style="leaves",
      palette={{0.86,0.40,0.10,1},{0.93,0.64,0.14,1},{0.70,0.20,0.12,1}},fixedScale=1.6},
  }
end

-- One tree of each of six species at four ages, the same seed along each row.
local function growthPresets()
  local result={}
  for row,species in ipairs({"oak","maple","birch","willow","pine","acacia"}) do
    for column,growth in ipairs({0.15,0.4,0.7,1}) do
      result[#result+1]={kind="tree",species=species,growth=growth,seed=3100+row*211,fixedScale=0.9,
        name=species:gsub("^%l",string.upper).." "..math.floor(growth*100+0.5).."%"}
    end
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
  {name="Undergrowth",presets=undergrowthPresets()},
  {name="Growth",presets=growthPresets()},
  {name="Scenes",scenes=true,presets={}},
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
local pageAssets = 0
local triangleCounts = {}
-- The Scenes page scatters every biome over an area this wide and deep (a band of ground from the
-- side, a patch of land from above), then fits it into its card.
local scenes = {}
local sceneWidth, sceneDepth, sceneTopDepth = 1100, 70, 260
local selected = nil
local hovered = nil
local layout = {}
local titleFont, labelFont, smallFont, tinyFont
local captureRequested = os.getenv("TREES_CAPTURE") ~= nil
-- TREES_SELECT selects an asset by its number on the page, for captures.
local selectOnStart = tonumber(os.getenv("TREES_SELECT") or "")
-- TREES_DETAIL starts at another detail, for captures; T cycles it.
if os.getenv("TREES_DETAIL") then PolyTrees.setDetail(tonumber(os.getenv("TREES_DETAIL"))) end
local detailSteps = {0.25, 0.5, 1, 1.5, 2}
-- What an asset is made of, as against how it is drawn. `parts` reaches every kind the nature
-- builders make, and a style can only be set where a page shows one kind that has styles; on other
-- pages these two stay out of the toolbar. The lists are the kit's own, kept here so the gallery
-- can name them.
local partsSteps = {0.5, 0.75, 1, 1.5, 2}
local partsIndex = 3
local styleLists = {
  bush = {"mound", "spreading", "upright"},
  flower = {"daisy", "star", "lotus", "tulip", "spike", "puff", "mixed"},
  mineral = {"mixed", "pointed", "prism", "diamond"},
  mushroom = {"round", "flat", "cone"},
  log = {"log", "stump"},
  cactus = {"saguaro", "barrel", "prickly"},
  groundcover = {"clover", "moss", "pebbles", "leaves"},
}
local styleIndex = 1
-- TREES_PARTS and TREES_STYLE set these from outside for captures, as the other settings have.
local wantedParts = tonumber(os.getenv("TREES_PARTS") or "")
if wantedParts then
  for index, amount in ipairs(partsSteps) do
    if math.abs(amount - wantedParts) < 1e-6 then partsIndex = index end
  end
end
local wantedStyle = os.getenv("TREES_STYLE")
-- The style a page's assets are built with: whichever was asked for from outside while it still
-- stands, then whatever the toolbar is set to, and nothing at all when it is left as the preset had
-- it. A style named for one kind means nothing to another, so it is looked up in the kind's own.
local function chosenStyle(kind)
  local styles = styleLists[kind]
  if not styles then return nil end
  if wantedStyle then
    for _, name in ipairs(styles) do
      if name == wantedStyle then return name end
    end
  end
  if styleIndex > 1 then return styles[math.min(styleIndex, #styles + 1) - 1] end
  return nil
end
-- The settings a selected asset offers: what shapes it, rather than what colours it, since stepping
-- through values is a poor way to choose a colour. Changes are kept per page and per card, so
-- stepping away to another page and back finds them as they were left.
local panelWidth = 252
local panelRects = {}
local tweaks = {}
-- Declared here and written further down, beside the drawing it belongs with: the mouse handler
-- comes before that in the file and would otherwise be reaching for a name that is not yet in scope.
local stepField, resetCard, exportSelected
-- What each card was actually built from, kept so that one can be written out exactly as it stands.
local builtOptions = {}
local function enumField(key, label, values) return {key = key, label = label, values = values} end
local function numberField(key, label, low, high, step)
  return {key = key, label = label, low = low, high = high, step = step or 1}
end
local function boolField(key, label) return {key = key, label = label, values = {false, true}} end
local fields = {
  bush = {enumField("style", "Style", styleLists.bush), numberField("lobes", "Lobes", 1, 7),
    numberField("berries", "Berries", 0, 12, 3), numberField("sectors", "Sectors", 5, 12),
    numberField("width", "Width", 40, 100, 10), numberField("height", "Height", 20, 60, 10)},
  flower = {enumField("style", "Style", styleLists.flower), numberField("flowers", "Blooms", 1, 5),
    numberField("petals", "Petals", 4, 12), numberField("leaves", "Leaves", 0, 6),
    numberField("spread", "Spread", 20, 60, 8)},
  rock = {numberField("pieces", "Stones", 1, 7), numberField("sectors", "Sectors", 5, 12),
    numberField("mergeChance", "Merge", 0, 0.6, 0.15), numberField("moss", "Moss", 0, 1, 0.25),
    numberField("rubble", "Rubble", 0, 8, 2)},
  mineral = {enumField("style", "Style", styleLists.mineral), numberField("crystals", "Crystals", 1, 7),
    numberField("moss", "Moss", 0, 1, 0.25), numberField("rubble", "Rubble", 0, 6, 2),
    boolField("baseVisible", "Host rock"), numberField("baseHeight", "Host height", 0.05, 0.35, 0.05)},
  grass = {numberField("blades", "Blades", 3, 18, 3), numberField("width", "Width", 20, 60, 10),
    numberField("height", "Height", 16, 52, 8)},
  fern = {numberField("fronds", "Fronds", 3, 12), numberField("width", "Width", 40, 90, 10)},
  mushroom = {enumField("style", "Style", styleLists.mushroom), numberField("caps", "Caps", 1, 5),
    boolField("spots", "Spots")},
  log = {enumField("style", "Style", styleLists.log), numberField("moss", "Moss", 0, 1, 0.25),
    numberField("width", "Length", 50, 130, 20)},
  cactus = {enumField("style", "Style", styleLists.cactus), numberField("arms", "Arms", 0, 4),
    boolField("bloom", "Bloom")},
  groundcover = {enumField("style", "Style", styleLists.groundcover),
    numberField("count", "Spots", 4, 24, 4)},
}
local function selectedKind()
  local preset = selected and (pages[currentPage].presets or {})[selected]
  return preset and (preset.kind or "tree") or nil
end
local function panelFields()
  return fields[selectedKind() or ""]
end
local function panelShown()
  return selected ~= nil and not pages[currentPage].scenes
end
local function tweaksFor(index)
  tweaks[currentPage] = tweaks[currentPage] or {}
  tweaks[currentPage][index] = tweaks[currentPage][index] or {}
  return tweaks[currentPage][index]
end

local function pageParts()
  for _, preset in ipairs(pages[currentPage].presets or {}) do
    if (preset.kind or "tree") ~= "tree" then return true end
  end
  return false
end
-- The one kind a page's style control would speak for, or nothing where a page mixes kinds or
-- shows one without styles.
local function pageStyleKind()
  local found
  for _, preset in ipairs(pages[currentPage].presets or {}) do
    local kind = preset.kind or "tree"
    if not styleLists[kind] then return nil end
    if found and found ~= kind then return nil end
    found = kind
  end
  return found
end
-- Post effect chains B cycles through; TREES_POST picks one by its label, for captures.
local postChains = {
  {label = "NONE"}, {label = "OUTLINE", "outline"}, {label = "PAINT", "paint"},
  {label = "PAINT+OUTLINE", "paint", "outline"},
  {label = "DITHER", "dither"}, {label = "DITHER+OUTLINE", "dither", "outline"},
  {label = "POSTERIZE", "posterize"},
}
local postIndex = 1
-- Seasons N steps through, the last cycling through the year; TREES_SEASON picks one by name and
-- TREES_SNOW sets the snow, for captures.
local seasons = {
  {name = "Summer", value = 0.25}, {name = "Autumn", value = 0.5}, {name = "Late autumn", value = 0.64},
  {name = "Winter", value = 0.8}, {name = "Spring", value = 0.02}, {name = "Cycle", value = 0.25, cycle = true},
}
local seasonIndex = 1
local snowSteps = {0, 0.35, 0.7, 1}
local snowIndex = 1
-- Times of day Y steps through, the last running through the day; TREES_TIME picks one by name.
local times = {
  {name = "Off"}, {name = "Dawn", value = 0.23}, {name = "Sunrise", value = 0.28}, {name = "Noon", value = 0.5},
  {name = "Sunset", value = 0.72}, {name = "Dusk", value = 0.8}, {name = "Night", value = 0.0},
  {name = "Cycle", value = 0.3, cycle = true},
}
local timeIndex = 1
-- Occlusion U steps through; TREES_OCCLUSION sets it, for captures.
local occlusionSteps = {{name = "Off", value = 0}, {name = "Soft", value = 0.5}, {name = "Strong", value = 1}}
local occlusionIndex = 1
-- A short message in the footer, such as where an exported sheet was saved.
local notice, noticeTime = nil, 0
-- H cycles shadows: none, each asset's soft ground shadow, or cast shadows laid out from the light.
-- TREES_SHADOWS=soft or cast starts with one, for captures.
local shadowModes = {"none", "soft", "cast"}
local shadowIndex = 1
for index, mode in ipairs(shadowModes) do
  if mode == os.getenv("TREES_SHADOWS") then shadowIndex = index end
end
local function shadowMode()
  return shadowModes[shadowIndex]
end
-- F switches between side view and top view; TREES_VIEW=top starts from above, for captures.
local topView = os.getenv("TREES_VIEW") == "top"
-- Themes G cycles through; TREES_THEME starts with one, for captures.
local themeNames = {false, "spring", "autumn", "night", "desert"}
local themeIndex = 1
local activeTheme
local post
local sceneCanvas
local captureQueued = false
local captureFrames = 0
-- TREES_PIXEL draws in pixels, and may say how coarsely: TREES_PIXEL=4 draws at a quarter of the
-- size and scales it back up.
local pixelScales = {2, 3, 4, 6}
local pixelMode = os.getenv("TREES_PIXEL") ~= nil
local pixelScale = tonumber(os.getenv("TREES_PIXEL") or "") or 3
local pixelCanvas
local renderer

local function screenshotName()
  -- Page names can hold spaces and colons ("Seeds: Oak"), which are not valid in a filename.
  return "polytrees-" .. pages[currentPage].name:lower():gsub("[^%w]+", "-")
    .. "-" .. os.date("%Y%m%d-%H%M%S") .. ".png"
end

local function rebuildTrees()
  trees, scenes, builtOptions = {}, {}, {}
  if pages[currentPage].scenes then
    pageTriangles, pageAssets = 0, 0
    for index, biome in ipairs(PolyTrees.biomes) do
      local scene = PolyTrees.scatter({
        -- Inset from the card's edges, so crowns and shadows near the border stay inside it.
        biome = biome, seed = 4099 + index * 131 + seedOffset, x = 60, width = sceneWidth - 120,
        y = topView and 45 or 0, height = topView and sceneTopDepth - 90 or sceneDepth,
        view = topView and "top" or nil, theme = activeTheme,
        -- Stone, wood and cacti share meshes; plants stay apart so the pointer still pushes them.
        batch = "static",
      })
      scenes[index] = scene
      for _, entry in ipairs(scene.entries) do pageTriangles = pageTriangles + entry.asset:triangleCount() end
      pageAssets = pageAssets + #scene.entries
    end
    return
  end
  local presets=pages[currentPage].presets
  for index, preset in ipairs(presets) do
    local kind=preset.kind or "tree"
    if kind=="tree" and preset.species then
      trees[index] = PolyTrees.new({
        seed = (preset.seed or 1709 + index * 103) + seedOffset, name = preset.name, species = preset.species,
        scale = preset.fixedScale or 0.88 + (index % 4) * 0.035, theme = activeTheme,
        view = topView and "top" or nil, growth = preset.growth,
      })
    elseif kind=="tree" then
      trees[index] = PolyTrees.new({
      seed = 1709 + index * 103 + seedOffset,
      name = preset.name,
      -- Under a theme the preset's own colours step aside, so the theme shows.
      color = not activeTheme and preset.color or nil,
      theme = activeTheme,
      view = topView and "top" or nil,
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
      options.view = topView and "top" or nil
      if activeTheme then
        options.theme = activeTheme
        for _, key in ipairs({"color", "stemColor", "centerColor", "baseColor", "palette"}) do options[key] = nil end
      end
      options.scale = preset.fixedScale or kind == "flower"
        and (1.10 + (index % 3) * 0.035)
        or (0.92 + (index % 3) * 0.04)
      -- The toolbar's own settings stand in front of whatever the preset asked for.
      if partsSteps[partsIndex] ~= 1 then options.parts = partsSteps[partsIndex] end
      local style = chosenStyle(kind)
      if style then
        options.style = style
        -- A card is named after its style, so the name follows it rather than contradicting it.
        options.name = style:gsub("^%l", string.upper) .. " " .. index
      end
      -- Whatever the settings panel has changed about this card stands in front of all of it.
      for key, value in pairs((tweaks[currentPage] or {})[index] or {}) do options[key] = value end
      builtOptions[index] = options
      local constructors = {
        bush=PolyTrees.newBush, flower=PolyTrees.newFlower,
        rock=PolyTrees.newRock, mineral=PolyTrees.newMineral,
        grass=PolyTrees.newGrass, fern=PolyTrees.newFern, mushroom=PolyTrees.newMushroom,
        log=PolyTrees.newLog, cactus=PolyTrees.newCactus, groundcover=PolyTrees.newGroundCover,
      }
      trees[index] = constructors[kind](options)
    end
  end
  pageTriangles, triangleCounts = 0, {}
  for index, object in ipairs(trees) do
    triangleCounts[index] = object:triangleCount()
    pageTriangles = pageTriangles + triangleCounts[index]
  end
  pageAssets = #trees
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
  tinyFont = love.graphics.newFont(10)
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
  for index, time in ipairs(times) do
    if time.name:lower() == (os.getenv("TREES_TIME") or ""):lower() then
      timeIndex = index
      renderer:setTimeOfDay(time.value)
    end
  end
  for index, step in ipairs(occlusionSteps) do
    if step.name:lower() == (os.getenv("TREES_OCCLUSION") or ""):lower() then
      occlusionIndex = index
      renderer:setOcclusion(step.value)
    end
  end
  for index, season in ipairs(seasons) do
    if season.name:lower() == (os.getenv("TREES_SEASON") or ""):lower() then
      seasonIndex = index
      renderer:setSeason(season.value)
    end
  end
  if os.getenv("TREES_SNOW") then
    -- The nearest of the snow steps, so the toolbar shows what is drawn.
    local amount = tonumber(os.getenv("TREES_SNOW")) or 0
    for index, step in ipairs(snowSteps) do
      if math.abs(step - amount) < math.abs(snowSteps[snowIndex] - amount) then snowIndex = index end
    end
    renderer:setSnow(snowSteps[snowIndex])
  end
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

-- The toolbar: every setting as a button showing its value. A click steps it forward and a
-- right-click back; `key` (and `back`, for a setting with one) does the same from the keyboard.
local function stepIndex(index, count, direction)
  return (index - 1 + direction) % count + 1
end

local function titleCase(text)
  return (text:lower():gsub("^%l", string.upper))
end

local colorStyles = {"rich", "classic", "toon"}
local surfaces = {"plain", "facets"}

local controls = {
  {key = "f", label = "View", value = function() return topView and "Top" or "Side" end,
    step = function() topView = not topView; rebuildTrees() end},
  -- One button for both, since how coarse the pixels are is only a question once there are pixels:
  -- vector, then each pixel size in turn, and round again.
  {key = "p", label = "Render", value = function()
    return pixelMode and string.format("Pixel %d×", pixelScale) or "Vector"
  end, step = function(direction)
    local at = 0
    if pixelMode then
      at = 1
      for index, scale in ipairs(pixelScales) do
        if scale == pixelScale then at = index end
      end
    end
    local wanted = (at + direction) % (#pixelScales + 1)
    pixelMode = wanted > 0
    if pixelMode then pixelScale = pixelScales[wanted] end
    renderer:setPixelMode(pixelMode)
    renderer:setPixelGrid(pixelScale)
  end},
  {key = "w", label = "Wind", hint = "W [ ]", value = function()
    return renderer.windEnabled and string.format("%.1f", renderer.windStrength) or "Off"
  end, step = function() renderer:toggleWind() end},
  {key = "h", label = "Shadows", value = function() return titleCase(shadowMode()) end,
    step = function(direction) shadowIndex = stepIndex(shadowIndex, #shadowModes, direction) end},
  -- Keys only (`,` and `.`), to keep the toolbar to one row; the time of day moves the light too.
  {key = ".", back = ",", label = "Light", hint = ", .", hidden = true, value = function()
    return string.format("%d°", math.floor(lightAngle + 0.5) % 360)
  end, step = function(direction)
    -- Turning the light by hand takes over from the time of day.
    if timeIndex ~= 1 then timeIndex = 1; renderer:setTimeOfDay(nil) end
    lightAngle = (lightAngle + 22.5 * direction) % 360
    applyLight()
  end},
  {key = "y", label = "Time", value = function() return times[timeIndex].name end,
    step = function(direction)
      timeIndex = stepIndex(timeIndex, #times, direction)
      renderer:setTimeOfDay(times[timeIndex].value)
      if not times[timeIndex].value then applyLight() end
    end},
  {key = "u", label = "Occlusion", value = function() return occlusionSteps[occlusionIndex].name end,
    step = function(direction)
      occlusionIndex = stepIndex(occlusionIndex, #occlusionSteps, direction)
      renderer:setOcclusion(occlusionSteps[occlusionIndex].value)
    end},
  {key = "c", label = "Color", value = function() return titleCase(PolyTrees.getColorStyle()) end,
    step = function(direction)
      local current = 1
      for index, name in ipairs(colorStyles) do
        if name == PolyTrees.getColorStyle() then current = index end
      end
      PolyTrees.setColorStyle(colorStyles[stepIndex(current, #colorStyles, direction)])
    end},
  {key = "o", label = "Surface", value = function() return titleCase(renderer:getSurface()) end,
    step = function(direction)
      local current = renderer:getSurface() == "facets" and 2 or 1
      renderer:setSurface(surfaces[stepIndex(current, #surfaces, direction)])
    end},
  {key = "b", label = "Post", value = function() return titleCase(postChains[postIndex].label) end,
    step = function(direction)
      postIndex = stepIndex(postIndex, #postChains, direction)
      post = postIndex > 1 and PolyTrees.newPost(postChains[postIndex]) or nil
    end},
  {key = "g", label = "Theme", value = function() return titleCase(themeNames[themeIndex] or "none") end,
    step = function(direction)
      themeIndex = stepIndex(themeIndex, #themeNames, direction)
      activeTheme = themeNames[themeIndex] and PolyTrees.newTheme(themeNames[themeIndex]) or nil
      renderer:setTheme(activeTheme)
      rebuildTrees()
    end},
  {key = "t", label = "Detail", value = function() return string.format("%g", PolyTrees.getDetail()) end,
    step = function(direction)
      local current = PolyTrees.getDetail()
      local chosen = direction > 0 and detailSteps[1] or detailSteps[#detailSteps]
      if direction > 0 then
        for _, detail in ipairs(detailSteps) do
          if detail > current + 1e-6 then chosen = detail; break end
        end
      else
        for index = #detailSteps, 1, -1 do
          if detailSteps[index] < current - 1e-6 then chosen = detailSteps[index]; break end
        end
      end
      PolyTrees.setDetail(chosen)
      rebuildTrees()
    end},
  {key = "n", label = "Season", value = function() return seasons[seasonIndex].name end,
    step = function(direction)
      seasonIndex = stepIndex(seasonIndex, #seasons, direction)
      renderer:setSeason(seasons[seasonIndex].value)
    end},
  {key = "k", label = "Snow", value = function()
    return snowSteps[snowIndex] == 0 and "None" or string.format("%d%%", snowSteps[snowIndex] * 100)
  end, step = function(direction)
    snowIndex = stepIndex(snowIndex, #snowSteps, direction)
    renderer:setSnow(snowSteps[snowIndex])
  end},
  {key = "j", label = "Parts", when = pageParts, value = function()
    return partsSteps[partsIndex] == 1 and "As set" or string.format("%g×", partsSteps[partsIndex])
  end, step = function(direction)
    partsIndex = stepIndex(partsIndex, #partsSteps, direction)
    rebuildTrees()
  end},
  {key = "l", label = "Style", when = function() return pageStyleKind() ~= nil end, value = function()
    local style = chosenStyle(pageStyleKind())
    return style and titleCase(style) or "As set"
  end, step = function(direction)
    local styles = styleLists[pageStyleKind() or ""]
    if not styles then return end
    -- Turning it by hand takes over from whatever was asked for from outside.
    wantedStyle = nil
    styleIndex = stepIndex(math.min(styleIndex, #styles + 1), #styles + 1, direction)
    rebuildTrees()
  end},
  {key = "e", label = "Export sheet", action = true, step = function()
    if #trees == 0 then
      notice, noticeTime = "This page has no assets to export", 4
      return
    end
    local sheet = PolyTrees.newSheet({assets = trees, renderer = renderer, padding = 6})
    local name = "polytrees-" .. pages[currentPage].name:lower():gsub("[^%w]+", "-") .. "-sheet"
    sheet:save(name .. ".png")
    love.filesystem.write(name .. ".json", sheet:describe())
    notice, noticeTime = "Saved " .. name .. ".png and .json to " .. love.filesystem.getSaveDirectory(), 6
  end},
  {key = "space", label = "Regenerate", hint = "Space", action = true,
    step = function() seedOffset = seedOffset + 10000; rebuildTrees() end},
  {key = "s", label = "Screenshot", action = true,
    step = function() love.graphics.captureScreenshot(screenshotName()) end},
}

-- Places the toolbar buttons and page tabs, wrapping them onto more rows in a narrow window, and
-- returns where the header ends.
local headerRects = {controls = {}, bottom = 0}
-- A control that has nothing to do with the page it is on is left out of the toolbar altogether.
local function shown(control)
  return not control.when or control.when()
end

local function layoutHeader(width)
  local left, right = 34, width - 34
  -- Laid out afresh each time: a control left out of this page must not keep the place it held on
  -- the last one, or the rectangle it left behind would go on taking clicks.
  headerRects.controls = {}
  -- Actions sit on the title row, from the right; settings fill the toolbar below.
  local actionsRight = right
  for index = #controls, 1, -1 do
    local control = controls[index]
    if control.action and shown(control) then
      local hint = control.hint or control.key:upper()
      local buttonWidth = labelFont:getWidth(control.label) + tinyFont:getWidth(hint) + 38
      actionsRight = actionsRight - buttonWidth
      headerRects.controls[index] = {x = actionsRight, y = 18, width = buttonWidth, height = 32, hint = hint}
      actionsRight = actionsRight - 6
    end
  end
  local x, y = left, 64
  for index, control in ipairs(controls) do
    if not control.action and not control.hidden and shown(control) then
      local hint = control.hint or control.key:upper()
      -- Room enough that a label and its key do not touch, and close enough that a page showing
      -- every setting it has still keeps the toolbar to one row. The space between buttons pays for
      -- it, being the easier of the two to give up.
      local buttonWidth = math.max(68, tinyFont:getWidth(control.label:upper()) + tinyFont:getWidth(hint) + 30,
        labelFont:getWidth(control.value()) + 20)
      if x + buttonWidth > right and x > left then x, y = left, y + 44 end
      headerRects.controls[index] = {x = x, y = y, width = buttonWidth, height = 38, hint = hint}
      x = x + buttonWidth + 3
    end
  end
  x, y = left, y + 38 + 14
  headerRects.tabsY = y
  pageRects = {}
  -- Tabs wrap before the page's asset and triangle counts, printed at the right of their row.
  local tabsRight = right - smallFont:getWidth(string.format("%d assets  ·  %d,000 triangles", pageAssets,
    math.floor(pageTriangles / 1000))) - 24
  for index, page in ipairs(pages) do
    local tabWidth = smallFont:getWidth(index .. "  " .. page.name) + 26
    if x + tabWidth > tabsRight and x > left then x, y = left, y + 34 end
    pageRects[index] = {x = x, y = y, width = tabWidth, height = 28}
    x = x + tabWidth + 4
  end
  headerRects.bottom = y + 28 + 10
  return headerRects.bottom
end

local function calculateLayout(width, height)
  local marginX = math.max(28, width * 0.035)
  -- The cards give up the room the settings panel takes, rather than sitting under it.
  local room = width - (panelShown() and panelWidth + 16 or 0)
  local top = layoutHeader(width) + 8
  local bottom = 44
  local columns = 6
  local rows = math.max(4, math.ceil(#trees / columns))
  local cellWidth = (room - marginX * 2) / columns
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

local function inside(rect, x, y)
  return rect and x >= rect.x and x < rect.x + rect.width and y >= rect.y and y < rect.y + rect.height
end
local hoveredControl = nil

function love.mousemoved(x, y)
  hoveredPage, hoveredControl = nil, nil
  for index, rect in ipairs(pageRects) do
    if inside(rect, x, y) then hoveredPage = index; break end
  end
  for index in ipairs(controls) do
    local rect = headerRects.controls[index]
    if inside(rect, x, y) then hoveredControl = index; break end
  end
  hovered = treeAt(x, y)
end

function love.mousepressed(x, y, button)
  for index in ipairs(controls) do
    local rect = headerRects.controls[index]
    if inside(rect, x, y) then
      if button == 1 or button == 2 then controls[index].step(button == 1 and 1 or -1) end
      return
    end
  end
  -- The settings panel takes its clicks before anything else, so a right-click on a row steps it
  -- back rather than setting off a burst underneath it.
  for _, rect in ipairs(panelRects) do
    if inside(rect, x, y) then
      if rect.reset then
        resetCard()
      elseif rect.export then
        exportSelected()
      elseif button == 1 or button == 2 then
        stepField(rect.field, button == 1 and 1 or -1)
      end
      return
    end
  end
  -- Right-clicking the gallery sets off a burst that throws plants back and lets them spring home.
  if button == 2 and not pages[currentPage].scenes then
    renderer:addImpulse({x = x, y = y, radius = 130, strength = 44})
    return
  end
  if button ~= 1 then return end
  for index, rect in ipairs(pageRects) do
    if inside(rect, x, y) then
      setPage(index)
      return
    end
  end
  -- Clicking the selected asset again, or empty space, clears the selection.
  local hit = treeAt(x, y)
  selected = hit ~= selected and hit or nil
end

function love.keypressed(key)
  if key == "escape" then love.event.quit() return end
  for _, control in ipairs(controls) do
    if shown(control) then
      if key == control.key then control.step(1) return end
      if key == control.back then control.step(-1) return end
    end
  end
  if key=="left" or key=="a" then
    setPage(currentPage-1)
  elseif key=="right" or key=="d" or key=="tab" then
    setPage(currentPage+1)
  elseif tonumber(key) and tonumber(key)>=1 and tonumber(key)<=#pages then
    setPage(tonumber(key))
  elseif key == "r" then
    seedOffset = seedOffset + 10000
    rebuildTrees()
  elseif key == "[" then
    renderer:setWindStrength(renderer.windStrength - 0.8)
  elseif key == "]" then
    renderer:setWindStrength(renderer.windStrength + 0.8)
  elseif key == "v" then
    seedSubject = seedSubject % #seedSubjects + 1
    refreshSeeds()
    setPage(seedsPage)
  elseif key == "-" or key == "=" then
    lightHeight = math.max(-0.4, math.min(2, lightHeight + (key == "=" and 0.2 or -0.2)))
    applyLight()
  end
end

function love.update(dt)
  renderer:update(dt)
  noticeTime = math.max(0, noticeTime - dt)
  if seasons[seasonIndex].cycle then renderer:setSeason(renderer:getSeason() + dt * 0.04) end
  if times[timeIndex].cycle then renderer:setTimeOfDay(renderer:getTimeOfDay() + dt * 0.03) end
  -- The backdrop takes on the sky's colour, softened so the interface stays readable.
  if renderer:getTimeOfDay() then
    local r, g, b = renderer:getSkyColor()
    love.graphics.setBackgroundColor(0.955 + (r - 0.955) * 0.45, 0.948 + (g - 0.948) * 0.45, 0.925 + (b - 0.925) * 0.45)
  else
    love.graphics.setBackgroundColor(0.955, 0.948, 0.925)
  end
  -- The pointer pushes plants aside as it passes over them (the Scenes page maps it into each scene).
  local mouseX, mouseY = love.mouse.getPosition()
  renderer:setPushers({{x = mouseX, y = mouseY, radius = 70, strength = 16}})
  if captureQueued then
    captureFrames = captureFrames + 1
    if captureFrames >= 120 then love.event.quit() end
  end
end

local ink, accent, muted = {0.105, 0.13, 0.12}, {0.12, 0.38, 0.30}, {0.40, 0.44, 0.41}

local function withThousands(number)
  local text, count = tostring(math.floor(number)), 1
  while count > 0 do text, count = text:gsub("^(%d+)(%d%d%d)", "%1,%2") end
  return text
end

-- A key hint in a small outlined cap, right-aligned at `right`.
local function drawKeyCap(text, right, y)
  love.graphics.setFont(tinyFont)
  local capWidth = tinyFont:getWidth(text) + 8
  love.graphics.setColor(muted[1], muted[2], muted[3], 0.4)
  love.graphics.rectangle("line", right - capWidth + 0.5, y + 0.5, capWidth - 1, 14, 3, 3)
  love.graphics.setColor(muted[1], muted[2], muted[3], 0.9)
  love.graphics.printf(text, right - capWidth, y + 1, capWidth, "center")
end

local function drawHeader(width)
  love.graphics.setColor(ink)
  love.graphics.setFont(titleFont)
  love.graphics.print("Low-Poly Nature Kit", 34, 20)
  love.graphics.setFont(smallFont)
  love.graphics.setColor(muted)
  love.graphics.printf(string.format("%d assets  ·  %s triangles", pageAssets, withThousands(pageTriangles)),
    0, headerRects.tabsY + 7, width - 34, "right")

  love.graphics.setLineWidth(1)
  for index, control in ipairs(controls) do
    local rect = headerRects.controls[index]
    if rect then
    local hot = hoveredControl == index
    love.graphics.setColor(1, 1, 1, hot and 0.95 or 0.6)
    love.graphics.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 9, 9)
    love.graphics.setColor(ink[1], ink[2], ink[3], hot and 0.24 or 0.1)
    love.graphics.rectangle("line", rect.x + 0.5, rect.y + 0.5, rect.width - 1, rect.height - 1, 9, 9)
    if control.action then
      love.graphics.setFont(labelFont)
      love.graphics.setColor(accent)
      love.graphics.print(control.label, rect.x + 12, rect.y + math.floor((rect.height - labelFont:getHeight()) / 2))
      drawKeyCap(rect.hint, rect.x + rect.width - 9, rect.y + math.floor((rect.height - 14) / 2))
    else
      love.graphics.setFont(tinyFont)
      love.graphics.setColor(muted)
      love.graphics.print(control.label:upper(), rect.x + 11, rect.y + 5)
      love.graphics.setFont(labelFont)
      love.graphics.setColor(accent)
      love.graphics.print(control.value(), rect.x + 11, rect.y + 18)
      drawKeyCap(rect.hint, rect.x + rect.width - 7, rect.y + 5)
    end
    end
  end

  love.graphics.setFont(smallFont)
  for index, page in ipairs(pages) do
    local rect = pageRects[index]
    if index == currentPage then
      love.graphics.setColor(accent)
      love.graphics.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 8, 8)
      love.graphics.setColor(1, 1, 1, 1)
    else
      if index == hoveredPage then
        love.graphics.setColor(1, 1, 1, 0.75)
        love.graphics.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 8, 8)
      end
      love.graphics.setColor(ink[1], ink[2], ink[3], index == hoveredPage and 0.9 or 0.6)
    end
    love.graphics.printf(index .. "  " .. page.name, rect.x, rect.y + 7, rect.width, "center")
  end
  love.graphics.setColor(ink[1], ink[2], ink[3], 0.1)
  love.graphics.rectangle("fill", 34, headerRects.bottom, width - 68, 1)
end

-- The selected asset gets an outline in the gallery's green, the silhouette traced by the outline
-- post effect: the asset is drawn alone into a transparent canvas the size of the current target,
-- and the effect draws it back with its outline.
local selectionPost, selectionCanvas
-- Where an asset stands in its cell: on the ground line from the side, in the middle from above.
local function anchorY(box)
  return topView and box.top + box.height * 0.46 or box.groundY
end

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
  renderer:draw(tree, box.x, anchorY(box), {scale = fitScale, shadow = shadowMode() == "soft"})
  love.graphics.pop()
  love.graphics.push("all")
  love.graphics.origin()
  selectionPost:apply(selectionCanvas, 0, 0)
  love.graphics.pop()
end

-- Cards for the Scenes page: two columns, as many rows as the biomes need.
local function sceneBoxes()
  local width, height = love.graphics.getDimensions()
  local left, top, bottom, gap = 34, headerRects.bottom + 12, height - 44, 14
  local columns = 2
  local rows = math.max(1, math.ceil(#scenes / columns))
  local cellWidth = (width - left * 2 - gap * (columns - 1)) / columns
  local cellHeight = (bottom - top - gap * (rows - 1)) / rows
  local boxes = {}
  for index = 1, #scenes do
    local column, row = (index - 1) % columns, math.floor((index - 1) / columns)
    boxes[index] = {x = left + column * (cellWidth + gap), y = top + row * (cellHeight + gap),
      width = cellWidth, height = cellHeight}
  end
  return boxes
end

local function drawScenes()
  local mouseX, mouseY = love.mouse.getPosition()
  for index, box in ipairs(sceneBoxes()) do
    local scale = box.width / sceneWidth
    local originY = topView and box.y + math.max(0, box.height - 24 - sceneTopDepth * scale) * 0.5
      or box.y + box.height - 26 - sceneDepth * scale
    love.graphics.push()
    love.graphics.translate(box.x, originY)
    love.graphics.scale(scale)
    -- The pointer, in this scene's own coordinates.
    renderer:setPushers({{x = (mouseX - box.x) / scale, y = (mouseY - originY) / scale,
      radius = 70 / scale, strength = 16 / scale}})
    renderer:drawScene(scenes[index], {shadows = shadowMode()})
    love.graphics.pop()
  end
end

local function drawGallery()
  if pages[currentPage].scenes then
    drawScenes()
    return
  end
  local visualHeights = {tree=145,bush=66,flower=104,rock=72,mineral=104,
    grass=60,fern=66,mushroom=55,log=45,cactus=110,groundcover=40}
  local function fitScale(tree, box)
    if topView then
      local left, top, right, bottom = tree:bounds()
      return math.min(1, box.width * 0.7 / math.max(1, right - left), box.height * 0.62 / math.max(1, bottom - top))
    end
    return math.min(1, box.height * 0.72 / ((visualHeights[tree.kind] or 145) * tree.scale))
  end
  if shadowMode() == "cast" then
    renderer:beginShadows()
    for index, tree in ipairs(trees) do
      local box = layout[index]
      renderer:drawShadow(tree, box.x, anchorY(box), {scale = fitScale(tree, box)})
    end
    renderer:endShadows()
  end
  for index, tree in ipairs(trees) do
    local box = layout[index]
    if selected == index then
      drawSelected(tree, box, fitScale(tree, box))
    else
      renderer:draw(tree, box.x, anchorY(box), {scale = fitScale(tree, box), shadow = shadowMode() == "soft"})
    end
  end
end

-- Cards behind the hovered and selected assets, drawn straight to the screen so post effects and
-- pixel mode leave them alone.
local function drawCards()
  for _, box in ipairs(sceneBoxes()) do
    love.graphics.setColor(1, 1, 1, 0.32)
    love.graphics.rectangle("fill", box.x, box.y, box.width, box.height, 12, 12)
  end
  for index in ipairs(trees) do
    local box = layout[index]
    local x, y, w, h = box.left + 5, box.top + 4, box.width - 10, box.height - 8
    if selected == index then
      love.graphics.setColor(accent[1], accent[2], accent[3], 0.07)
      love.graphics.rectangle("fill", x, y, w, h, 12, 12)
      love.graphics.setColor(accent[1], accent[2], accent[3], 0.35)
      love.graphics.setLineWidth(1.5)
      love.graphics.rectangle("line", x, y, w, h, 12, 12)
    elseif hovered == index then
      love.graphics.setColor(1, 1, 1, 0.5)
      love.graphics.rectangle("fill", x, y, w, h, 12, 12)
    end
  end
end

local function fieldText(field, value)
  if value == nil then return "As set" end
  if type(value) == "boolean" then return value and "Yes" or "No" end
  if field.values then return titleCase(tostring(value)) end
  if field.step < 1 then return string.format("%.2f", value) end
  return string.format("%g", value)
end

-- Steps one setting of the selected card and builds the page again. A value it has not been given
-- starts from whatever the preset asked for, so stepping begins where the eye already is.
stepField = function(field, direction)
  local chosen = tweaksFor(selected)
  local preset = (pages[currentPage].presets or {})[selected] or {}
  local current = chosen[field.key]
  if current == nil then current = preset[field.key] end
  if field.values then
    local at = 0
    for index, value in ipairs(field.values) do
      if value == current then at = index end
    end
    chosen[field.key] = field.values[(at - 1 + direction) % #field.values + 1]
  else
    local value = (current or field.low) + field.step * direction
    if value > field.high + 1e-9 then value = field.low end
    if value < field.low - 1e-9 then value = field.high end
    local rounded = math.floor(value + 0.5)
    chosen[field.key] = math.abs(value - rounded) < 1e-9 and rounded or value
  end
  rebuildTrees()
end

local constructorNames = {
  bush = "newBush", flower = "newFlower", rock = "newRock", mineral = "newMineral",
  grass = "newGrass", fern = "newFern", mushroom = "newMushroom", log = "newLog",
  cactus = "newCactus", groundcover = "newGroundCover",
}

-- A value as Lua would have it written: whole numbers stay whole, colours keep to one line.
local function luaValue(value)
  if type(value) == "string" then return string.format("%q", value) end
  if type(value) == "boolean" then return tostring(value) end
  if type(value) == "number" then
    if math.abs(value - math.floor(value + 0.5)) < 1e-9 then return string.format("%d", value) end
    return (string.format("%.3f", value):gsub("0+$", ""):gsub("%.$", ""))
  end
  if type(value) == "table" then
    local parts = {}
    for _, item in ipairs(value) do parts[#parts + 1] = luaValue(item) end
    return "{" .. table.concat(parts, ", ") .. "}"
  end
  return tostring(value)
end

resetCard = function()
  if not selected or not tweaks[currentPage] then return end
  tweaks[currentPage][selected] = nil
  rebuildTrees()
end

-- The selected card written out as the call that would build it, onto the clipboard and into a file
-- beside the sprite sheets, so that what was found by eye can be used as it stands. A theme is left
-- out, being a thing of the gallery's rather than of the asset's.
exportSelected = function()
  local options, kind = builtOptions[selected], selectedKind()
  local name = constructorNames[kind or ""]
  if not options or not name then
    notice, noticeTime = "That asset cannot be written out yet", 4
    return
  end
  local keys = {}
  for key, value in pairs(options) do
    local emptyTable = type(value) == "table" and #value == 0
    if key ~= "name" and key ~= "theme" and not emptyTable then keys[#keys + 1] = key end
  end
  table.sort(keys)
  local lines = {"PolyTrees." .. name .. "({"}
  for _, key in ipairs(keys) do
    lines[#lines + 1] = string.format("  %s = %s,", key, luaValue(options[key]))
  end
  lines[#lines + 1] = "})"
  local text = table.concat(lines, "\n")
  if love.system and love.system.setClipboardText then love.system.setClipboardText(text) end
  local file = "polytrees-" .. (kind or "asset") .. "-" .. string.format("%02d", selected) .. ".lua"
  love.filesystem.write(file, text .. "\n")
  notice, noticeTime = "Copied, and saved " .. file .. " to " .. love.filesystem.getSaveDirectory(), 6
end

-- The selected card's own settings, down the right, one to a row and stepped like the toolbar.
local function drawPanel(width, height)
  panelRects = {}
  if not panelShown() then return end
  local asset, list = trees[selected], panelFields()
  local x, y = width - panelWidth - 24, headerRects.bottom + 8
  local bottom = height - 56
  love.graphics.setColor(1, 1, 1, 0.93)
  love.graphics.rectangle("fill", x, y, panelWidth, bottom - y, 10, 10)
  love.graphics.setColor(ink[1], ink[2], ink[3], 0.10)
  love.graphics.rectangle("line", x, y, panelWidth, bottom - y, 10, 10)
  love.graphics.setFont(labelFont)
  love.graphics.setColor(ink)
  love.graphics.print(asset and asset.name or "", x + 16, y + 14)
  love.graphics.setFont(tinyFont)
  love.graphics.setColor(muted)
  love.graphics.print(string.format("seed %d  ·  %s triangles", asset and asset.seed or 0,
    withThousands(triangleCounts[selected] or 0)), x + 16, y + 36)
  local rowY = y + 62
  if not list then
    love.graphics.setFont(smallFont)
    love.graphics.setColor(muted)
    love.graphics.printf("A tree is built from its species, so its settings are not offered here.",
      x + 16, rowY, panelWidth - 32)
    return
  end
  local chosen = (tweaks[currentPage] or {})[selected] or {}
  local preset = (pages[currentPage].presets or {})[selected] or {}
  for _, field in ipairs(list) do
    local rect = {x = x + 10, y = rowY, width = panelWidth - 20, height = 28, field = field}
    panelRects[#panelRects + 1] = rect
    if chosen[field.key] ~= nil then
      love.graphics.setColor(accent[1], accent[2], accent[3], 0.10)
      love.graphics.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 6, 6)
    end
    love.graphics.setFont(tinyFont)
    love.graphics.setColor(muted)
    love.graphics.print(field.label:upper(), rect.x + 8, rect.y + 9)
    love.graphics.setFont(labelFont)
    love.graphics.setColor(chosen[field.key] ~= nil and accent or ink)
    local value = chosen[field.key]
    if value == nil then value = preset[field.key] end
    love.graphics.printf(fieldText(field, value), rect.x, rect.y + 5, rect.width - 10, "right")
    rowY = rowY + 30
  end
  -- What can be done with the card as a whole, under the settings it is made of.
  local actions = {}
  if next(chosen) then actions[#actions + 1] = {label = "Reset this card", reset = true} end
  actions[#actions + 1] = {label = "Copy as Lua", export = true}
  rowY = rowY + 10
  for _, action in ipairs(actions) do
    local rect = {x = x + 10, y = rowY, width = panelWidth - 20, height = 28,
      reset = action.reset, export = action.export}
    panelRects[#panelRects + 1] = rect
    love.graphics.setColor(accent[1], accent[2], accent[3], 0.09)
    love.graphics.rectangle("fill", rect.x, rect.y, rect.width, rect.height, 6, 6)
    love.graphics.setFont(labelFont)
    love.graphics.setColor(accent)
    love.graphics.printf(action.label, rect.x, rect.y + 5, rect.width, "center")
    rowY = rowY + 32
  end
  love.graphics.setFont(tinyFont)
  love.graphics.setColor(muted[1], muted[2], muted[3], 0.8)
  love.graphics.print("click a row to step it, right-click to step back", x + 12, bottom - 26)
end

local function drawInterface(width, height)
  drawHeader(width)
  love.graphics.setFont(labelFont)
  for index, box in ipairs(sceneBoxes()) do
    love.graphics.setColor(ink[1], ink[2], ink[3], 0.6)
    love.graphics.print(string.format("%s  ·  %d assets", titleCase(scenes[index].biome), #scenes[index].entries),
      box.x + 14, box.y + box.height - 22)
  end
  for index, tree in ipairs(trees) do
    local box = layout[index]
    local labelY = box.top + box.height - 24
    love.graphics.setFont(labelFont)
    if selected == index then
      love.graphics.setColor(accent)
      love.graphics.printf(string.format("%02d  %s", index, tree.name), box.left, labelY - 8, box.width, "center")
      love.graphics.setFont(tinyFont)
      love.graphics.setColor(muted)
      love.graphics.printf(string.format("seed %d  ·  %s triangles", tree.seed, withThousands(triangleCounts[index] or 0)),
        box.left, labelY + 9, box.width, "center")
    else
      love.graphics.setColor(ink[1], ink[2], ink[3], hovered == index and 0.9 or 0.5)
      love.graphics.printf(string.format("%02d  %s", index, tree.name), box.left, labelY, box.width, "center")
    end
  end
  drawPanel(width, height)
  love.graphics.setFont(smallFont)
  love.graphics.setColor(muted[1], muted[2], muted[3], 0.8)
  if notice and noticeTime > 0 then
    love.graphics.setColor(accent[1], accent[2], accent[3], math.min(1, noticeTime))
    love.graphics.printf(notice, 0, height - 46, width - 34, "right")
    love.graphics.setColor(muted[1], muted[2], muted[3], 0.8)
  end
  love.graphics.print("Click an asset to select it  ·  hover to push plants, right-click to burst  ·  "
    .. "right-click a setting to step back  ·  , . turn the light  ·  - / = light height  ·  V seeds subject  ·  Esc quit", 34, height - 26)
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
  calculateLayout(width, height)
  drawCards()
  -- A dither cell finer than a pixel of the drawing is swallowed by it, so the pattern is kept as
  -- coarse as whatever is being drawn. Chains without dithering are left alone by setValue.
  if post then post:setValue("ditherScale", pixelMode and pixelScale or 2) end
  if pixelMode then
    ensurePixelCanvas(width, height)
    -- Transparent, so the cards show through and a post effect can find the assets' silhouettes.
    love.graphics.setCanvas(pixelCanvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.push()
    love.graphics.scale(1 / pixelScale)
    drawGallery()
    love.graphics.pop()
    love.graphics.setCanvas()
    if post then
      post:apply(pixelCanvas, 0, 0, pixelScale, pixelScale)
    else
      love.graphics.push("all")
      love.graphics.setBlendMode("alpha", "premultiplied")
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(pixelCanvas, 0, 0, 0, pixelScale, pixelScale)
      love.graphics.pop()
    end
  elseif post then
    if not sceneCanvas or sceneCanvas:getWidth() ~= width or sceneCanvas:getHeight() ~= height then
      sceneCanvas = love.graphics.newCanvas(width, height)
    end
    love.graphics.setCanvas(sceneCanvas)
    love.graphics.clear(0, 0, 0, 0)
    drawGallery()
    love.graphics.setCanvas()
    post:apply(sceneCanvas, 0, 0)
  else
    drawGallery()
  end
  drawInterface(width, height)

  if captureRequested and not captureQueued then
    captureQueued = true
    love.graphics.captureScreenshot(screenshotName())
  end
end
