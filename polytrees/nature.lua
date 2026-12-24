local Lighting = require("polytrees.lighting")
local Meshes = require("polytrees.meshes")
local Detail = require("polytrees.detail")
local Materials = require("polytrees.materials")
local Theme = require("polytrees.theme")

local Nature = {}
Nature.__index = Nature

local swaying

local tau = math.pi * 2
-- The golden angle, which is what leaves and blades actually grow at: set this far apart, they
-- never line up into spokes and never repeat, however many there are. It fills a circle evenly
-- only once there are enough of them, so it is used where a plant has a spray of parts, and even
-- spacing is kept where there are few enough to count, which would otherwise leave a gap.
local golden = math.pi * (3 - math.sqrt(5))

local defaults = {
  bush = {
    seed=1, name="Bush", color={0.24,0.50,0.16,1}, width=72, height=42,
    lobes=3, sectors=8, scale=1, shadow=true, stemWidth=2,
    stemColor={0.30,0.20,0.11,1}, style="mound", berries=0, berryColor={0.80,0.14,0.20,1},
  },
  flower = {
    seed=1, name="Flower", color={0.94,0.24,0.45,1}, centerColor={1,0.68,0.08,1},
    stemColor={0.18,0.48,0.18,1}, height=72, bloomSize=18, petals=7,
    flowers=3, spread=42, scale=1, style="mixed", stemWidth=1.8,
    leaves=2, leafSize=1, windFlex=1, shadow=true,
  },
  rock = {
    seed=1, name="Rock", color={0.42,0.44,0.43,1}, width=78, height=42,
    pieces=1, sectors=7, scale=1, mergeChance=0.22, palette=false, shadow=true,
    edgeColor={0.88,0.90,0.89,1}, edgeWidth=0,
    moss=0.25, mossColor={0.34,0.52,0.24,1}, rubble=3,
  },
  mineral = {
    seed=1, name="Mineral", color={0.20,0.66,0.78,1}, width=58, height=76,
    crystals=4, scale=1, style="mixed", baseVisible=true, baseHeight=0.19,
    shadow=true, baseColor={0.29,0.31,0.31,1},
    moss=0, mossColor={0.34,0.52,0.24,1}, rubble=2,
  },
  grass = {
    seed=1, name="Grass", color={0.36,0.60,0.20,1}, width=34, height=30, blades=9,
    scale=1, shadow=true, windFlex=1,
  },
  fern = {
    seed=1, name="Fern", color={0.26,0.52,0.20,1}, width=64, height=42, fronds=7,
    scale=1, shadow=true, windFlex=1,
  },
  mushroom = {
    seed=1, name="Mushroom", color={0.78,0.22,0.18,1}, stemColor={0.93,0.89,0.80,1},
    spotColor={0.98,0.96,0.90,1}, width=24, height=26, caps=1, style="round", spots=true,
    scale=1, shadow=true,
  },
  log = {
    seed=1, name="Log", color={0.40,0.28,0.18,1}, woodColor={0.80,0.64,0.44,1},
    mossColor={0.34,0.52,0.20,1}, width=90, height=24, moss=0.3, style="log", scale=1, shadow=true,
  },
  cactus = {
    seed=1, name="Cactus", color={0.32,0.56,0.34,1}, flowerColor={0.96,0.42,0.58,1}, width=18,
    height=72, arms=2, style="saguaro", bloom=true, scale=1, shadow=true,
  },
  groundcover = {
    seed=1, name="Ground cover", color={0.34,0.56,0.22,1}, width=70, height=16, count=12,
    style="clover", palette=false, scale=1, shadow=false,
  },
}

-- The styles each kind accepts, for kinds whose builders branch on style.
local styleNames = {
  bush={"mound","spreading","upright"},
  mushroom={"round","flat","cone"},
  log={"log","stump"},
  cactus={"saguaro","barrel","prickly"},
  groundcover={"clover","moss","pebbles","leaves"},
}

-- What `parts` scales: the counts of the things an asset is made of, kind by kind. The first list
-- always keeps at least one, the second may fall to none at all. Facet counts (`sectors`, `rings`)
-- are not here, since how finely a shape is cut is what `detail` is for, and neither is anything
-- that decides what an asset is rather than how much of it there is, such as a daisy's petals.
local partCounts = {
  bush = {{"lobes"}, {"berries"}},
  flower = {{"flowers"}, {"leaves"}},
  rock = {{"pieces"}, {"rubble"}},
  mineral = {{"crystals"}, {"rubble"}},
  grass = {{"blades"}, {}},
  fern = {{"fronds"}, {}},
  mushroom = {{"caps"}, {}},
  cactus = {{}, {"arms"}},
  groundcover = {{"count"}, {}},
}

local function mix(a,b,t) return a+(b-a)*t end
-- A shaded colour remembers the colour and tone it came from, so a facet made from it can be
-- relit (see lighting.lua).
local function shade(color, amount)
  local target = amount >= 0 and 1 or 0
  local strength = math.abs(amount)
  return {
    mix(color[1],target,strength), mix(color[2],target,strength),
    mix(color[3],target,strength), color[4] or 1,
    base=color, tone=amount,
  }
end

-- A short walk around a colour, the way a cosine palette works: the colour itself at t=0, and a
-- turn through the hues beside it as t runs to 1, each channel a third of a cycle behind the last.
-- Spread across the parts of one asset it makes a family of colours, where shading the one colour
-- only ever gives that colour lighter and darker. The author's colour stays the middle of it.
local function walk(color, t, amount)
  local high = math.max(color[1], color[2], color[3])
  local low = math.min(color[1], color[2], color[3])
  -- How far it walks follows how much colour there is to walk with. A pale stone has no hue to
  -- speak of, and moving it as far as a saturated one turns quartz into a handful of pastels.
  local reach = amount * (0.35 + 0.65 * (high - low))
  local turn = t * tau
  return {
    color[1] + reach * math.cos(turn),
    color[2] + reach * math.cos(turn + tau / 3),
    color[3] + reach * math.cos(turn + tau * 2 / 3),
    color[4] or 1,
  }
end

local function copyColor(value, name)
  assert(type(value)=="table" and #value>=3, name.." must be an RGB or RGBA table")
  return {value[1],value[2],value[3],value[4] or 1}
end

local function normalize(kind, input)
  input=input or {}
  assert(type(input)=="table", kind.." options must be a table")
  local base=assert(defaults[kind])
  local result={}
  for key,value in pairs(base) do
    result[key]=type(value)=="table" and copyColor(value,key) or value
  end
  -- A theme's colours come first, so explicit options still win.
  if input.theme~=nil then
    for key,value in pairs(Theme.natureOptions(kind,Theme.new(input.theme),input.seed or base.seed,input.style)) do
      result[key]=value
    end
  end
  for key,value in pairs(input) do
    assert(base[key]~=nil or key=="detail" or key=="theme" or key=="view" or key=="parts",
      "unknown "..kind.." option: "..tostring(key))
    result[key]=value
  end
  result.detail=Detail.resolve(input.detail)
  -- `parts` says how much an asset is made of, so one number stands in for whichever counts the
  -- kind happens to have: a bush's lobes, a cluster's crystals, a tuft's blades. A count asked for
  -- by name is left exactly as it was asked for, so `parts` only ever moves what was left to it.
  result.parts=result.parts or 1
  assert(type(result.parts)=="number" and result.parts>0,"parts must be above 0")
  local counts=result.parts~=1 and partCounts[kind]
  if counts then
    for _,key in ipairs(counts[1]) do
      if input[key]==nil and type(result[key])=="number" then
        result[key]=math.max(1,math.floor(result[key]*result.parts+0.5))
      end
    end
    for _,key in ipairs(counts[2]) do
      if input[key]==nil and type(result[key])=="number" then
        result[key]=math.max(0,math.floor(result[key]*result.parts+0.5))
      end
    end
  end
  -- A stump is short and round, so it has its own size unless one is given.
  if kind=="log" and result.style=="stump" then
    if input.width==nil then result.width=40 end
    if input.height==nil then result.height=30 end
  end
  for key,value in pairs(result) do
    if key:find("Color$") or key=="color" then result[key]=copyColor(value,key) end
  end
  if result.palette then
    assert(type(result.palette)=="table" and #result.palette>0,
      "palette must contain at least one color")
    local copied={}
    for index,color in ipairs(result.palette) do
      copied[index]=copyColor(color,"palette["..index.."]")
    end
    result.palette=copied
  end
  assert(type(result.seed)=="number", "seed must be a number")
  assert(type(result.name)=="string", "name must be a string")
  if result.style and kind=="mineral" then
    assert(result.style=="mixed" or result.style=="pointed"
      or result.style=="prism" or result.style=="diamond",
      "mineral style must be mixed, pointed, prism, or diamond")
  elseif result.style and kind=="flower" then
    assert(result.style=="mixed" or result.style=="daisy"
      or result.style=="star" or result.style=="lotus" or result.style=="tulip"
      or result.style=="spike" or result.style=="puff",
      "flower style must be mixed, daisy, star, lotus, tulip, spike, or puff")
  elseif result.style and styleNames[kind] then
    local known=false
    for _,name in ipairs(styleNames[kind]) do known=known or name==result.style end
    assert(known,kind.." style must be "..table.concat(styleNames[kind],", "))
  end
  for _,key in ipairs({"width","height","scale","stemWidth","leafSize"}) do
    if result[key] then assert(type(result[key])=="number" and result[key]>0,
      key.." must be a positive number") end
  end
  if result.edgeWidth then
    assert(type(result.edgeWidth)=="number" and result.edgeWidth>=0,
      "edgeWidth must be zero or greater")
  end
  if result.mergeChance then
    assert(type(result.mergeChance)=="number" and result.mergeChance>=0
      and result.mergeChance<=1, "mergeChance must be between 0 and 1")
  end
  if result.windFlex then
    assert(type(result.windFlex)=="number" and result.windFlex>=0,
      "windFlex must be zero or greater")
  end
  if result.baseHeight then
    assert(type(result.baseHeight)=="number" and result.baseHeight>=0
      and result.baseHeight<=1, "baseHeight must be between 0 and 1")
  end
  if result.shadow~=nil then assert(type(result.shadow)=="boolean","shadow must be boolean") end
  for _,key in ipairs({"spots","bloom"}) do
    if result[key]~=nil then assert(type(result[key])=="boolean",key.." must be boolean") end
  end
  if result.arms then assert(type(result.arms)=="number" and result.arms>=0,"arms must be zero or greater") end
  if result.berries then
    assert(type(result.berries)=="number" and result.berries>=0,"berries must be zero or greater")
  end
  if result.rubble then
    assert(type(result.rubble)=="number" and result.rubble>=0,"rubble must be zero or greater")
  end
  -- `false` asks for none, which reads better at a call site than a zero does.
  if result.moss==false then result.moss=0 end
  if result.moss then
    assert(type(result.moss)=="number" and result.moss>=0 and result.moss<=1,"moss must be between 0 and 1")
  end
  result.view=result.view or "side"
  assert(result.view=="side" or result.view=="top", "view must be side or top")
  if result.baseVisible~=nil then
    assert(type(result.baseVisible)=="boolean","baseVisible must be boolean")
  end
  assert(result.leaves==nil or (type(result.leaves)=="number" and result.leaves>=0),
    "leaves must be zero or greater")
  for _,key in ipairs({"lobes","sectors","petals","flowers","crystals","pieces","blades","fronds","caps","count"}) do
    if result[key] then assert(type(result[key])=="number" and result[key]>=1,
      key.." must be at least 1") end
  end
  return result
end

local function range(rng,a,b) return a+(b-a)*rng:random() end

-- The detail of the asset being built, set by Nature.new; builders scale their counts by it.
local activeDetail=1
local function scaled(count,minimum)
  return math.max(minimum,math.floor(count*activeDetail+0.5))
end
local function facet(list,color,...)
  list[#list+1]=Lighting.toneFacet({...},color)
end

-- Bush lobes are built by makeLobe, defined below with the triangulation helpers it needs, and
-- placed with appendTranslatedFacets, defined below with the flower helpers.
local makeLobe
local appendTranslatedFacets
-- A lit oval, defined below with the undergrowth helpers that use it.
local oval
-- The light's share of a lobe facet's shade, before its colour noise.
local lobeLimit={-0.48,0.34}

-- A bush's size for its style: a spreading shrub is wide and low, an upright one narrow and tall.
local function bushSize(o)
  if o.style=="upright" then return o.width*0.72,o.height*1.35 end
  -- Never thinner than about a third of its width, so a wide, short bush is still a shrub, not a mat.
  local width,height=o.width,o.height
  if o.style=="spreading" then width,height=width*1.3,height*0.85 end
  return width,math.max(height,width*0.34)
end

-- Berries: small bright drops on a lobe's upper half, in the lobe's own coordinates, so they sway
-- with it. They are blooms to the seasons, falling as winter comes.
local function addBerries(facets,rng,o,count,lobeWidth,lobeHeight,size)
  for _=1,count do
    local a=range(rng,math.pi*1.05,math.pi*1.95)
    local d=range(rng,0.15,0.8)
    local bx,by=math.cos(a)*lobeWidth*0.36*d,math.sin(a)*lobeHeight*0.36*d
    facet(facets,shade(o.berryColor,range(rng,0,0.18)),bx,by-size,bx-size,by,bx,by+size,bx+size,by)
    facets[#facets].material=4
  end
end

local function makeBush(rng,o,item)
  -- A shrub from the side: a dark inner mass reaching the ground, a row of foliage lobes resting on
  -- it and overlapping, and on fuller bushes smaller lobes piled on top. Lobes further back sit
  -- darker behind the rest, so the bush has depth.
  local width,height=bushSize(o)
  local used=math.max(1,math.min(o.lobes,7))
  -- The shade inside the bush, which grounds it.
  local innerHeight=height*0.8
  appendTranslatedFacets(item.static,makeLobe(rng,width*0.84,innerHeight,o.sectors,shade(o.color,-0.3)),
    0,-innerHeight*0.3)
  -- A few twigs showing at the foot.
  local twigs=math.min(3,used)
  for index=1,twigs do
    local x=(index-(twigs+1)/2)*width*0.14
    local stemWidth=o.stemWidth*range(rng,0.7,1.1)
    facet(item.static,shade(o.stemColor,index%2==0 and 0.1 or -0.12),x-stemWidth,0,x+stemWidth,0,
      x+range(rng,-2,2),-height*0.22)
  end
  local upright=o.style=="upright"
  local lower=upright and math.min(used,2) or (used<=3 and used or math.ceil(used*0.6))
  local lobes={}
  for index=1,lower do
    local t=lower==1 and 0.5 or (index-1)/(lower-1)
    -- 1 in the middle of the row and still a good share at its ends, so no lobe ends up tiny.
    local middle=0.35+0.65*math.sin(t*math.pi)
    -- A lobe rises about 0.8 of its own height above its centre, so the middle one, at 1.2 heights,
    -- brings the bush up to its full height.
    local lobeHeight=height*(0.8+0.42*middle)*range(rng,0.9,1.1)
    lobes[#lobes+1]={
      x=(t-0.5)*width*(lower==1 and 0 or 0.56)+range(rng,-width*0.04,width*0.04),
      -- Low enough that the flattened underside rests on the ground.
      y=-lobeHeight*0.3,
      width=width*(0.46+0.14*middle)*range(rng,0.9,1.1),
      height=lobeHeight,
      back=lower>2 and index%2==0,
    }
  end
  -- The lower row's highest point; lobes piled on top overlap it rather than float above it. A lobe
  -- reaches about 0.8 of its height above its centre.
  local rowTop=0
  for _,lobe in ipairs(lobes) do rowTop=math.max(rowTop,-lobe.y+lobe.height*0.5) end
  for index=1,used-lower do
    local tier=upright and (index%2==0 and 2 or 1) or 1
    local lobeHeight=height*range(rng,0.5,0.66)
    lobes[#lobes+1]={x=range(rng,-width*0.2,width*0.2),y=-(rowTop*(0.72+0.28*(tier-1))+lobeHeight*0.1*tier),
      width=width*range(rng,0.36,0.48),height=lobeHeight,back=false,top=true}
  end
  table.sort(lobes,function(a,b)
    if a.back~=b.back then return a.back end
    if (a.top or false)~=(b.top or false) then return not a.top end
    return a.x<b.x
  end)
  local front=0
  for _,lobe in ipairs(lobes) do if not lobe.back then front=front+1 end end
  local berrySize=math.max(1.3,width*0.03)
  for index,lobe in ipairs(lobes) do
    local tone=lobe.back and -0.12 or (lobe.top and range(rng,0.02,0.1) or range(rng,-0.04,0.05))
    local facets=makeLobe(rng,lobe.width,lobe.height,o.sectors,shade(o.color,tone))
    if o.berries>0 and not lobe.back then
      -- The berries spread over the front lobes, the first ones taking any left over.
      local count=math.floor(o.berries/front)+((index<=o.berries%front) and 1 or 0)
      addBerries(facets,rng,o,count,lobe.width,lobe.height,berrySize)
    end
    item.animated[#item.animated+1]={x=lobe.x,y=lobe.y,facets=facets}
  end
  item.shadowWidth=width*0.5
  item.selectY=-height*0.42
  item.selectRadius=math.max(width,height)*0.55
end

local function addPetal(list,rng,color,angle,length,width,originX,originY)
  local c,s=math.cos(angle),math.sin(angle)
  local nx,ny=-s,c
  local middleX=originX+c*length*0.48
  local middleY=originY+s*length*0.48
  local leftX,leftY=middleX+nx*width,middleY+ny*width
  local rightX,rightY=middleX-nx*width,middleY-ny*width
  local tipX=originX+c*length
  local tipY=originY+s*length
  facet(list,shade(color,range(rng,0.03,0.24)),originX,originY,leftX,leftY,tipX,tipY)
  facet(list,shade(color,range(rng,-0.22,-0.04)),originX,originY,tipX,tipY,rightX,rightY)
end

local function daisyBloom(rng,o,size,star)
  local facets={}
  local count=scaled(star and math.max(8,o.petals) or o.petals,3)
  for petal=1,count do
    local angle=(petal-1)/count*tau-range(rng,0.01,0.08)
    local alternate=star and (petal%2==0 and 0.72 or 1) or 1
    addPetal(facets,rng,o.color,angle,size*range(rng,0.82,1.10)*alternate,
      size*(star and 0.16 or 0.24),0,0)
  end
  if star then
    for petal=1,math.max(5,math.floor(count*0.55)) do
      local angle=(petal-0.5)/math.max(5,math.floor(count*0.55))*tau
      addPetal(facets,rng,shade(o.color,0.13),angle,size*0.57,size*0.15,0,0)
    end
  end
  local center=makeLobe(rng,size*(star and 0.48 or 0.58),size*(star and 0.44 or 0.52),6,o.centerColor)
  for _,triangle in ipairs(center) do facets[#facets+1]=triangle end
  return facets
end

local function lotusBloom(rng,o,size)
  local facets={}
  -- Back, middle, and upright inner petals overlap like folded paper rather
  -- than revolving as copies of one radial wedge.
  for petal=1,5 do
    local amount=(petal-1)/4
    local angle=mix(-2.72,-0.42,amount)
    addPetal(facets,rng,shade(o.color,-0.12),angle,size*1.03,size*0.30,0,size*0.24)
  end
  for petal=1,4 do
    local amount=(petal-1)/3
    local angle=mix(-2.36,-0.78,amount)
    addPetal(facets,rng,o.color,angle,size*1.14,size*0.27,0,size*0.30)
  end
  for petal=1,3 do
    local angle=-math.pi*0.5+(petal-2)*0.28
    addPetal(facets,rng,shade(o.color,0.12),angle,size*1.24,size*0.23,0,size*0.34)
  end
  facet(facets,shade(o.centerColor,-0.08),-size*0.24,size*0.25,0,size*0.43,size*0.24,size*0.25,0,0)
  return facets
end

local function tulipBloom(rng,o,size)
  local facets={}
  local baseY=size*0.46
  local leftTip={x=-size*0.72,y=-size*0.76}
  local centerTip={x=range(rng,-size*0.08,size*0.08),y=-size*1.13}
  local rightTip={x=size*0.72,y=-size*0.78}
  local leftFold={x=-size*0.28,y=-size*0.32}
  local rightFold={x=size*0.27,y=-size*0.30}
  facet(facets,shade(o.color,-0.18),0,baseY,-size,0,leftTip.x,leftTip.y,leftFold.x,leftFold.y)
  facet(facets,shade(o.color,0.12),0,baseY,leftFold.x,leftFold.y,centerTip.x,centerTip.y)
  facet(facets,shade(o.color,0.24),leftFold.x,leftFold.y,leftTip.x,leftTip.y,centerTip.x,centerTip.y)
  facet(facets,shade(o.color,-0.05),0,baseY,centerTip.x,centerTip.y,rightFold.x,rightFold.y)
  facet(facets,shade(o.color,-0.24),rightFold.x,rightFold.y,centerTip.x,centerTip.y,rightTip.x,rightTip.y)
  facet(facets,shade(o.color,0.05),0,baseY,rightFold.x,rightFold.y,rightTip.x,rightTip.y,size,0)
  facet(facets,shade(o.stemColor,0.08),-size*0.45,size*0.18,0,baseY,-size*0.08,size*0.54)
  facet(facets,shade(o.stemColor,-0.10),size*0.45,size*0.18,size*0.08,size*0.54,0,baseY)
  return facets
end

-- Lavender-like: small florets stacked up the top of the stem, narrowing to a point.
local function spikeBloom(rng,o,size)
  local facets={}
  local count=scaled(math.max(5,math.min(9,o.petals)),3)
  for index=1,count do
    local amount=(index-1)/(count-1)
    local y=mix(size*0.35,-size*1.7,amount)
    local radius=size*mix(0.34,0.14,amount)*range(rng,0.85,1.15)
    local x=(index%2==0 and 1 or -1)*size*0.12*(1-amount)
    local tone=range(rng,-0.1,0.1)
    facet(facets,shade(o.color,tone+0.12),x,y-radius*1.3,x-radius,y,x,y+radius*1.1)
    facet(facets,shade(o.color,tone-0.12),x,y-radius*1.3,x,y+radius*1.1,x+radius,y)
  end
  return facets
end

-- Dandelion-like: a seed head of fine spokes, each ending in a pale tuft, around a small heart.
local function puffBloom(rng,o,size)
  local facets={}
  local count=scaled(math.max(14,o.petals*2),6)
  for index=1,count do
    local angle=(index-1)/count*tau+range(rng,-0.06,0.06)
    local length=size*0.8*range(rng,0.85,1.0)
    local c,s=math.cos(angle),math.sin(angle)
    local width=size*0.035
    facet(facets,shade(o.color,range(rng,-0.22,-0.02)),-s*width,c*width,s*width,-c*width,c*length*0.8,s*length*0.8)
    local tipX,tipY=c*length,s*length
    local tuft=size*0.11
    facet(facets,shade(o.color,range(rng,0.12,0.32)),c*length*0.76,s*length*0.76,tipX-s*tuft,tipY+c*tuft,
      tipX+c*tuft*0.6,tipY+s*tuft*0.6,tipX+s*tuft,tipY-c*tuft)
  end
  local heart=makeLobe(rng,size*0.26,size*0.24,6,o.centerColor)
  for _,triangle in ipairs(heart) do facets[#facets+1]=triangle end
  return facets
end

-- A closed bud: a small teardrop of folded petals on a green cup.
local function budBloom(rng,o,size)
  local facets={}
  local s=size*0.55
  local tipX,tipY=range(rng,-s*0.1,s*0.1),-s*1.25
  local foldX,foldY=range(rng,-s*0.08,s*0.08),-s*0.45
  facet(facets,shade(o.color,0.16),tipX,tipY,-s*0.42,-s*0.35,foldX,foldY)
  facet(facets,shade(o.color,-0.14),tipX,tipY,foldX,foldY,s*0.42,-s*0.33)
  facet(facets,shade(o.color,-0.02),-s*0.42,-s*0.35,0,s*0.2,s*0.42,-s*0.33,foldX,foldY)
  facet(facets,shade(o.stemColor,0.05),-s*0.3,-s*0.05,0,s*0.3,s*0.3,-s*0.05)
  return facets
end

local flowerBuilders={
  daisy=function(rng,o,size) return daisyBloom(rng,o,size,false) end,
  star=function(rng,o,size) return daisyBloom(rng,o,size,true) end,
  lotus=lotusBloom,
  tulip=tulipBloom,
  spike=spikeBloom,
  puff=puffBloom,
  bud=budBloom,
}

-- A slender pointed leaf from (x, y), angled up and out to `side` by between `angleLow` and
-- `angleHigh` radians from upright, arching back down towards its tip, and split along its midrib
-- into a lit upper half and a shaded lower one.
local function addLeaf(facets,rng,o,x,y,side,size,angleLow,angleHigh)
  local angle=range(rng,angleLow or 0.6,angleHigh or 0.95)
  local dx,dy=math.sin(angle)*side,-math.cos(angle)
  local length=size*range(rng,1.05,1.3)
  local width=length*range(rng,0.2,0.26)
  local tipX,tipY=x+dx*length,y+dy*length+length*0.22
  local midX,midY=x+dx*length*0.48,y+dy*length*0.48
  local nx,ny=-dy,dx
  if ny>0 then nx,ny=-nx,-ny end
  facet(facets,shade(o.stemColor,0.16),x,y,midX+nx*width,midY+ny*width,tipX,tipY)
  facet(facets,shade(o.stemColor,-0.12),x,y,tipX,tipY,midX-nx*width,midY-ny*width)
end

appendTranslatedFacets=function(target,source,x,y)
  for _,sourceFacet in ipairs(source) do
    local points={}
    for index=1,#sourceFacet.points,2 do
      points[#points+1]=sourceFacet.points[index]+x
      points[#points+1]=sourceFacet.points[index+1]+y
    end
    local moved={}
    for key,value in pairs(sourceFacet) do moved[key]=value end
    -- Its own colour, since relighting writes into it.
    local c=sourceFacet.color
    moved.color={c[1],c[2],c[3],c[4]}
    moved.points=points
    target[#target+1]=moved
  end
end

-- A stem from the ground at x up to topY, tapering, and curving `bend` to one side by its top, most
-- of the curve near the top.
local function addStem(facets,o,x,topY,width,index,bend)
  bend=bend or 0
  local segments=scaled(5,2)
  for segment=1,segments do
    local lower=(segment-1)/segments
    local upper=segment/segments
    local lowerX,upperX=x+bend*lower*lower,x+bend*upper*upper
    local lowerWidth=mix(width,1,lower)
    local upperWidth=mix(width,1,upper)
    facet(facets,shade(o.stemColor,(segment+index)%2==0 and 0.06 or -0.06),
      lowerX-lowerWidth,topY*lower,lowerX+lowerWidth,topY*lower,
      upperX+upperWidth,topY*upper,upperX-upperWidth,topY*upper)
  end
end

local function makeFlower(rng,o,item)
  local count=math.max(1,math.min(o.flowers,7))
  for index=1,count do
    local amount=count==1 and 0.5 or (index-1)/(count-1)
    local x=mix(-o.spread*0.5,o.spread*0.5,amount)+range(rng,-5,5)
    local stemHeight=o.height*range(rng,0.68,1.0)
    local topY=-stemHeight
    local stemWidth=o.stemWidth*range(rng,0.82,1.18)
    local plant={facets={},height=stemHeight,phase=index*1.37,flex=o.windFlex}
    -- Stems curve gently, and in a patch the outer ones lean outwards.
    local bend=(range(rng,-1,1)*0.1+(count>1 and (amount-0.5)*0.25 or 0))*stemHeight
    addStem(plant.facets,o,x,topY,stemWidth,index,bend)
    -- A pair of long leaves at the foot of the patch's middle stem.
    if o.leaves>0 and index==math.ceil(count/2) then
      for _,side in ipairs({-1,1}) do
        addLeaf(plant.facets,rng,o,x,-1,side,o.bloomSize*o.leafSize*range(rng,1.0,1.3),1.05,1.3)
      end
    end
    local firstSide=index%2==0 and 1 or -1
    for leafIndex=1,math.min(o.leaves,4) do
      local along=leafIndex/(math.min(o.leaves,4)+1)
      local leafY=-stemHeight*mix(0.25,0.62,along)
      -- On the stem's curve, which bends by the square of the height.
      local share=-leafY/stemHeight
      local side=leafIndex%2==0 and -firstSide or firstSide
      addLeaf(plant.facets,rng,o,x+bend*share*share,leafY,side,
        o.bloomSize*o.leafSize*range(rng,0.82,1.08))
    end
    local size=o.bloomSize*range(rng,0.82,1.12)
    local styles={"daisy","star","lotus","tulip","spike","puff"}
    local style=o.style=="mixed" and styles[rng:random(1,#styles)] or o.style
    -- In a patch, some stems off the middle carry a bud that has not opened yet.
    if count>1 and index~=math.ceil(count/2) and rng:random()<0.22 then style="bud" end
    -- A tulip's cup is broad, so it is kept a little smaller to balance its stem.
    if style=="tulip" then size=size*0.8 end
    local bloomFrom=#plant.facets+1
    appendTranslatedFacets(plant.facets,flowerBuilders[style](rng,o,size),x+bend,topY)
    for facetIndex=bloomFrom,#plant.facets do plant.facets[facetIndex].material=4 end
    item.flexible[#item.flexible+1]=plant
  end
  item.shadowWidth=o.spread*0.48
  item.selectY=-o.height*0.50
  item.selectRadius=math.max(o.height,o.spread)*0.58
end

local function pointInPolygon(point,polygon)
  local inside=false
  local previous=#polygon
  for index=1,#polygon do
    local a,b=polygon[index],polygon[previous]
    if (a.y>point.y)~=(b.y>point.y) then
      local crossing=(b.x-a.x)*(point.y-a.y)/(b.y-a.y)+a.x
      if point.x<crossing then inside=not inside end
    end
    previous=index
  end
  return inside
end

local function circumcircle(a,b,c)
  local divisor=2*(a.x*(b.y-c.y)+b.x*(c.y-a.y)+c.x*(a.y-b.y))
  if math.abs(divisor)<0.00001 then return nil end
  local aa=a.x*a.x+a.y*a.y
  local bb=b.x*b.x+b.y*b.y
  local cc=c.x*c.x+c.y*c.y
  local ux=(aa*(b.y-c.y)+bb*(c.y-a.y)+cc*(a.y-b.y))/divisor
  local uy=(aa*(c.x-b.x)+bb*(a.x-c.x)+cc*(b.x-a.x))/divisor
  local dx,dy=ux-a.x,uy-a.y
  return ux,uy,dx*dx+dy*dy
end

local function delaunay(points)
  local count=#points
  local minX,maxX,minY,maxY=points[1].x,points[1].x,points[1].y,points[1].y
  for index=2,count do
    local p=points[index]
    minX,maxX=math.min(minX,p.x),math.max(maxX,p.x)
    minY,maxY=math.min(minY,p.y),math.max(maxY,p.y)
  end
  local span=math.max(maxX-minX,maxY-minY)*12
  local centerX,centerY=(minX+maxX)*0.5,(minY+maxY)*0.5
  points[count+1]={x=centerX-span,y=centerY+span}
  points[count+2]={x=centerX,y=centerY-span}
  points[count+3]={x=centerX+span,y=centerY+span}
  local triangles={{count+1,count+2,count+3}}

  for pointIndex=1,count do
    local bad={}
    for triangleIndex,triangle in ipairs(triangles) do
      local ux,uy,radius=circumcircle(points[triangle[1]],points[triangle[2]],points[triangle[3]])
      if ux then
        local dx,dy=points[pointIndex].x-ux,points[pointIndex].y-uy
        if dx*dx+dy*dy<=radius+0.00001 then bad[triangleIndex]=true end
      end
    end
    local boundaryEdges={}
    for triangleIndex,triangle in ipairs(triangles) do
      if bad[triangleIndex] then
        for edge=1,3 do
          local a,b=triangle[edge],triangle[edge%3+1]
          local key=math.min(a,b)..":"..math.max(a,b)
          if boundaryEdges[key] then boundaryEdges[key]=nil
          else boundaryEdges[key]={a,b} end
        end
      end
    end
    local kept={}
    for triangleIndex,triangle in ipairs(triangles) do
      if not bad[triangleIndex] then kept[#kept+1]=triangle end
    end
    local keys={}
    for key in pairs(boundaryEdges) do keys[#keys+1]=key end
    table.sort(keys)
    for _,key in ipairs(keys) do
      local edge=boundaryEdges[key]
      kept[#kept+1]={edge[1],edge[2],pointIndex}
    end
    triangles=kept
  end

  local result={}
  for _,triangle in ipairs(triangles) do
    if triangle[1]<=count and triangle[2]<=count and triangle[3]<=count then
      result[#result+1]=triangle
    end
  end
  points[count+1],points[count+2],points[count+3]=nil,nil,nil
  return result
end

-- A bush lobe: a lumpy outline, flattened underneath, filled with irregular facets and lit as a
-- dome, like a small tree crown rather than a fan of wedges from one centre.
makeLobe=function(rng,width,height,sectors,color,top)
  local boundary={}
  local count=scaled(math.max(9,sectors+3),5)
  -- All three phases before anything whose count follows the detail, so the lobe keeps its shape.
  local phase=range(rng,0,tau)
  local bend=range(rng,0,tau)
  local fine=range(rng,0,tau)
  for index=1,count do
    local angle=(index-1)/count*tau+range(rng,-0.1,0.1)
    -- The outline is read at a turned angle rather than at the angle itself, and how far it turns
    -- moves around the lobe: the bulges stretch on one side and gather on the other, which is what
    -- warping the domain buys over the even scallops a plain wave gives. A finer wave on top breaks
    -- the edge once more, so the shape reads at two sizes rather than one.
    local warped=angle+0.38*math.sin(angle*2+bend)
    local radius=(0.9+0.1*math.sin(warped*3+phase))*(1+0.05*math.sin(warped*7+fine))
      *range(rng,0.88,1.08)
    local y=math.sin(angle)*height*0.5*radius
    if y>0 and not top then y=y*0.6 end
    boundary[index]={x=math.cos(angle)*width*0.5*radius,y=y}
  end
  local points={}
  for index,p in ipairs(boundary) do points[index]={x=p.x,y=p.y} end
  local wanted=scaled(math.max(3,math.floor(sectors*0.7)),0)
  local spacing=math.min(width,height)*0.3/math.sqrt(activeDetail)
  -- Points inside the lobe, each set along a ray to a corner of the outline rather than thrown at
  -- the rectangle around it and tested. The outline is a radius for every angle, so a point drawn
  -- this way is inside it already: nothing is tested and no throw is wasted, where before most of a
  -- hundred and sixty throws landed outside the lobe or on top of something already placed.
  for _=1,wanted*4 do
    if #points>=count+wanted then break end
    local edge=boundary[rng:random(1,count)]
    local reach=math.sqrt(rng:random())*0.82
    local candidate={x=edge.x*reach,y=edge.y*reach}
    local clear=true
    for index,p in ipairs(points) do
      local limit=index<=count and spacing*0.55 or spacing
      if (p.x-candidate.x)^2+(p.y-candidate.y)^2<limit*limit then
        clear=false
        break
      end
    end
    if clear then points[#points+1]=candidate end
  end
  -- Heights for a dome peaking up and to the left of centre; the rim stays low.
  local heights={}
  local peakX,peakY=-width*0.08,-height*0.18
  -- Seen from above (`top` = {base =, thickness =}), the dome peaks in the middle and is real height.
  if top then peakX,peakY=0,0 end
  local depth=math.min(width,height)
  for index,p in ipairs(points) do
    if index<=count then
      heights[index]=range(rng,0,0.2)
    else
      local dx,dy=(p.x-peakX)/width,(p.y-peakY)/height
      heights[index]=math.max(0.25,1-math.sqrt(dx*dx+dy*dy)*1.2)+range(rng,-0.1,0.1)
    end
  end
  local facets={}
  for _,triangle in ipairs(delaunay(points)) do
    local a,b,c=points[triangle[1]],points[triangle[2]],points[triangle[3]]
    if pointInPolygon({x=(a.x+b.x+c.x)/3,y=(a.y+b.y+c.y)/3},boundary) then
      local az,bz,cz=heights[triangle[1]]*depth,heights[triangle[2]]*depth,heights[triangle[3]]*depth
      local ux,uy,uz=b.x-a.x,b.y-a.y,bz-az
      local vx,vy,vz=c.x-a.x,c.y-a.y,cz-az
      local nx,ny,nz=uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx
      if nz<0 then nx,ny,nz=-nx,-ny,-nz end
      local length=math.sqrt(nx*nx+ny*ny+nz*nz)
      if length<1e-9 then nx,ny,nz,length=0,0,1,1 end
      facets[#facets+1]=Lighting.newFacet({a.x,a.y,b.x,b.y,c.x,c.y},color,
        nx/length,ny/length,nz/length,range(rng,-0.05,0.05),lobeLimit)
      if top then
        facets[#facets].heights={top.base+heights[triangle[1]]*top.thickness,
          top.base+heights[triangle[2]]*top.thickness,top.base+heights[triangle[3]]*top.thickness}
      end
    end
  end
  return facets
end

local function polygonArea(polygon)
  local sum=0
  for index=1,#polygon do
    local a,b=polygon[index],polygon[index%#polygon+1]
    sum=sum+a.x*b.y-b.x*a.y
  end
  return math.abs(sum)*0.5
end

local function polygonCenter(polygon)
  local x,y=0,0
  for _,p in ipairs(polygon) do x,y=x+p.x,y+p.y end
  return x/#polygon,y/#polygon
end

local function convexHull(points)
  local sorted={}
  for index,p in ipairs(points) do sorted[index]={x=p.x,y=p.y} end
  table.sort(sorted,function(a,b)
    if a.x~=b.x then return a.x<b.x end
    return a.y<b.y
  end)
  local function cross(o,a,b) return (a.x-o.x)*(b.y-o.y)-(a.y-o.y)*(b.x-o.x) end
  local lower,upper={},{}
  for _,p in ipairs(sorted) do
    while #lower>=2 and cross(lower[#lower-1],lower[#lower],p)<=0 do lower[#lower]=nil end
    lower[#lower+1]=p
  end
  for index=#sorted,1,-1 do
    local p=sorted[index]
    while #upper>=2 and cross(upper[#upper-1],upper[#upper],p)<=0 do upper[#upper]=nil end
    upper[#upper+1]=p
  end
  lower[#lower]=nil
  upper[#upper]=nil
  for _,p in ipairs(upper) do lower[#lower+1]=p end
  return lower
end

-- The two sides of a convex polygon cut by the line through (px, py) along (dx, dy). Points on
-- the line go to both, so neighbouring faces share their corners exactly.
local function splitPolygon(polygon,px,py,dx,dy)
  local first,second={},{}
  local count=#polygon
  for index=1,count do
    local a,b=polygon[index],polygon[index%count+1]
    local sideA=(a.x-px)*dy-(a.y-py)*dx
    local sideB=(b.x-px)*dy-(b.y-py)*dx
    if sideA<=0 then first[#first+1]={x=a.x,y=a.y} end
    if sideA>=0 then second[#second+1]={x=a.x,y=a.y} end
    if (sideA<0 and sideB>0) or (sideA>0 and sideB<0) then
      local amount=sideA/(sideA-sideB)
      local x,y=a.x+(b.x-a.x)*amount,a.y+(b.y-a.y)*amount
      first[#first+1]={x=x,y=y}
      second[#second+1]={x=x,y=y}
    end
  end
  return first,second
end

-- A rock piece carved rather than scattered: a convex outline is cut by a few straight lines into
-- flat faces, each lit as one plane leaning outwards from the middle of the rock, so it reads as
-- chiselled stone with sharp edges between the faces. More `mergeChance` means fewer, larger faces.
-- The middle of a polygon by area, which is where a seed wants to sit. The average of the corners
-- pulls towards wherever they happen to bunch up, which is most of them on a stone's outline.
local function polygonCentroid(polygon)
  local twice,cx,cy=0,0,0
  for index=1,#polygon do
    local a,b=polygon[index],polygon[index%#polygon+1]
    local cross=a.x*b.y-b.x*a.y
    twice=twice+cross
    cx,cy=cx+(a.x+b.x)*cross,cy+(a.y+b.y)*cross
  end
  if math.abs(twice)<1e-9 then return polygonCenter(polygon) end
  return cx/(3*twice),cy/(3*twice)
end

-- `count` points through a convex polygon. Each lands in one triangle of its fan, picked by area,
-- so they spread over the whole shape instead of gathering near the corner the fan turns about.
local function pointsIn(polygon,count,rng)
  local slices,total={},0
  for index=2,#polygon-1 do
    local a,b,c=polygon[1],polygon[index],polygon[index+1]
    total=total+math.abs((b.x-a.x)*(c.y-a.y)-(c.x-a.x)*(b.y-a.y))*0.5
    slices[#slices+1]={index=index,upTo=total}
  end
  local points={}
  for _=1,count do
    local pick,chosen=rng:random()*total,slices[#slices]
    for _,slice in ipairs(slices) do
      if pick<=slice.upTo then
        chosen=slice
        break
      end
    end
    local a,b,c=polygon[1],polygon[chosen.index],polygon[chosen.index+1]
    local u,v=rng:random(),rng:random()
    if u+v>1 then u,v=1-u,1-v end
    points[#points+1]={x=a.x+(b.x-a.x)*u+(c.x-a.x)*v,y=a.y+(b.y-a.y)*u+(c.y-a.y)*v}
  end
  return points
end

-- A stone's faces: the part of it closer to each seed than to any other, which is what a Voronoi
-- diagram is, settled by moving every seed to the middle of its own face and working it out again
-- (Lloyd's relaxation). A few rounds of that and the faces come out round and much of a size.
-- Since the outline is convex, a face is only ever the outline clipped by the line halfway to each
-- of the other seeds, and stays convex, which is what the triangulation below wants.
local function relaxedCells(polygon,seeds,minimum)
  local cells
  local function build()
    cells={}
    for index,seed in ipairs(seeds) do
      local cell=polygon
      for other,rival in ipairs(seeds) do
        if other~=index and #cell>=3 then
          local dx,dy=rival.x-seed.x,rival.y-seed.y
          cell=splitPolygon(cell,(seed.x+rival.x)*0.5,(seed.y+rival.y)*0.5,-dy,dx)
        end
      end
      cells[index]=cell
    end
  end
  -- Two rounds settle the seeds as far as the eye can tell, and every round costs another pass of
  -- every seed against every other. A stone of two or three faces has nothing worth settling, and
  -- rubble, pebbles and the small stones of a pile are all that size, so they go without.
  for _=1,(#seeds>3 and 2 or 0) do
    build()
    for index,cell in ipairs(cells) do
      if #cell>=3 then seeds[index].x,seeds[index].y=polygonCentroid(cell) end
    end
  end
  build()
  -- A seed that ended up with a sliver is dropped, and the rest divide the stone between them.
  local kept={}
  for index,cell in ipairs(cells) do
    if #cell>=3 and polygonArea(cell)>=minimum then kept[#kept+1]=seeds[index] end
  end
  if #kept>0 and #kept<#seeds then
    seeds=kept
    build()
  end
  local regions={}
  for _,cell in ipairs(cells) do
    if #cell>=3 then regions[#regions+1]=cell end
  end
  return regions
end

local function makeRockPiece(rng,width,height,x,color,sectors,mergeChance,palette,topY)
  local boundary
  if topY then
    -- From above (centred on x, topY): a round outline `width` across, highest in the middle.
    boundary={}
    local corners=math.max(5,math.min(9,sectors))
    for index=1,corners do
      local angle=(index-1)/corners*tau+range(rng,-0.2,0.2)
      local radius=width*0.5*range(rng,0.8,1.08)
      boundary[index]={x=x+math.cos(angle)*radius,y=topY+math.sin(angle)*radius*0.9}
    end
  else
    boundary={{x=x-width*0.50,y=0}}
    local topCount=math.max(4,math.min(7,sectors-1))
    for index=1,topCount do
      local along=(index-1)/(topCount-1)
      local arch=math.sin(along*math.pi)^0.72
      boundary[#boundary+1]={
        x=x+mix(-width*0.47,width*0.47,along)+range(rng,-width*0.035,width*0.035),
        y=-height*(0.20+arch*range(rng,0.67,1.02)),
      }
    end
    boundary[#boundary+1]={x=x+width*0.50,y=0}
  end

  local hull=convexHull(boundary)
  -- Small stones get fewer faces than big ones, so piles of pebbles stay calm.
  local faces=(sectors-1-math.floor((mergeChance or 0.22)*4))*math.min(1,math.sqrt(width*height)/48)
  faces=math.max(activeDetail<1 and 1 or 2,math.min(8*math.max(1,activeDetail),math.floor(faces*activeDetail+0.5)))+1
  local minimum=width*height*0.02
  local regions=relaxedCells(hull,pointsIn(hull,faces,rng),minimum)

  local facets,edges={},{}
  local outline={}
  for _,p in ipairs(hull) do
    outline[#outline+1]=p.x
    outline[#outline+1]=p.y
  end
  outline[#outline+1]=hull[1].x
  outline[#outline+1]=hull[1].y
  edges[1]=outline
  local middleX,middleY=x,topY or -height*0.45
  local spanY,lift=topY and width*0.5 or height*0.5,topY and 0 or 0.3
  local function heightAt(p)
    local dx,dy=(p.x-x)/(width*0.5),(p.y-(topY or 0))/(width*0.5)
    return height*math.max(0,1-math.sqrt(dx*dx+dy*dy))^0.6
  end
  for _,region in ipairs(regions) do
    local cx,cy=polygonCenter(region)
    -- Faces lean outwards from the middle and a little upwards, each by its own amount.
    local nx,ny,nz=Lighting.unit(
      (cx-middleX)/(width*0.5)*0.9+range(rng,-0.3,0.3),
      (cy-middleY)/spanY*0.9-lift+range(rng,-0.3,0.3),1)
    local faceColor=palette and palette[rng:random(1,#palette)] or color
    local bias=range(rng,-0.06,0.06)
    for k=2,#region-1 do
      local a,b,c=region[1],region[k],region[k+1]
      facets[#facets+1]=Lighting.newFacet({a.x,a.y,b.x,b.y,c.x,c.y},faceColor,nx,ny,nz,bias)
      if topY then facets[#facets].heights={heightAt(a),heightAt(b),heightAt(c)} end
    end
    local border={}
    for _,p in ipairs(region) do
      border[#border+1]=p.x
      border[#border+1]=p.y
    end
    border[#border+1]=region[1].x
    border[#border+1]=region[1].y
    edges[#edges+1]=border
  end
  return {facets=facets,edges=edges}
end

-- Moss on the faces that look up, as a patch inset from the face's own edges, so it reads as growth
-- rather than paint. It is a herb to the seasons, drying to straw through autumn. From above, moss
-- gathers on whatever stands highest instead.
local function addMoss(facets,rng,o,top)
  if (o.moss or 0)<=0 then return end
  local last=#facets
  -- The stone's own frame, worked out once: where its middle is and how far it reaches. Patches are
  -- shaped against this rather than against the face each one sits on, so the pattern belongs to the
  -- stone and carries across its faces. Shaped against the face, it lands differently when a stone
  -- is cut into many small faces than into a few large ones, which is to say it moves with detail.
  local minX,minY,maxX,maxY=math.huge,math.huge,-math.huge,-math.huge
  for index=1,last do
    local points=facets[index].points
    for k=1,#points-1,2 do
      minX,maxX=math.min(minX,points[k]),math.max(maxX,points[k])
      minY,maxY=math.min(minY,points[k+1]),math.max(maxY,points[k+1])
    end
  end
  local stoneX,stoneY=(minX+maxX)*0.5,(minY+maxY)*0.5
  local span=math.max(1e-6,math.max(maxX-minX,maxY-minY)*0.5)
  local bend,phase=range(rng,0,tau),range(rng,0,tau)
  -- From above there are no upward normals to go by, so a face counts as facing the sky when it
  -- stands high against the tallest face of the same stone. Measured that way a low, lightly cut
  -- stone catches moss where a boulder does, whatever its size.
  local tallest=0
  if top then
    for index=1,last do
      local heights=facets[index].heights
      if heights then
        local sum=0
        for _,height in ipairs(heights) do sum=sum+height end
        tallest=math.max(tallest,sum/#heights)
      end
    end
  end
  for index=1,last do
    local face=facets[index]
    local up=-(face.ny or 0)
    if top then
      up=0
      local heights=face.heights
      if heights then
        local sum=0
        for _,height in ipairs(heights) do sum=sum+height end
        up=sum/#heights/math.max(1e-6,tallest)
      end
    end
    if up>(top and 0.45 or 0.25) and rng:random()<o.moss then
      local points=face.points
      local cx,cy,corners=0,0,#points/2
      local highest=math.huge
      for k=1,#points-1,2 do
        cx,cy=cx+points[k],cy+points[k+1]
        highest=math.min(highest,points[k+1])
      end
      cx,cy=cx/corners,cy/corners
      -- Gathered towards the top of the face, where moss would catch, rather than in its middle.
      local anchorY=top and cy or cy+(highest-cy)*0.45
      local patch={}
      for k=1,#points-1,2 do
        -- How far in a corner pulls is read off where it sits on the stone, at an angle turned by a
        -- slower wave, with how far out it lies folded in. Neighbouring corners come in together, so
        -- a patch grows lobes and inlets rather than being its face again at a smaller size.
        local angle=math.atan2(points[k+1]-stoneY,points[k]-stoneX)
        local reach=math.sqrt((points[k]-stoneX)^2+(points[k+1]-stoneY)^2)/span
        local warped=angle+0.5*math.sin(angle*2+bend)
        local inset=0.42+0.15*math.sin(warped*3+phase+reach*1.6)
        patch[#patch+1]=cx+(points[k]-cx)*inset
        patch[#patch+1]=anchorY+(points[k+1]-anchorY)*inset
      end
      local moss=Lighting.newFacet(patch,shade(o.mossColor,range(rng,-0.3,-0.06)),face.nx,face.ny,face.nz,0.04)
      moss.material=3
      if face.heights then
        moss.heights={}
        for k,height in ipairs(face.heights) do moss.heights[k]=height+0.4 end
      end
      -- Appended, so it draws over the face it grows on.
      facets[#facets+1]=moss
    end
  end
end

-- A few small stones at the foot, drawn after the rock so they read as rubble in front of it.
local function addRubble(item,rng,o,top,color)
  local count=math.floor((o.rubble or 0)*activeDetail+0.5)
  if count<=0 then return end
  local facets={}
  for _=1,count do
    local size=o.width*range(rng,0.045,0.09)
    local stone=shade(color or o.color,range(rng,-0.18,0.02))
    local piece
    if top then
      local angle,distance=range(rng,0,tau),o.width*range(rng,0.45,0.62)
      piece=makeRockPiece(rng,size*2,size*1.2,math.cos(angle)*distance,stone,5,0.5,nil,math.sin(angle)*distance)
    else
      piece=makeRockPiece(rng,size*2,size*1.3,range(rng,-o.width*0.62,o.width*0.62),stone,5,0.5)
    end
    for _,triangle in ipairs(piece.facets) do facets[#facets+1]=triangle end
  end
  item.rigidGroups[#item.rigidGroups+1]={facets=facets,edges={},edgeColor=o.edgeColor,edgeWidth=0}
end

local function makeRock(rng,o,item)
  local pieces=math.max(1,math.min(o.pieces,7))
  local arrangement={
    { 0.00,0.86,1.18}, {-0.30,0.59,0.67}, {0.31,0.56,0.72},
    {-0.49,0.35,0.40}, {0.50,0.34,0.44}, {-0.12,0.32,0.36},
    { 0.18,0.27,0.31},
  }
  -- Every stone's size and place first: makeRockPiece cuts more faces at a higher detail, so drawing
  -- these between the pieces would shuffle the pile as the detail changed.
  local stones={}
  for index=1,pieces do
    local p=arrangement[index]
    stones[index]={width=o.width*p[2]*range(rng,0.91,1.08),height=o.height*p[3]*range(rng,0.90,1.08),
      x=o.width*p[1]+range(rng,-2.5,2.5),color=shade(o.color,range(rng,-0.10,0.12))}
  end
  for index=1,pieces do
    local stone=stones[index]
    local group=makeRockPiece(rng,stone.width,stone.height,stone.x,
      stone.color,o.sectors,o.mergeChance,o.palette)
    addMoss(group.facets,rng,o,false)
    group.edgeColor=o.edgeColor
    group.edgeWidth=o.edgeWidth
    item.rigidGroups[#item.rigidGroups+1]=group
  end
  addRubble(item,rng,o,false)
  item.shadowWidth=o.width*0.50
  item.selectY=-o.height*0.40
  item.selectRadius=math.max(o.width,o.height)*0.55
end

local function pointedCrystal(item,rng,x,height,width,lean,color)
  local tipX=x+lean
  local leftShoulder={x=x-width*0.92,y=-height*range(rng,0.64,0.76)}
  local rightShoulder={x=x+width*0.90,y=-height*range(rng,0.63,0.77)}
  local ridge={x=x+lean*0.24+range(rng,-width*0.14,width*0.14),y=-height*range(rng,0.42,0.58)}
  local foot={x=x+range(rng,-width*0.18,width*0.18),y=-height*0.03}
  local leftBase={x=x-width*0.62,y=0}
  local rightBase={x=x+width*0.64,y=0}
  facet(item.static,shade(color,0.24),tipX,-height,leftShoulder.x,leftShoulder.y,ridge.x,ridge.y)
  facet(item.static,shade(color,0.08),tipX,-height,ridge.x,ridge.y,rightShoulder.x,rightShoulder.y)
  facet(item.static,shade(color,-0.08),leftShoulder.x,leftShoulder.y,leftBase.x,0,foot.x,foot.y,ridge.x,ridge.y)
  facet(item.static,shade(color,-0.25),ridge.x,ridge.y,foot.x,foot.y,rightBase.x,0,rightShoulder.x,rightShoulder.y)
  facet(item.static,shade(color,-0.16),leftBase.x,0,rightBase.x,0,foot.x,foot.y)
end

local function prismCrystal(item,rng,x,height,width,lean,color)
  local topY=-height
  local topLeft={x=x+lean-width*0.42,y=topY}
  local topRight={x=x+lean+width*0.38,y=topY+range(rng,-1.5,1.5)}
  local leftShoulder={x=x-width,y=-height*0.78}
  local rightShoulder={x=x+width*0.94,y=-height*0.76}
  local ridge={x=x+lean*0.18+range(rng,-width*0.12,width*0.12),y=-height*0.48}
  local leftBase={x=x-width*0.60,y=0}
  local rightBase={x=x+width*0.62,y=0}
  facet(item.static,shade(color,0.26),topLeft.x,topLeft.y,leftShoulder.x,leftShoulder.y,ridge.x,ridge.y)
  facet(item.static,shade(color,0.15),topLeft.x,topLeft.y,topRight.x,topRight.y,ridge.x,ridge.y)
  facet(item.static,shade(color,-0.05),topRight.x,topRight.y,rightShoulder.x,rightShoulder.y,ridge.x,ridge.y)
  facet(item.static,shade(color,0.02),leftShoulder.x,leftShoulder.y,leftBase.x,0,ridge.x,ridge.y)
  facet(item.static,shade(color,-0.22),ridge.x,ridge.y,leftBase.x,0,rightBase.x,0,rightShoulder.x,rightShoulder.y)
end

local function diamondCrystal(item,rng,x,height,width,lean,color)
  local top={x=x+lean,y=-height}
  local left={x=x-width,y=-height*range(rng,0.47,0.61)}
  local right={x=x+width,y=-height*range(rng,0.43,0.58)}
  local center={x=x+range(rng,-width*0.15,width*0.15),y=-height*range(rng,0.48,0.58)}
  local bottom={x=x+lean*0.12,y=0}
  facet(item.static,shade(color,0.25),top.x,top.y,left.x,left.y,center.x,center.y)
  facet(item.static,shade(color,0.04),top.x,top.y,center.x,center.y,right.x,right.y)
  facet(item.static,shade(color,-0.10),left.x,left.y,bottom.x,bottom.y,center.x,center.y)
  facet(item.static,shade(color,-0.27),center.x,center.y,bottom.x,bottom.y,right.x,right.y)
end

local crystalBuilders={pointed=pointedCrystal,prism=prismCrystal,diamond=diamondCrystal}

local function makeMineral(rng,o,item)
  local count=math.max(1,math.min(o.crystals,7))
  local arrangement={
    {0.00,1.00,1.00}, {-0.28,0.70,0.68}, {0.28,0.66,0.75},
    {-0.43,0.48,0.48}, {0.44,0.45,0.55}, {-0.12,0.43,0.43},
    {0.15,0.38,0.38},
  }
  for index=1,count do
    local p=arrangement[index]
    local x=o.width*p[1]+range(rng,-2.5,2.5)
    local height=o.height*p[3]*range(rng,0.91,1.08)
    local width=o.width/math.max(3,count)*p[2]*range(rng,0.82,1.10)
    local styles={"pointed","prism","diamond"}
    local style=o.style=="mixed" and styles[rng:random(1,#styles)] or o.style
    -- Crystals fan out from the middle of the cluster, as they grow from one seed point.
    crystalBuilders[style](item,rng,x,height,width,
      x*0.35+range(rng,-width*0.3,width*0.3),
      shade(walk(o.color,(index-1)/count,0.07),range(rng,-0.10,0.14)))
  end
  -- Small shards break out around the foot of the cluster.
  for _=1,math.floor(count*0.6*activeDetail) do
    local x=range(rng,-o.width*0.45,o.width*0.45)
    local height=o.height*range(rng,0.16,0.28)
    local width=o.width*range(rng,0.04,0.07)
    -- Leaning outwards, but never further than half its height, so short shards do not lie flat.
    local lean=math.max(-height*0.5,math.min(height*0.5,x*0.25))
    pointedCrystal(item,rng,x,height,width,lean,shade(o.color,range(rng,-0.04,0.18)))
  end
  -- A low host-rock plane masks the separate crystal bases and welds the
  -- cluster into one grounded silhouette.
  if o.baseVisible and o.baseHeight>0 then
    local base=makeRockPiece(rng,o.width,o.height*o.baseHeight,0,o.baseColor,6,0.18)
    addMoss(base.facets,rng,o,false)
    for _,triangle in ipairs(base.facets) do item.static[#item.static+1]=triangle end
  end
  addRubble(item,rng,o,false,o.baseColor)
  item.shadowWidth=o.width*0.48
  item.selectY=-o.height*0.42
  item.selectRadius=math.max(o.width,o.height)*0.58
end

-- Top view: the same kinds of asset seen from straight above. Every facet records its height above
-- the ground, point by point, so wind sways higher parts further and cast shadows fall away from the
-- light by height (see shaders/material.glsl).
local function setHeights(facets,from,height)
  for index=from,#facets do
    local item=facets[index]
    if not item.heights then
      local heights={}
      for k=1,#item.points/2 do heights[k]=height end
      item.heights=heights
    end
  end
end

-- Vertical pieces hidden in the 2D projection. Keep their generated positions
-- so a 3D mesh can use the exact same layout without replaying the RNG.
local function support(item, color, x, y, low, high, radius, taper, endX, endY)
  item.supports = item.supports or {}
  item.supports[#item.supports + 1] = {
    color = color,
    segment = {x, y, low, endX or x, endY or y, high, radius, radius * taper},
  }
end

-- Moves the static facets so their footprint is centred on the asset's position, which from above
-- is the middle of the asset rather than a root on one side.
local function recenter(item)
  local left,top,right,bottom=Meshes.bounds({{item.static}})
  local cx,cy=(left+right)/2,(top+bottom)/2
  if item.supports then
    for _, piece in ipairs(item.supports) do
      local s = piece.segment
      s[1], s[2], s[4], s[5] = s[1] - cx, s[2] - cy, s[4] - cx, s[5] - cy
    end
  end
  for _,triangle in ipairs(item.static) do
    local p=triangle.points
    for k=1,#p-1,2 do p[k],p[k+1]=p[k]-cx,p[k+1]-cy end
  end
  return math.max(right-left,bottom-top)
end

local function makeTopBush(rng,o,item)
  -- The style's size, from above too: a spreading shrub covers more ground, an upright one less.
  if o.style~="mound" then
    local width,height=bushSize(o)
    o=setmetatable({width=width,height=height},{__index=o})
  end
  local used=math.max(1,math.min(o.lobes,7))
  local lobes={}
  for index=1,used do
    local angle=(index-1)/used*tau+range(rng,-0.3,0.3)
    local distance=used==1 and 0 or o.width*0.2*range(rng,0.7,1.1)
    lobes[index]={x=math.cos(angle)*distance,y=math.sin(angle)*distance,size=o.width*range(rng,0.42,0.56),
      base=o.height*range(rng,0.05,0.3),thickness=o.height*range(rng,0.5,0.8)}
  end
  if used>=3 then
    lobes[#lobes+1]={x=range(rng,-3,3),y=range(rng,-3,3),size=o.width*0.5,base=o.height*0.35,thickness=o.height*0.7}
  end
  -- Lowest first, so the higher lobes cover them.
  table.sort(lobes,function(a,b) return a.base+a.thickness<b.base+b.thickness end)
  for _,lobe in ipairs(lobes) do
    local facets=makeLobe(rng,lobe.size,lobe.size,o.sectors,shade(o.color,range(rng,-0.06,0.06)),
      {base=lobe.base,thickness=lobe.thickness})
    support(item, o.color, lobe.x, lobe.y, 0, lobe.base + lobe.thickness * 0.32, lobe.size * 0.25, 1.5)
    appendTranslatedFacets(item.static,facets,lobe.x,lobe.y)
  end
  -- Berries on the highest lobes, drawn last, at their tops.
  for _=1,o.berries do
    local lobe=lobes[#lobes-rng:random(0,math.min(2,#lobes-1))]
    local a,d=range(rng,0,tau),lobe.size*range(rng,0.05,0.38)
    local bx,by=lobe.x+math.cos(a)*d,lobe.y+math.sin(a)*d
    local size=math.max(1.3,o.width*0.03)
    local top=lobe.base+lobe.thickness*0.9
    facet(item.static,shade(o.berryColor,range(rng,0,0.18)),bx,by-size,bx-size,by,bx,by+size,bx+size,by)
    item.static[#item.static].heights={top,top,top,top}
    item.static[#item.static].material=4
  end
  item.shadowWidth=o.width*0.5
  item.selectY,item.selectRadius=0,o.width*0.6
end

local function makeTopRock(rng,o,item)
  local pieces=math.max(1,math.min(o.pieces,7))
  -- As from the side: where each stone sits, before any of the detail-dependent cutting.
  local stones={}
  for index=1,pieces do
    local angle=index*2.4
    local distance=index==1 and 0 or o.width*range(rng,0.22,0.36)
    stones[index]={x=math.cos(angle)*distance,y=math.sin(angle)*distance,
      size=o.width*(index==1 and 0.8 or range(rng,0.3,0.5)),
      height=o.height*(index==1 and 1 or range(rng,0.4,0.7)),
      color=shade(o.color,range(rng,-0.10,0.12))}
  end
  for index=1,pieces do
    local stone=stones[index]
    local group=makeRockPiece(rng,stone.size,stone.height,stone.x,stone.color,
      o.sectors,o.mergeChance,o.palette,stone.y)
    addMoss(group.facets,rng,o,true)
    group.edgeColor=o.edgeColor
    group.edgeWidth=o.edgeWidth
    item.rigidGroups[#item.rigidGroups+1]=group
  end
  addRubble(item,rng,o,true)
  item.shadowWidth=o.width*0.5
  item.selectY,item.selectRadius=0,o.width*0.6
end

-- A tulip from above: broad petals folded around a dark heart.
local function cupBloom(rng,o,size)
  local facets={}
  local count=scaled(5,3)
  for petal=1,count do
    addPetal(facets,rng,o.color,(petal-1)/count*tau+range(rng,-0.1,0.1),size*0.75,size*0.42,0,0)
  end
  for _,triangle in ipairs(makeLobe(rng,size*0.4,size*0.4,6,o.centerColor)) do facets[#facets+1]=triangle end
  return facets
end

-- A spike from above: small florets gathered in a knot.
local function clusterBloom(rng,o,size)
  local facets={}
  local count=scaled(7,4)
  for index=1,count do
    local angle,distance=index*2.4,size*0.35*math.sqrt(index/count)
    local x,y=math.cos(angle)*distance,math.sin(angle)*distance
    local r=size*range(rng,0.14,0.22)
    facet(facets,shade(o.color,range(rng,0.02,0.16)),x,y-r,x-r,y,x,y+r)
    facet(facets,shade(o.color,range(rng,-0.16,-0.02)),x,y-r,x,y+r,x+r,y)
  end
  return facets
end

local topBlooms={
  daisy=function(rng,o,size) return daisyBloom(rng,o,size,false) end,
  star=function(rng,o,size) return daisyBloom(rng,o,size,true) end,
  lotus=function(rng,o,size) return daisyBloom(rng,o,size*1.1,false) end,
  puff=puffBloom, tulip=cupBloom, spike=clusterBloom,
}

local function makeTopFlower(rng,o,item)
  local count=math.max(1,math.min(o.flowers,7))
  local function spot(index)
    local angle,distance=index*2.399,count==1 and 0 or o.spread*0.42*math.sqrt(index/count)
    return math.cos(angle)*distance,math.sin(angle)*distance
  end
  -- A rosette of leaves on the ground under each stem first, then every bloom at its stem's height.
  for index=1,count do
    local x,y=spot(index)
    local from=#item.static+1
    local leaves=math.max(2,math.min(o.leaves*2,8))
    for leaf=1,leaves do
      local length=o.bloomSize*o.leafSize*range(rng,0.7,1.0)
      addPetal(item.static,rng,o.stemColor,(leaf-1)/leaves*tau+range(rng,-0.2,0.2),length,length*0.28,x,y)
    end
    setHeights(item.static,from,1)
  end
  local styles={"daisy","star","lotus","tulip","spike","puff"}
  for index=1,count do
    local x,y=spot(index)
    local size=o.bloomSize*range(rng,0.82,1.12)
    local style=o.style=="mixed" and styles[rng:random(1,#styles)] or o.style
    local from=#item.static+1
    appendTranslatedFacets(item.static,topBlooms[style](rng,o,size),x,y)
    local height = o.height * range(rng, 0.68, 1.0)
    setHeights(item.static, from, height)
    support(item, o.stemColor, x, y, 0, height, o.stemWidth, 0.65)
    for facetIndex=from,#item.static do item.static[facetIndex].material=4 end
  end
  local size=recenter(item)
  item.shadowWidth=size*0.4
  item.selectY,item.selectRadius=0,size*0.5
end

local function makeTopMineral(rng,o,item)
  -- The cluster's own shape first, before the host rock and rubble, whose counts follow the detail:
  -- otherwise the crystals would point elsewhere at another detail.
  local count=math.max(1,math.min(o.crystals,7))
  local styles={"pointed","prism","diamond"}
  local crystals={}
  local turn=range(rng,0,tau)
  for index=1,count do
    -- The first crystal stands tallest and straightest in the middle; the others lean out around it.
    local middle=index==1
    -- The same three shapes the side view builds: pointed ones are slender and reach further,
    -- prisms are stout and stand up, diamonds sit between the two.
    local style=o.style=="mixed" and styles[rng:random(1,#styles)] or o.style
    local slim=style=="pointed" and 0.78 or style=="prism" and 1.18 or 1
    local lean=style=="pointed" and 1.35 or style=="prism" and 0.6 or 1
    -- A prism hardly leans, so it needs to start further out to stand clear of its neighbours.
    local spread=style=="prism" and 1.45 or 1
    crystals[index]={
      style=style,
      t=(index-1)/math.max(count,3),
      angle=turn+(index-1)*golden+range(rng,-0.12,0.12),
      height=o.height*range(rng,0.5,0.9)*(middle and 1.3 or 1),
      -- Its section across. Counted against a cluster of at least three, so that a cluster of one
      -- is a crystal with shards around it rather than one broad slab.
      radius=o.width/(math.max(count,3)+2)*range(rng,0.95,1.45)*slim*(middle and 1.25 or 1),
      -- How far it leans across the ground, as a share of its height: the middle one barely at all.
      tilt=(middle and range(rng,0,0.1) or range(rng,0.12,0.4))*lean,
      start=(middle and range(rng,0,o.width*0.04) or o.width*range(rng,0.1,0.26))*spread,
      tone=range(rng,-0.08,0.12),
    }
  end
  -- A cluster of one or two would read as a lone slab from up here, so smaller crystals crowd in
  -- around whatever the count asked for.
  for index=count+1,math.max(count,3) do
    crystals[index]={
      style=o.style=="mixed" and styles[rng:random(1,#styles)] or o.style,
      t=(index-1)/math.max(count,3),
      angle=turn+range(rng,0,tau),
      height=o.height*range(rng,0.25,0.5),
      radius=o.width*range(rng,0.07,0.12),
      tilt=range(rng,0.2,0.5),
      start=o.width*range(rng,0.22,0.4),
      tone=range(rng,-0.05,0.16),
    }
  end
  table.sort(crystals,function(a,b) return a.height<b.height end)
  -- The host rock takes on some of the crystals' colour, so what shows between them reads as the
  -- stone they grew out of instead of a hole in the cluster.
  local host={o.baseColor[1]*0.62+o.color[1]*0.38,o.baseColor[2]*0.62+o.color[2]*0.38,
    o.baseColor[3]*0.62+o.color[3]*0.38,o.baseColor[4] or 1}
  if o.baseVisible and o.baseHeight>0 then
    -- Small, so it frames the crystals rather than filling the middle.
    local base=makeRockPiece(rng,o.width*0.5,o.height*o.baseHeight,0,host,6,0.18,nil,0)
    addMoss(base.facets,rng,o,true)
    for _,triangle in ipairs(base.facets) do item.static[#item.static+1]=triangle end
  end
  addRubble(item,rng,o,true,host)
  -- Crystals seen from overhead: an upright one is little more than its head, a leaning one reaches
  -- out from the cluster on a body. They are drawn shortest first, so the tall ones stand over the
  -- rest.
  local rockTop=o.baseVisible and o.height*o.baseHeight*0.7 or 0
  for _,crystal in ipairs(crystals) do
    local c,sn=math.cos(crystal.angle),math.sin(crystal.angle)
    local px,py=-sn,c
    local radius=crystal.radius
    local footX,footY=c*crystal.start,sn*crystal.start
    local reach=crystal.height*crystal.tilt
    local headX,headY=footX+c*reach,footY+sn*reach
    local top=rockTop+crystal.height
    local color=shade(walk(o.color,crystal.t or 0,0.07),crystal.tone)
    -- The body, running from the crystal's foot to its head, and only where it leans far enough to
    -- show one from up here.
    if reach>radius*0.35 then
      local left=Lighting.newFacet({footX+px*radius,footY+py*radius,
        headX+px*radius*0.72,headY+py*radius*0.72,headX,headY,footX,footY},shade(color,0.06),
        Lighting.unit(px*0.8+c*0.2,py*0.8+sn*0.2,1))
      left.heights={rockTop,top*0.85,top*0.85,rockTop}
      item.static[#item.static+1]=left
      local right=Lighting.newFacet({footX,footY,headX,headY,
        headX-px*radius*0.72,headY-py*radius*0.72,footX-px*radius,footY-py*radius},shade(color,-0.13),
        Lighting.unit(-px*0.8+c*0.2,-py*0.8+sn*0.2,1))
      right.heights={rockTop,top*0.85,top*0.85,rockTop}
      item.static[#item.static+1]=right
    end
    -- The head: a six-sided section, longer the way the crystal leans, cut into three faces so it
    -- catches the light like a gem instead of reading as one flat cap.
    local head={}
    -- A pointed head draws out to a long narrow section, a prism's stays near a regular six-sided
    -- one, and a diamond's falls between them.
    local narrow=crystal.style=="pointed" and 0.34 or crystal.style=="prism" and 0.12 or 0.22
    for corner=1,6 do
      local a=crystal.angle+(corner-0.5)/6*tau
      local along=(1-narrow)+narrow*math.abs(math.cos(a-crystal.angle))
      head[corner]={headX+math.cos(a)*radius*along,headY+math.sin(a)*radius*along}
    end
    -- A prism's faces sit closer in tone; the other two catch the light harder.
    local faces=crystal.style=="prism" and {{1,2,3,0.22},{3,4,5,0.03},{5,6,1,-0.1}}
      or {{1,2,3,0.34},{3,4,5,0.06},{5,6,1,-0.16}}
    for _,face in ipairs(faces) do
      local first,middle,last=head[face[1]],head[face[2]],head[face[3]]
      local outX,outY=(first[1]+last[1])*0.5-headX,(first[2]+last[2])*0.5-headY
      local piece=Lighting.newFacet({headX,headY,first[1],first[2],middle[1],middle[2],last[1],last[2]},
        shade(color,face[4]),Lighting.unit(outX/radius*0.4,outY/radius*0.4,1))
      piece.heights={top,top*0.97,top*0.96,top*0.97}
      item.static[#item.static+1]=piece
    end
  end
  -- Chips broken off around the cluster, more of them at a higher detail.
  for _=1,scaled(3,0) do
    local angle,distance=range(rng,0,tau),o.width*range(rng,0.2,0.45)
    local x,y=math.cos(angle)*distance,math.sin(angle)*distance
    local radius=o.width*range(rng,0.04,0.075)
    local chip={}
    for corner=1,5 do
      local a=angle+(corner-0.5)/5*tau
      chip[#chip+1]=x+math.cos(a)*radius
      chip[#chip+1]=y+math.sin(a)*radius
    end
    local height=rockTop+radius*1.6
    local piece=Lighting.newFacet(chip,shade(o.color,range(rng,-0.04,0.22)),0,0,1)
    piece.heights={height,height,height,height,height}
    item.static[#item.static+1]=piece
  end
  local size=recenter(item)
  item.shadowWidth=size*0.35
  item.selectY,item.selectRadius=0,size*0.5
end

-- Undergrowth: grass, ferns, mushrooms, logs and stumps, cacti and ground cover, each from the side
-- and from above.
local unpack=table.unpack or unpack

-- A lit oval fanned from its middle, each wedge toned by how it faces the light from the upper
-- left. `rotation` turns it; from above, `middle` and `rim` are its heights.
oval=function(list,color,cx,cy,rx,ry,rotation,count,strength,middle,rim)
  local c,s=math.cos(rotation),math.sin(rotation)
  local points={}
  for index=1,count do
    local a=(index-1)/count*tau
    local ex,ey=math.cos(a)*rx,math.sin(a)*ry
    points[index]={cx+ex*c-ey*s,cy+ex*s+ey*c}
  end
  for index=1,count do
    local p,q=points[index],points[index%count+1]
    local facing=math.atan2((p[2]+q[2])*0.5-cy,(p[1]+q[1])*0.5-cx)
    facet(list,shade(color,strength*math.cos(facing+2.36)),cx,cy,p[1],p[2],q[1],q[2])
    if middle then list[#list].heights={middle,rim,rim} end
  end
end

-- A five-petalled flower facing the viewer, for cacti.
local function smallBloom(list,rng,color,x,y,r,height)
  for petal=1,5 do
    local a=(petal-1)/5*tau-math.pi*0.5
    facet(list,shade(color,range(rng,-0.1,0.16)),x,y,x+math.cos(a-0.6)*r*0.55,y+math.sin(a-0.6)*r*0.55,
      x+math.cos(a)*r,y+math.sin(a)*r,x+math.cos(a+0.6)*r*0.55,y+math.sin(a+0.6)*r*0.55)
    if height then list[#list].heights={height,height,height,height} end
    list[#list].material=4
  end
end

-- An upright ribbed column from `bottom` up to `top`, lit on its left, with a round top.
local function column(list,color,x0,x1,bottom,top)
  local w=x1-x0
  for _,rib in ipairs({{0,0.25,0.2},{0.25,0.5,0.08},{0.5,0.75,-0.05},{0.75,1,-0.2}}) do
    facet(list,shade(color,rib[3]),x0+w*rib[1],bottom,x0+w*rib[2],bottom,x0+w*rib[2],top,x0+w*rib[1],top)
  end
  local cx=(x0+x1)*0.5
  local points={}
  for k=0,6 do
    local a=math.pi+k/6*math.pi
    points[#points+1]={cx+math.cos(a)*w*0.5,top+math.sin(a)*w*0.5}
  end
  for k=1,6 do
    facet(list,shade(color,0.2-0.36*(k-0.5)/6),cx,top,points[k][1],points[k][2],points[k+1][1],points[k+1][2])
  end
end

-- A saguaro arm from the side: a tube that leaves the trunk, turns up through a quarter circle and
-- rises to a round top, each half lit by the way it faces.
local function saguaroArm(list,color,trunkWidth,arm)
  local side,w,r=arm.side,arm.width,arm.radius
  local cx,cy=side*trunkWidth*0.3,-(arm.y+r)
  local path={}
  local steps=scaled(5,3)
  for k=0,steps do
    local a=k/steps*math.pi*0.5
    path[#path+1]={cx+side*math.sin(a)*r,cy+math.cos(a)*r}
  end
  path[#path+1]={cx+side*r,-arm.top+w*0.5}
  -- Normals averaged at each joint, so neighbouring segments meet without notches.
  local normals={}
  for k=1,#path do
    local a,b=path[math.max(1,k-1)],path[math.min(#path,k+1)]
    local dx,dy=b[1]-a[1],b[2]-a[2]
    local d=math.max(0.001,math.sqrt(dx*dx+dy*dy))
    normals[k]={-dy/d*w*0.5,dx/d*w*0.5}
  end
  for k=1,#path-1 do
    local p,q,np,nq=path[k],path[k+1],normals[k],normals[k+1]
    for _,half in ipairs({1,-1}) do
      local hx,hy=(np[1]+nq[1])*0.5*half,(np[2]+nq[2])*0.5*half
      local tone=math.max(-1,math.min(1,-(hx+hy)*0.7/(w*0.5)))*0.18
      facet(list,shade(color,tone),p[1],p[2],q[1],q[2],q[1]+nq[1]*half,q[2]+nq[2]*half,p[1]+np[1]*half,p[2]+np[2]*half)
    end
  end
  local tx,ty=path[#path][1],path[#path][2]
  for k=1,6 do
    local a0,a1=math.pi+(k-1)/6*math.pi,math.pi+k/6*math.pi
    facet(list,shade(color,0.2-0.36*(k-0.5)/6),tx,ty,tx+math.cos(a0)*w*0.5,ty+math.sin(a0)*w*0.5,
      tx+math.cos(a1)*w*0.5,ty+math.sin(a1)*w*0.5)
  end
end

-- A ribbed disc seen from above, `height` high in the middle.
local function ribbedDisc(list,color,cx,cy,radius,height,ribs)
  local count=ribs*2
  local points={}
  for k=1,count do
    local a=(k-1)/count*tau
    local r=radius*(k%2==1 and 1 or 0.84)
    points[k]={cx+math.cos(a)*r,cy+math.sin(a)*r}
  end
  for k=1,count do
    local p,q=points[k],points[k%count+1]
    local facing=math.atan2((p[2]+q[2])*0.5-cy,(p[1]+q[1])*0.5-cx)
    facet(list,shade(color,0.2*math.cos(facing+2.36)+(k%2==0 and -0.05 or 0.05)),cx,cy,p[1],p[2],q[1],q[2])
    list[#list].heights={height,height*0.88,height*0.88}
  end
end

local function makeGrass(rng,o,item)
  local plant={facets={},height=o.height,phase=range(rng,0,tau),flex=o.windFlex}
  local count=scaled(o.blades,3)
  local blades={}
  for index=1,count do
    blades[index]={t=count==1 and 0.5 or (index-1)/(count-1),depth=rng:random()}
  end
  -- Blades further back are drawn first, and darker.
  table.sort(blades,function(a,b) return a.depth<b.depth end)
  for _,blade in ipairs(blades) do
    local t=blade.t
    local baseX=(t-0.5)*o.width*0.6+range(rng,-o.width*0.05,o.width*0.05)
    local height=o.height*range(rng,0.55,1)*(0.72+0.28*math.sin(t*math.pi))
    local lean=(t-0.5)*o.width*0.55+range(rng,-o.width*0.1,o.width*0.1)
    local w=math.max(1,o.width*0.04)*range(rng,0.8,1.25)
    local midX,midY=baseX+lean*0.3,-height*0.55
    local tone=range(rng,-0.1,0.1)-(1-blade.depth)*0.12
    facet(plant.facets,shade(o.color,tone),baseX-w,0,baseX+w,0,midX+w*0.7,midY,midX-w*0.7,midY)
    facet(plant.facets,shade(o.color,tone+0.16),midX-w*0.7,midY,midX+w*0.7,midY,baseX+lean,-height)
  end
  item.flexible[#item.flexible+1]=plant
  item.shadowWidth=o.width*0.42
  item.selectY=-o.height*0.5
  item.selectRadius=math.max(o.width,o.height)*0.6
end

-- Grass from above: blades radiating from the tuft, rising and arching back down to their tips.
local function makeTopGrass(rng,o,item)
  local count=scaled(o.blades,3)
  local blades={}
  for index=1,count do
    blades[index]={angle=(index-1)*golden+range(rng,-0.12,0.12),length=math.max(o.width,o.height)*0.6*range(rng,0.5,1),
      height=o.height*range(rng,0.55,1)}
  end
  table.sort(blades,function(a,b) return a.height<b.height end)
  for _,blade in ipairs(blades) do
    local c,s=math.cos(blade.angle),math.sin(blade.angle)
    local px,py=-s,c
    local w=math.max(1,o.width*0.045)
    local bx,by=c*o.width*0.06,s*o.width*0.06
    local mx,my=c*blade.length*0.5,s*blade.length*0.5
    local h=blade.height
    facet(item.static,shade(o.color,range(rng,-0.12,0.14)),bx+px*w,by+py*w,mx+px*w*0.8,my+py*w*0.8,
      c*blade.length,s*blade.length,mx-px*w*0.8,my-py*w*0.8,bx-px*w,by-py*w)
    item.static[#item.static].heights={h*0.2,h*0.9,h*0.6,h*0.9,h*0.2}
  end
  item.shadowWidth=o.width*0.4
  item.selectY,item.selectRadius=0,o.width*0.55
end

-- A point along a fern frond from the side: `s` runs from the root (0) to the tip (1).
local function frondPoint(angle,length,droop,spread,s)
  local x=math.sin(angle)*length*s*spread
  local y=-math.cos(angle)*length*s+droop*length*s*s
  return x,math.min(y,-0.5)
end

local function makeFern(rng,o,item)
  local plant={facets={},height=o.height,phase=range(rng,0,tau),flex=o.windFlex}
  local count=scaled(o.fronds,3)
  local fronds={}
  for index=1,count do
    local t=count==1 and 0.5 or (index-1)/(count-1)
    fronds[index]={angle=(t-0.5)*2.5+range(rng,-0.12,0.12)}
  end
  -- Outer fronds first, so the upright ones in the middle stand in front.
  table.sort(fronds,function(a,b) return math.abs(a.angle)>math.abs(b.angle) end)
  local spread=o.width/(o.height*1.6)
  local leaflets=scaled(7,3)
  for _,frond in ipairs(fronds) do
    local length=o.height*range(rng,0.9,1.15)*(0.75+0.25*math.cos(frond.angle))
    local droop=0.25+math.abs(frond.angle)*0.35
    local tone=-math.abs(frond.angle)*0.08
    local sx,sy=frondPoint(frond.angle,length,droop,spread,0.1)
    facet(plant.facets,shade(o.color,-0.3),-1,0,1,0,sx+0.6,sy,sx-0.6,sy)
    for k=1,leaflets do
      local s0,s1=0.1+(k-1)/leaflets*0.9,0.1+k/leaflets*0.9
      local x0,y0=frondPoint(frond.angle,length,droop,spread,s0)
      local x1,y1=frondPoint(frond.angle,length,droop,spread,s1)
      local dx,dy=x1-x0,y1-y0
      local d=math.max(0.001,math.sqrt(dx*dx+dy*dy))
      local px,py=-dy/d,dx/d
      local size=length*0.2*(1-s0*0.7)
      local mx,my=(x0+x1)*0.5+dx*0.3,(y0+y1)*0.5+dy*0.3
      for _,side in ipairs({1,-1}) do
        local upper=py*side<0
        facet(plant.facets,shade(o.color,tone+(upper and 0.12 or -0.1)+range(rng,-0.04,0.04)),
          x0,y0,mx+px*size*side,my+py*size*side,x1,y1)
      end
    end
  end
  item.flexible[#item.flexible+1]=plant
  item.shadowWidth=o.width*0.42
  item.selectY=-o.height*0.45
  item.selectRadius=math.max(o.width,o.height)*0.6
end

-- A fern from above: fronds curving out from the crown, highest part way along and drooping to
-- their tips.
local function makeTopFern(rng,o,item)
  local count=scaled(o.fronds,3)
  local leaflets=scaled(7,3)
  local turn=range(rng,0,tau)
  for index=1,count do
    local angle=turn+(index-1)/count*tau+range(rng,-0.2,0.2)
    local length=o.width*0.5*range(rng,0.75,1)
    local bend=range(rng,-0.25,0.25)
    local c,s=math.cos(angle),math.sin(angle)
    local function at(t)
      local along,across=length*t,length*bend*t*t
      return c*along-s*across,s*along+c*across,o.height*math.min(1,3.2*t*(1-t)+0.15)
    end
    local rootX, rootY, rootHeight = at(0.08)
    support(item, o.color, 0, 0, 0, rootHeight, o.width * 0.012, 0.65, rootX, rootY)
    for k=1,leaflets do
      local t0,t1=0.08+(k-1)/leaflets*0.92,0.08+k/leaflets*0.92
      local x0,y0,h0=at(t0)
      local x1,y1,h1=at(t1)
      local dx,dy=x1-x0,y1-y0
      local d=math.max(0.001,math.sqrt(dx*dx+dy*dy))
      local px,py=-dy/d,dx/d
      local size=length*0.2*(1-t0*0.7)
      local mx,my=(x0+x1)*0.5+dx*0.3,(y0+y1)*0.5+dy*0.3
      for _,side in ipairs({1,-1}) do
        facet(item.static,shade(o.color,side*0.1+range(rng,-0.05,0.05)),x0,y0,mx+px*size*side,my+py*size*side,x1,y1)
        item.static[#item.static].heights={h0,(h0+h1)*0.42,h1}
      end
    end
  end
  item.shadowWidth=o.width*0.4
  item.selectY,item.selectRadius=0,o.width*0.55
end

-- A mushroom cap's outline from the left rim over the top to the right rim.
local function capPoints(style,x,y,w,h,count)
  local points={}
  for k=0,count do
    local t=k/count
    local lift
    if style=="cone" then lift=(1-math.abs(t*2-1))^1.1
    elseif style=="flat" then lift=math.sin(t*math.pi)^0.35
    else lift=math.sin(t*math.pi)^0.8 end
    points[#points+1]={x+(t-0.5)*w,y-lift*h}
  end
  return points
end

local function capHeight(style,w)
  return w*(style=="flat" and 0.28 or style=="cone" and 0.7 or 0.5)
end

local function makeMushroom(rng,o,item)
  local count=math.max(1,math.min(o.caps,5))
  local caps={}
  for index=1,count do
    local size=index==1 and 1 or range(rng,0.45,0.75)
    local side=index%2==0 and 1 or -1
    caps[index]={size=size,x=index==1 and 0 or side*o.width*range(rng,0.45,0.8)*(0.6+index*0.15),
      height=o.height*size*range(rng,0.9,1.1),lean=range(rng,-0.12,0.12)}
  end
  -- Smaller caps behind the big one.
  table.sort(caps,function(a,b) return a.size<b.size end)
  local segments=scaled(8,4)
  for _,cap in ipairs(caps) do
    local w=o.width*cap.size
    local capH=capHeight(o.style,w)
    local rimY=-(cap.height-capH*0.5)
    local sw=w*0.14
    local topX=cap.x+cap.lean*cap.height
    facet(item.static,shade(o.stemColor,0.1),cap.x-sw*1.15,0,cap.x,0,topX,rimY,topX-sw*0.8,rimY)
    facet(item.static,shade(o.stemColor,-0.14),cap.x,0,cap.x+sw*1.15,0,topX+sw*0.8,rimY,topX,rimY)
    -- The gills under the rim.
    facet(item.static,shade(o.stemColor,-0.32),topX-w*0.5,rimY,topX+w*0.5,rimY,topX+w*0.22,rimY+capH*0.16,
      topX-w*0.22,rimY+capH*0.16)
    local arc=capPoints(o.style,topX,rimY,w,capH,segments)
    local cx,cy=topX,rimY-capH*0.2
    facet(item.static,shade(o.color,-0.18),arc[1][1],arc[1][2],arc[#arc][1],arc[#arc][2],cx,cy)
    for k=1,#arc-1 do
      local t=(k-0.5)/(#arc-1)
      facet(item.static,shade(o.color,0.22-0.42*t+range(rng,-0.04,0.04)),cx,cy,arc[k][1],arc[k][2],
        arc[k+1][1],arc[k+1][2])
    end
    if o.spots then
      for _=1,scaled(3,1) do
        local k=math.max(1,math.min(#arc,math.floor(range(rng,0.2,0.8)*(#arc-1)+1.5)))
        local sx,sy=cx+(arc[k][1]-cx)*0.6,cy+(arc[k][2]-cy)*0.6
        local r=w*range(rng,0.05,0.08)
        facet(item.static,shade(o.spotColor,0.05),sx,sy-r,sx-r,sy,sx,sy+r*0.8,sx+r,sy)
      end
    end
  end
  item.shadowWidth=o.width*(count>1 and 0.75 or 0.5)
  item.selectY=-o.height*0.5
  item.selectRadius=math.max(o.width,o.height)*0.7
end

local function makeTopMushroom(rng,o,item)
  local count=math.max(1,math.min(o.caps,5))
  local caps={}
  for index=1,count do
    local angle=index*2.4+range(rng,-0.3,0.3)
    local distance=index==1 and 0 or o.width*range(rng,0.5,0.8)
    caps[index]={size=index==1 and 1 or range(rng,0.45,0.75),x=math.cos(angle)*distance,y=math.sin(angle)*distance}
  end
  table.sort(caps,function(a,b) return a.size<b.size end)
  for _,cap in ipairs(caps) do
    local w=o.width*cap.size
    local capH=capHeight(o.style,w)
    local base=o.height*cap.size-capH
    support(item, o.stemColor, cap.x, cap.y, 0, base + capH * 0.6, w * 0.14, 0.75)
    appendTranslatedFacets(item.static,makeLobe(rng,w,w,8,o.color,{base=base,thickness=capH}),cap.x,cap.y)
    -- A pale crown where the cap is highest, so it reads as a cap rather than a stone.
    oval(item.static,shade(o.color,0.28),cap.x-w*0.06,cap.y-w*0.06,w*0.2,w*0.2,0,6,0.08,base+capH+0.5,base+capH+0.5)
    if o.spots then
      for _=1,scaled(4,1) do
        local a,d=range(rng,0,tau),w*range(rng,0.08,0.32)
        local sx,sy=cap.x+math.cos(a)*d,cap.y+math.sin(a)*d
        local r=w*range(rng,0.05,0.08)
        local top=base+capH
        facet(item.static,shade(o.spotColor,0.05),sx,sy-r,sx-r,sy,sx,sy+r,sx+r,sy)
        item.static[#item.static].heights={top,top,top,top}
      end
    end
  end
  local size=recenter(item)
  item.shadowWidth=size*0.4
  item.selectY,item.selectRadius=0,size*0.55
end

local function makeStump(rng,o,item)
  local w,h=o.width,o.height
  local ry=w*0.16
  -- Roots flaring into the ground.
  for _,side in ipairs({-1,1}) do
    facet(item.static,shade(o.color,side<0 and 0.02 or -0.22),side*w*0.5,0,side*w*0.5,-h*0.35,side*w*0.78,0)
  end
  for _,band in ipairs({{-0.5,-0.18,0.14},{-0.18,0.18,-0.02},{0.18,0.5,-0.2}}) do
    facet(item.static,shade(o.color,band[3]+range(rng,-0.04,0.04)),band[1]*w,0,band[2]*w,0,
      band[2]*w,-h+range(rng,-h*0.04,h*0.04),band[1]*w,-h+range(rng,-h*0.04,h*0.04))
  end
  -- The cut top: bark rim, then the rings of the wood.
  for ring,share in ipairs({1,0.8,0.52,0.24}) do
    local points={}
    for k=1,12 do
      local a=(k-1)/12*tau
      points[#points+1]=math.cos(a)*w*0.5*share
      points[#points+1]=-h+math.sin(a)*ry*share
    end
    local color=ring==1 and shade(o.color,0.08) or shade(o.woodColor,({0,0.08,-0.06,-0.16})[ring])
    facet(item.static,color,unpack(points))
  end
  item.shadowWidth=w*0.6
  item.selectY=-h*0.5
  item.selectRadius=math.max(w,h)*0.7
end

local function makeLog(rng,o,item)
  if o.style=="stump" then return makeStump(rng,o,item) end
  local length,r=o.width,o.height*0.5
  local segments=scaled(5,2)
  local left,right=-length*0.5+r*0.45,length*0.5-r*0.45
  -- Three bands along the log, lit on top, with a bumpy line of bark between segments.
  local levels={}
  for i=0,segments do
    local jitter=(i>0 and i<segments) and range(rng,-r*0.08,r*0.08) or 0
    levels[i]={-2*r+jitter,-1.3*r+jitter*0.5,-0.6*r+jitter*0.3,0}
  end
  local tones={0.16,0,-0.2}
  for i=0,segments-1 do
    local x0,x1=mix(left,right,i/segments),mix(left,right,(i+1)/segments)
    for band=1,3 do
      facet(item.static,shade(o.color,tones[band]+range(rng,-0.05,0.05)),
        x0,levels[i][band],x1,levels[i+1][band],x1,levels[i+1][band+1],x0,levels[i][band+1])
    end
  end
  -- The far end, rounded bark; the near end, cut wood with its rings.
  local cap={}
  for k=0,6 do
    local a=-math.pi*0.5+k/6*math.pi
    cap[#cap+1]=left-math.cos(a)*r*0.45
    cap[#cap+1]=-r+math.sin(a)*r
  end
  facet(item.static,shade(o.color,-0.08),unpack(cap))
  for ring,share in ipairs({1,0.62,0.28}) do
    local points={}
    for k=1,10 do
      local a=(k-1)/10*tau
      points[#points+1]=right+math.cos(a)*r*0.45*share
      points[#points+1]=-r+math.sin(a)*r*share
    end
    facet(item.static,shade(o.woodColor,({0.06,-0.1,-0.22})[ring]),unpack(points))
  end
  for _=1,math.floor(o.moss*segments*2+0.5) do
    local x,a=range(rng,left,right-r*0.5),range(rng,length*0.05,length*0.12)
    local y=-2*r
    facet(item.static,shade(o.mossColor,range(rng,0,0.14)),x-a,y+r*0.12,x-a*0.35,y-r*0.2,x+a*0.4,y-r*0.16,x+a,y+r*0.12)
    item.static[#item.static].material=3
  end
  item.shadowWidth=length*0.5
  item.selectY=-r
  item.selectRadius=length*0.55
end

local function rotatePoints(points,angle)
  local c,s=math.cos(angle),math.sin(angle)
  for k=1,#points-1,2 do
    local x,y=points[k],points[k+1]
    points[k],points[k+1]=x*c-y*s,x*s+y*c
  end
end

local function makeTopLog(rng,o,item)
  local from=#item.static+1
  if o.style=="stump" then
    local w,h=o.width,o.height
    support(item, o.color, 0, 0, 0, h, w * 0.55, 0.91)
    for index=1,4 do
      local a=index/4*tau+range(rng,-0.4,0.4)
      local c,s=math.cos(a),math.sin(a)
      facet(item.static,shade(o.color,-0.12),-s*w*0.14,c*w*0.14,s*w*0.14,-c*w*0.14,c*w*0.78,s*w*0.78)
      item.static[#item.static].heights={h*0.3,h*0.3,0}
    end
    for ring,share in ipairs({1,0.8,0.52,0.24}) do
      local color=ring==1 and shade(o.color,0.04) or shade(o.woodColor,({0,0.06,-0.08,-0.18})[ring])
      oval(item.static,color,0,0,w*0.5*share,w*0.5*share,0,12,ring==1 and 0.12 or 0.04,h,h)
    end
  else
    -- Lying on the ground: rounded bark along the top, lit on one side, with an end of cut wood.
    local length,r=o.width,o.height*0.5
    -- Which way it lies, drawn before anything whose count depends on the detail, so the log points
    -- the same way however finely it is built.
    local angle=range(rng,-0.6,0.6)
    local dx, dy = math.cos(angle) * length * 0.5, math.sin(angle) * length * 0.5
    support(item, o.color, -dx, -dy, r, r, r, 1, dx, dy)
    local segments=scaled(5,2)
    local left,right=-length*0.5,length*0.5
    for i=0,segments-1 do
      local x0,x1=mix(left,right,i/segments),mix(left,right,(i+1)/segments)
      local tone=range(rng,-0.05,0.05)
      facet(item.static,shade(o.color,0.12+tone),x0,-r,x1,-r,x1,0,x0,0)
      item.static[#item.static].heights={r*0.6,r*0.6,r*2,r*2}
      facet(item.static,shade(o.color,-0.16+tone),x0,0,x1,0,x1,r,x0,r)
      item.static[#item.static].heights={r*2,r*2,r*0.6,r*0.6}
    end
    facet(item.static,shade(o.woodColor,0.04),right,-r,right+r*0.3,-r*0.5,right+r*0.36,r*0.5,right,r)
    item.static[#item.static].heights={r,r,r,r}
    facet(item.static,shade(o.color,-0.1),left,r,left-r*0.3,r*0.5,left-r*0.36,-r*0.5,left,-r)
    item.static[#item.static].heights={r,r,r,r}
    for _=1,math.floor(o.moss*segments*2+0.5) do
      local x,a=range(rng,left+r,right-r),range(rng,length*0.05,length*0.1)
      facet(item.static,shade(o.mossColor,range(rng,0,0.14)),x-a,-r*0.1,x,-r*0.55,x+a,-r*0.05,x,r*0.3)
      item.static[#item.static].heights={r*2,r*2,r*2,r*2}
      item.static[#item.static].material=3
    end
    for index=from,#item.static do rotatePoints(item.static[index].points,angle) end
  end
  item.shadowWidth=o.width*0.45
  item.selectY,item.selectRadius=0,o.width*0.6
end

local function makeCactus(rng,o,item)
  local tw,h=o.width,o.height
  if o.style=="barrel" then
    -- A squat ribbed barrel: ribs narrow towards its sides, as on a cylinder, and it is highest in
    -- the middle.
    local w,bh=tw*2,h*0.45
    local ribs=scaled(7,4)
    local function edge(t) return math.cos(math.pi*(1-t))*w*0.5 end
    local function top(t) return -bh*(0.55+0.45*math.sin(t*math.pi)) end
    for k=1,ribs do
      local t0,t1=(k-1)/ribs,k/ribs
      local tone=0.18-0.36*(t0+t1)*0.5+(k%2==0 and -0.06 or 0.04)
      facet(item.static,shade(o.color,tone),edge(t0),0,edge(t1),0,edge(t1),top(t1),edge(t0),top(t0))
    end
    if o.bloom then
      for k=1,3 do smallBloom(item.static,rng,o.flowerColor,(k-2)*w*0.18,-bh*(k==2 and 1.02 or 0.95),w*0.09) end
    end
    item.shadowWidth=w*0.55
    item.selectY=-bh*0.5
    item.selectRadius=w*0.6
    return
  end
  if o.style=="prickly" then
    -- Prickly pear: oval pads, each sprouting from the rim of an earlier one. The seed picks how many
    -- pads there are, how round they are and where each sprouts, so every plant has its own shape.
    local ph=tw*range(rng,1.7,2.2)
    local roundness=range(rng,0.62,0.95)
    local count=math.max(1,math.min(math.floor(o.arms*2+1+rng:random(-1,2)),9))
    local pads={{x=range(rng,-tw*0.2,tw*0.2),y=-ph*0.48,rot=range(rng,-0.25,0.25),size=1}}
    for index=2,count do
      local parent=pads[rng:random(math.max(1,index-3),index-1)]
      -- Pads lean out but keep growing upwards, so a plant does not sprawl along the ground.
      local turn=range(rng,0.2,0.75)*(rng:random()<0.5 and -1 or 1)
      local rot=math.max(-0.9,math.min(0.9,parent.rot+turn))
      local size=parent.size*range(rng,0.62,0.92)
      local reach=ph*parent.size*0.46
      local ax=parent.x+math.sin(parent.rot+turn*0.8)*reach
      local ay=parent.y-math.cos(parent.rot+turn*0.8)*reach
      pads[index]={x=ax+math.sin(rot)*ph*size*0.42,y=math.min(ay-math.cos(rot)*ph*size*0.42,-ph*size*0.45),
        rot=rot,size=size}
    end
    for _,pad in ipairs(pads) do
      oval(item.static,shade(o.color,range(rng,-0.06,0.06)),pad.x,pad.y,ph*roundness*0.5*pad.size,ph*0.5*pad.size,
        pad.rot,scaled(10,6),0.2)
    end
    if o.bloom then
      for index=2,#pads do
        local pad=pads[index]
        if rng:random()<0.7 then
          smallBloom(item.static,rng,o.flowerColor,pad.x+math.sin(pad.rot)*ph*pad.size*0.5,
            pad.y-math.cos(pad.rot)*ph*pad.size*0.5,ph*0.12)
        end
      end
    end
    item.shadowWidth=ph*0.8
    item.selectY=-ph
    item.selectRadius=ph*1.1
    return
  end
  -- Saguaro: a ribbed trunk, with arms at staggered heights that curve up from its sides.
  local arms={}
  local firstSide=rng:random()<0.5 and -1 or 1
  for index=1,math.max(0,math.min(math.floor(o.arms),3)) do
    local radius=tw*range(rng,0.55,0.8)
    local y=h*range(rng,0.3,0.42)+(index-1)*h*0.1
    arms[index]={side=index%2==1 and firstSide or -firstSide,width=tw*range(rng,0.56,0.68),radius=radius,y=y,
      top=math.min(h*0.86,y+radius+h*range(rng,0.14,0.3))}
  end
  for _,arm in ipairs(arms) do saguaroArm(item.static,o.color,tw,arm) end
  column(item.static,o.color,-tw*0.5,tw*0.5,0,-h+tw*0.5)
  if o.bloom then smallBloom(item.static,rng,o.flowerColor,range(rng,-tw*0.1,tw*0.1),-h,tw*0.32) end
  item.shadowWidth=tw*(#arms>0 and 1.6 or 0.8)
  item.selectY=-h*0.5
  item.selectRadius=h*0.6
end

local function makeTopCactus(rng,o,item)
  local tw,h=o.width,o.height
  if o.style=="barrel" then
    support(item, o.color, 0, 0, 0, h * 0.4, tw * 0.8, 1.1)
    ribbedDisc(item.static,o.color,0,0,tw,h*0.45,scaled(9,5))
    if o.bloom then
      for k=1,4 do
        local a=k/4*tau+range(rng,-0.3,0.3)
        smallBloom(item.static,rng,o.flowerColor,math.cos(a)*tw*0.3,math.sin(a)*tw*0.3,tw*0.2,h*0.46)
      end
    end
  elseif o.style=="prickly" then
    -- Pads stand upright, so from above each is a slim oval; the seed scatters and turns them.
    local roundness=range(rng,0.62,0.95)
    local count=math.max(1,math.min(math.floor(o.arms*2+1+rng:random(-1,2)),9))
    local pads={}
    for index=1,count do
      local a=range(rng,0,tau)
      local d=index==1 and 0 or tw*range(rng,0.3,0.85)
      local size=index==1 and 1 or range(rng,0.6,0.9)
      pads[index]={x=math.cos(a)*d,y=math.sin(a)*d,rot=range(rng,0,math.pi),size=size,
        top=tw*2*size*(index==1 and 1 or range(rng,0.9,1.5))}
    end
    table.sort(pads,function(p,q) return p.top<q.top end)
    for _,pad in ipairs(pads) do
      support(item, o.color, pad.x, pad.y, 0, pad.top * 0.9, tw * 0.28 * pad.size, 1.1)
      oval(item.static,o.color,pad.x,pad.y,tw*0.85*roundness*pad.size,tw*0.26*pad.size,pad.rot,scaled(8,6),0.16,
        pad.top,pad.top*0.85)
      if o.bloom and rng:random()<0.5 then
        smallBloom(item.static,rng,o.flowerColor,pad.x,pad.y,tw*0.22,pad.top+1)
      end
    end
  else
    -- Arms from above: tubes out from the trunk, ending in the round tops where they turn upwards.
    local count=math.max(0,math.min(math.floor(o.arms),3))
    local turn=range(rng,0,tau)
    for index=1,count do
      local a=turn+(index-1)*tau/math.max(2,count)+range(rng,-0.4,0.4)
      local c,s=math.cos(a),math.sin(a)
      local w=tw*range(rng,0.56,0.68)
      local reach=tw*0.3+tw*range(rng,0.55,0.8)
      local armY=h*range(rng,0.3,0.45)
      local px,py=-s*w*0.5,c*w*0.5
      for _,half in ipairs({1,-1}) do
        local tone=math.max(-1,math.min(1,-(px+py)*half*0.7/(w*0.5)))*0.16
        facet(item.static,shade(o.color,tone),c*tw*0.3,s*tw*0.3,c*reach,s*reach,c*reach+px*half,s*reach+py*half,
          c*tw*0.3+px*half,s*tw*0.3+py*half)
        item.static[#item.static].heights={armY+w*0.5,armY+w*0.5,armY,armY}
      end
      local tip = h * range(rng, 0.6, 0.82)
      support(item, o.color, 0, 0, armY, armY, w * 0.5, 1, c * reach, s * reach)
      support(item, o.color, c * reach, s * reach, armY - w * 0.4, tip * 0.9, w * 0.5, 1)
      ribbedDisc(item.static,o.color,c*reach,s*reach,w*0.5,tip,scaled(6,4))
    end
    support(item, o.color, 0, 0, 0, h * 0.9, tw * 0.54, 1)
    ribbedDisc(item.static,o.color,0,0,tw*0.6,h,scaled(8,5))
    if o.bloom then smallBloom(item.static,rng,o.flowerColor,0,0,tw*0.4,h+1) end
  end
  item.shadowWidth=tw*(o.style=="saguaro" and 1.2 or 0.9)
  item.selectY,item.selectRadius=0,tw*1.4
end

local function coverColor(rng,o)
  if o.palette then return o.palette[rng:random(1,#o.palette)] end
  return shade(o.color,range(rng,-0.12,0.12))
end

-- Ground cover: many small low things spread over a patch, `width` across and, from the side,
-- `height` deep.
local function makeGroundCover(rng,o,item,top)
  local count=scaled(o.count,3)
  local spots={}
  for index=1,count do
    if top then
      local a,d=range(rng,0,tau),o.width*0.5*math.sqrt(rng:random())
      spots[index]={x=math.cos(a)*d,y=math.sin(a)*d}
    else
      spots[index]={x=range(rng,-o.width*0.5,o.width*0.5),y=-o.height*rng:random()}
    end
  end
  table.sort(spots,function(a,b) return a.y<b.y end)
  -- From the side everything lies flat, so it is squashed to a sliver of its size.
  local flat=top and 1 or 0.45
  for _,spot in ipairs(spots) do
    local from=#item.static+1
    local color=coverColor(rng,o)
    local x,y=spot.x,spot.y
    if o.style=="moss" then
      local w=o.width*range(rng,0.14,0.26)
      appendTranslatedFacets(item.static,makeLobe(rng,w,w*flat,6,color,top and {base=0,thickness=w*0.25} or nil),x,y)
    elseif o.style=="pebbles" then
      local w=o.width*range(rng,0.07,0.14)
      local piece=makeRockPiece(rng,w,w*0.6,x,color,5,0.6,nil,top and y or nil)
      if top then
        for _,triangle in ipairs(piece.facets) do item.static[#item.static+1]=triangle end
      else
        appendTranslatedFacets(item.static,piece.facets,0,y)
      end
    elseif o.style=="leaves" then
      local r=o.width*range(rng,0.04,0.07)
      local a=range(rng,0,tau)
      local c,s=math.cos(a),math.sin(a)
      local function at(u,v) return x+u*c-v*s,y+(u*s+v*c)*flat end
      local ax,ay=at(r,0)
      local bx,by=at(0,r*0.45)
      local cx,cy=at(-r,0)
      local dx,dy=at(0,-r*0.45)
      facet(item.static,shade(color,0.1),ax,ay,bx,by,cx,cy)
      facet(item.static,shade(color,-0.1),ax,ay,cx,cy,dx,dy)
    else
      local r=o.width*range(rng,0.035,0.055)
      local turn=range(rng,0,tau)
      for leaf=1,3 do
        local a=turn+(leaf-1)/3*tau
        oval(item.static,color,x+math.cos(a)*r*0.9,y+math.sin(a)*r*0.9*flat,r,r*flat,0,6,0.14)
      end
    end
    if top then setHeights(item.static,from,1.5) end
  end
  -- Preserve the relief for Scene3D. The flat 2D shadow still sits under the cover.
  if top then
    for _,piece in ipairs(item.static) do
      piece.relief = piece.heights
      piece.heights = nil
    end
  end
  item.shadowWidth=o.width*0.45
  item.selectY=top and 0 or -o.height*0.5
  item.selectRadius=o.width*0.55
end

local topBuilders={
  bush=makeTopBush, flower=makeTopFlower, rock=makeTopRock, mineral=makeTopMineral,
  grass=makeTopGrass, fern=makeTopFern, mushroom=makeTopMushroom, log=makeTopLog, cactus=makeTopCactus,
  groundcover=function(rng,o,item) makeGroundCover(rng,o,item,true) end,
}

local builders={
  bush=makeBush, flower=makeFlower, rock=makeRock, mineral=makeMineral,
  grass=makeGrass, fern=makeFern, mushroom=makeMushroom, log=makeLog, cactus=makeCactus,
  groundcover=makeGroundCover,
}

function Nature.new(kind,options)
  local o=normalize(kind,options)
  activeDetail=o.detail
  local self=setmetatable({
    kind=kind,name=o.name,seed=o.seed,scale=o.scale,
    shadow=o.shadow,
    static={},animated={},flexible={},
    rigidGroups={},
  },Nature)
  self.view,self.style=o.view,o.style
  local build=o.view=="top" and topBuilders[kind] or builders[kind]
  build(love.math.newRandomGenerator(o.seed),o,self)
  -- Shaped once everything is built, so facets from different builders that meet form one part.
  Lighting.shape(self.static)
  for _,group in ipairs(self.animated) do Lighting.shape(group.facets) end
  for _,group in ipairs(self.flexible) do Lighting.shape(group.facets) end
  for _,group in ipairs(self.rigidGroups) do Lighting.shape(group.facets) end
  -- The tallest point, which wind in top view sways by its full lean.
  local maxHeight=1
  for _,list in ipairs({{facets=self.static},self.rigidGroups}) do
    for _,group in ipairs(list.facets and {list} or list) do
      for _,item in ipairs(group.facets) do
        for _,h in ipairs(item.heights or {}) do maxHeight=math.max(maxHeight,h) end
      end
    end
  end
  self.maxHeight=maxHeight
  return self
end

-- Recolours every facet for a unit light direction. The renderer calls this whenever its light
-- differs from the one the asset was last lit by.
-- A mesh for the static facets and one per group, built on first draw; the material lights them
-- on the GPU, so they never change afterwards.
-- What each kind is made of, for seasons and snow (see Meshes.build): flowers, grass and clover
-- or moss are herbs, ferns evergreen, bush lobes broadleaf foliage, and the rest wood or stone.
-- Blooms and moss tag their own facets.
local materials={flower=3,grass=3,fern=2}
local function staticMaterial(self)
  if self.kind=="bush" and self.view=="top" then return 1 end
  if self.kind=="groundcover" and (self.style=="clover" or self.style=="moss") then return 3 end
  return materials[self.kind] or 0
end

function Nature:buildMeshes()
  local material=staticMaterial(self)
  self.staticMesh=Meshes.build({{self.static,0,0,material}})
  for _,group in ipairs(self.rigidGroups) do group.mesh=Meshes.build({{group.facets,0,0,0}}) end
  for _,group in ipairs(self.flexible) do group.mesh=Meshes.build({{group.facets,0,0,material}}) end
  for _,group in ipairs(self.animated) do group.mesh=Meshes.build({{group.facets,0,0,1}}) end
  self.meshesBuilt=true
end

-- How many triangles the asset draws.
function Nature:triangleCount()
  local parts={{self.static}}
  for _,list in ipairs({self.rigidGroups,self.flexible,self.animated}) do
    for _,group in ipairs(list) do parts[#parts+1]={group.facets} end
  end
  return Meshes.triangles(parts)
end

-- Left, top, right and bottom around the asset's base, at its own scale and before any wind,
-- for callers that skip drawing what is off screen.
function Nature:bounds()
  if not self.boundsCache then
    local parts={{self.static}}
    for _,group in ipairs(self.rigidGroups) do parts[#parts+1]={group.facets} end
    for _,group in ipairs(self.flexible) do parts[#parts+1]={group.facets} end
    for _,group in ipairs(self.animated) do parts[#parts+1]={group.facets,group.x,group.y} end
    local left,top,right,bottom=Meshes.bounds(parts)
    self.boundsCache={left*self.scale,top*self.scale,right*self.scale,bottom*self.scale}
  end
  local cache=self.boundsCache
  return cache[1],cache[2],cache[3],cache[4]
end

-- Still air sways evenly both ways; a wind direction leans downwind and gusts push further.
local function windSway(wave,rendering)
  local direction=rendering and rendering.windDirection or 0
  return wave*(1-math.abs(direction))+direction*(1+0.45*wave)
end

-- Kinds that sway in the wind from above; stone, wood and cacti stay still.
swaying={bush=true,flower=true,grass=true,fern=true}

-- A flat ellipse from the side; from above, a round pool under the asset.
local function drawShadow(width,top)
  for layer=4,1,-1 do
    if top then
      love.graphics.setColor(0.13,0.15,0.16,0.012+(5-layer)*0.012)
      love.graphics.ellipse("fill",2,3,width*0.7+layer*2.5,width*0.7+layer*2.5)
    else
      love.graphics.setColor(0.13,0.15,0.16,0.018+(5-layer)*0.025)
      love.graphics.ellipse("fill",0,3,width+layer*3,3+layer)
    end
  end
end

function Nature:draw(x,groundY,fitScale,rendering)
  -- Ground cover lies flat, so its shadow would sit exactly under it: there is nothing to cast. (From
  -- the side its pieces spread back through the depth of the ground, which the shadow pass would
  -- otherwise read as height.)
  if self.kind=="groundcover" and rendering and rendering.shadowPass then return end
  if not self.meshesBuilt then self:buildMeshes() end
  local material=rendering and rendering.material or Materials.default()
  local send=Materials.send
  local wind=rendering and rendering.wind
  -- The wind's timing: the asset's seed, shifted by the draw's phase so copies sway apart.
  local seed=self.seed+(rendering and rendering.phase or 0)
  love.graphics.push()
  love.graphics.translate(x,groundY)
  local totalScale=self.scale*(fitScale or 1)
  love.graphics.scale(totalScale)
  if self.shadow and not (rendering and (rendering.shadowPass or rendering.softShadow==false)) then
    drawShadow(self.shadowWidth,self.view=="top")
  end
  if material then
    love.graphics.setShader(material)
    send(material,"groundOffset",0)
    if self.view=="top" then
      -- Seen from above, plants sway along the wind by their height; stone stays still.
      local leanX,leanY=0,0
      if swaying[self.kind] then
        leanX,leanY=Materials.topLean(rendering,(self.seed%997)/71+(rendering and rendering.phase or 0))
        if rendering and rendering.pushX then leanX,leanY=leanX+rendering.pushX,leanY+rendering.pushY end
      end
      send(material,"windMode",(leanX~=0 or leanY~=0) and 3 or 0)
      send(material,"topLean",{leanX,leanY})
      send(material,"heightSpan",self.maxHeight)
      send(material,"grid",rendering and rendering.pixelWind and (rendering.pixelGrid or 3) or 0)
      send(material,"topView",1)
    else
      send(material,"windMode",0)
      send(material,"topView",0)
      -- The asset's height, for occlusion.
      local _,top=self:bounds()
      send(material,"heightSpan",math.max(1,-top/self.scale))
    end
  end
  love.graphics.setColor(1,1,1,1)
  if self.staticMesh then love.graphics.draw(self.staticMesh.mesh) end
  for _,group in ipairs(self.rigidGroups) do
    love.graphics.setColor(1,1,1,1)
    if group.mesh then love.graphics.draw(group.mesh.mesh) end
    if group.edgeWidth>0 and not (rendering and rendering.shadowPass) then
      -- Facet lines are plain lines, drawn without the material.
      love.graphics.setShader()
      love.graphics.setLineWidth(group.edgeWidth/totalScale)
      love.graphics.setLineJoin("bevel")
      love.graphics.setColor(group.edgeColor)
      love.graphics.line(group.edges[1])
      love.graphics.setColor(group.edgeColor[1],group.edgeColor[2],group.edgeColor[3],
        (group.edgeColor[4] or 1)*0.48)
      love.graphics.setLineWidth(group.edgeWidth*0.82/totalScale)
      for index=2,#group.edges do love.graphics.line(group.edges[index]) end
      if material then love.graphics.setShader(material) end
    end
  end
  -- Flower stems stay rooted and bend more with height, easing into the bend; the material moves
  -- the whole stem, leaves and bloom together. Pixel mode snaps the movement to its grid.
  love.graphics.setColor(1,1,1,1)
  for index,group in ipairs(self.flexible) do
    if material then
      local pushX=rendering and rendering.pushX
      if wind or pushX then
        local lean,lift=0,0
        if wind then
          local time=rendering.elapsed or 0
          local strength=rendering.windStrength or 0
          local phase=self.seed*0.17+group.phase+index*0.41+(rendering.phase or 0)
          local breeze=math.sin(time*1.28+phase)
          local gust=math.sin(time*0.43+phase*1.61)*0.38
          lean=windSway(breeze+gust,rendering)*strength*1.34*group.flex
          lift=math.sin(time*1.71+phase*0.73)*strength*0.10*group.flex
        end
        -- A passer-by or a burst bends the stems away, as far as they flex.
        if pushX then lean=lean+pushX*group.flex end
        send(material,"windMode",1)
        send(material,"lean",lean)
        send(material,"lift",lift)
        send(material,"bendBase",0)
        send(material,"bendSpan",group.height)
        send(material,"ease",1)
        send(material,"grid",rendering.pixelWind and (rendering.pixelGrid or 3) or 0)
      else
        send(material,"windMode",0)
      end
    end
    if group.mesh then love.graphics.draw(group.mesh.mesh) end
  end
  -- Bush lobes sway as whole masses: in pixel mode they step sideways by whole pixels, otherwise
  -- the material sways their foliage, more towards the top.
  for index,group in ipairs(self.animated) do
    love.graphics.push()
    love.graphics.translate(group.x,group.y)
    -- A passer-by or a burst shoves the lobe sideways.
    if rendering and rendering.pushX then love.graphics.translate(rendering.pushX*0.4,0) end
    -- Lobes are drawn from their centres, so the shadow pass is told where the ground is.
    if material then
      send(material,"windMode",0)
      send(material,"groundOffset",group.y)
    end
    if rendering and rendering.pixelWind then
      local wave=math.sin((rendering.elapsed or 0)*1.65+seed*0.17+index)
      local grid=rendering.pixelGrid or 3
      local offset=windSway(wave,rendering)*(rendering.windStrength or 0)*0.55
      love.graphics.translate(math.floor(offset/grid+0.5)*grid,0)
    elseif wind and material then
      send(material,"windMode",2)
      send(material,"elapsed",rendering.elapsed or 0)
      send(material,"strength",(rendering.windStrength or 0)*0.65)
      send(material,"phase",seed*0.17+index)
      send(material,"direction",rendering.windDirection or 0)
    end
    love.graphics.setColor(1,1,1,1)
    if group.mesh then love.graphics.draw(group.mesh.mesh) end
    love.graphics.pop()
  end
  if material then send(material,"groundOffset",0) end
  love.graphics.setShader()
  love.graphics.pop()
end

-- The parts a scene batch can draw (see batch.lua), in the asset's own units, and the asset's height;
-- nil for assets that must be drawn on their own: bushes from the side, whose lobes sway as wholes,
-- and rocks with facet lines. The phases here are the asset's own; each copy's is added per instance.
function Nature:batchParts()
  if self.view=="side" and #self.animated>0 then return nil end
  for _,group in ipairs(self.rigidGroups) do
    if group.edgeWidth>0 then return nil end
  end
  local top=self.view=="top"
  local parts={{self.static,0,0,staticMaterial(self),
    sway={(self.seed%997)/71,top and swaying[self.kind] and 1 or 0},flat=self.kind=="groundcover"}}
  for _,group in ipairs(self.rigidGroups) do parts[#parts+1]={group.facets,0,0,0,sway={0,0}} end
  for index,group in ipairs(self.flexible) do
    parts[#parts+1]={group.facets,0,0,staticMaterial(self),span=group.height,
      sway={self.seed*0.17+group.phase+index*0.41,group.flex}}
  end
  if top then return parts,self.maxHeight end
  local _,upper=self:bounds()
  return parts,math.max(1,-upper/self.scale)
end

-- The asset's soft ground shadow alone, for batches that draw the asset itself in a shared mesh.
function Nature:drawGroundShadow(x,groundY,fitScale)
  if not self.shadow then return end
  love.graphics.push()
  love.graphics.translate(x,groundY)
  love.graphics.scale(self.scale*(fitScale or 1))
  drawShadow(self.shadowWidth,self.view=="top")
  love.graphics.pop()
end

Nature.defaults=defaults

return Nature
