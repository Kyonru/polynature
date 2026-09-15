local Lighting = require("polytrees.lighting")
local Meshes = require("polytrees.meshes")
local Detail = require("polytrees.detail")
local Materials = require("polytrees.materials")
local Theme = require("polytrees.theme")

local Nature = {}
Nature.__index = Nature

local tau = math.pi * 2

local defaults = {
  bush = {
    seed=1, name="Bush", color={0.24,0.50,0.16,1}, width=72, height=42,
    lobes=3, sectors=8, scale=1, shadow=true, stemWidth=2,
    stemColor={0.30,0.20,0.11,1},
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
  },
  mineral = {
    seed=1, name="Mineral", color={0.20,0.66,0.78,1}, width=58, height=76,
    crystals=4, scale=1, style="mixed", baseVisible=true, baseHeight=0.19,
    shadow=true, baseColor={0.29,0.31,0.31,1},
  },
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
    for key,value in pairs(Theme.natureOptions(kind,Theme.new(input.theme),input.seed or base.seed)) do
      result[key]=value
    end
  end
  for key,value in pairs(input) do
    assert(base[key]~=nil or key=="detail" or key=="theme" or key=="view", "unknown "..kind.." option: "..tostring(key))
    result[key]=value
  end
  result.detail=Detail.resolve(input.detail)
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
  result.view=result.view or "side"
  assert(result.view=="side" or result.view=="top", "view must be side or top")
  if result.baseVisible~=nil then
    assert(type(result.baseVisible)=="boolean","baseVisible must be boolean")
  end
  assert(result.leaves==nil or (type(result.leaves)=="number" and result.leaves>=0),
    "leaves must be zero or greater")
  for _,key in ipairs({"lobes","sectors","petals","flowers","crystals","pieces"}) do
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

-- Bush lobes are built by makeLobe, defined below with the triangulation helpers it needs.
local makeLobe
-- The light's share of a lobe facet's shade, before its colour noise.
local lobeLimit={-0.48,0.34}

local function makeBush(rng,o,item)
  -- Lobes spread along a low arc, biggest and highest in the middle. Every other lobe sits a
  -- little higher and darker behind the rest and is drawn first, so the bush has depth.
  local used=math.max(1,math.min(o.lobes,7))
  local lobes={}
  for index=1,used do
    local t=used==1 and 0.5 or (index-1)/(used-1)
    -- 1 in the middle of the arc and still a good share at its ends, so no lobe ends up tiny.
    local middle=0.35+0.65*math.sin(t*math.pi)
    local back=used>2 and index%2==0
    local height=o.height*(0.62+0.38*middle)*range(rng,0.9,1.1)
    lobes[index]={
      -- Close enough that neighbouring lobes overlap, and low, so the foliage meets the ground.
      -- The arc is narrower for fewer lobes, so a pair still overlaps.
      x=(t-0.5)*o.width*math.min(0.5,0.18*used)+range(rng,-o.width*0.04,o.width*0.04),
      y=-height*0.36-o.height*(0.08*middle+(back and 0.12 or 0))+range(rng,-1.5,1.5),
      width=o.width*(0.5+0.28*middle)*range(rng,0.9,1.1),
      height=height,
      back=back,
    }
  end
  table.sort(lobes,function(a,b)
    if a.back~=b.back then return a.back end
    return a.x<b.x
  end)
  for index,lobe in ipairs(lobes) do
    local stemWidth=o.stemWidth*range(rng,0.82,1.18)
    facet(item.static,shade(o.stemColor,index%2==0 and 0.12 or -0.10),
      -stemWidth,0,stemWidth,0,lobe.x+stemWidth,lobe.y+o.height*0.18,
      lobe.x-stemWidth,lobe.y+o.height*0.18)
    item.animated[#item.animated+1]={x=lobe.x,y=lobe.y,
      facets=makeLobe(rng,lobe.width,lobe.height,o.sectors,
        shade(o.color,lobe.back and -0.10 or range(rng,-0.03,0.07)))}
  end
  item.shadowWidth=o.width*0.48
  item.selectY=-o.height*0.42
  item.selectRadius=math.max(o.width,o.height)*0.55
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

-- Dandelion-like: a ball of fine spokes around a small heart.
local function puffBloom(rng,o,size)
  local facets={}
  local count=scaled(math.max(10,o.petals*2),5)
  for index=1,count do
    local angle=(index-1)/count*tau+range(rng,-0.08,0.08)
    local length=size*0.85*range(rng,0.8,1.05)
    local c,s=math.cos(angle),math.sin(angle)
    local width=size*0.07
    facet(facets,shade(o.color,range(rng,-0.12,0.18)),-s*width,c*width,s*width,-c*width,c*length,s*length)
  end
  local heart=makeLobe(rng,size*0.34,size*0.3,6,o.centerColor)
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

local function addLeaf(facets,rng,o,x,y,side,size)
  local tipX=x+side*size
  local tipY=y-size*range(rng,0.30,0.52)
  local midX=x+side*size*0.48
  local midY=y-size*0.04
  facet(facets,shade(o.stemColor,0.14),x,y,tipX,tipY,midX,midY)
  facet(facets,shade(o.stemColor,-0.13),x,y,midX,midY,x+side*size*0.80,y+size*0.12)
end

local function appendTranslatedFacets(target,source,x,y)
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

local function addStem(facets,o,x,topY,width,index)
  local segments=scaled(5,2)
  for segment=1,segments do
    local lower=(segment-1)/segments
    local upper=segment/segments
    local lowerWidth=mix(width,1,lower)
    local upperWidth=mix(width,1,upper)
    facet(facets,shade(o.stemColor,(segment+index)%2==0 and 0.06 or -0.06),
      x-lowerWidth,topY*lower,x+lowerWidth,topY*lower,
      x+upperWidth,topY*upper,x-upperWidth,topY*upper)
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
    addStem(plant.facets,o,x,topY,stemWidth,index)
    local firstSide=index%2==0 and 1 or -1
    for leafIndex=1,math.min(o.leaves,4) do
      local amount=leafIndex/(math.min(o.leaves,4)+1)
      local leafY=-stemHeight*mix(0.25,0.62,amount)
      local side=leafIndex%2==0 and -firstSide or firstSide
      addLeaf(plant.facets,rng,o,x,leafY,side,
        o.bloomSize*o.leafSize*range(rng,0.82,1.08))
    end
    local size=o.bloomSize*range(rng,0.82,1.12)
    local styles={"daisy","star","lotus","tulip","spike","puff"}
    local style=o.style=="mixed" and styles[rng:random(1,#styles)] or o.style
    -- In a patch, some stems off the middle carry a bud that has not opened yet.
    if count>1 and index~=math.ceil(count/2) and rng:random()<0.22 then style="bud" end
    appendTranslatedFacets(plant.facets,flowerBuilders[style](rng,o,size),x,topY)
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
  local phase=range(rng,0,tau)
  for index=1,count do
    local angle=(index-1)/count*tau+range(rng,-0.1,0.1)
    local radius=(0.9+0.1*math.sin(angle*3+phase))*range(rng,0.88,1.08)
    local y=math.sin(angle)*height*0.5*radius
    if y>0 and not top then y=y*0.6 end
    boundary[index]={x=math.cos(angle)*width*0.5*radius,y=y}
  end
  local points={}
  for index,p in ipairs(boundary) do points[index]={x=p.x,y=p.y} end
  local wanted=scaled(math.max(3,math.floor(sectors*0.7)),0)
  local spacing=math.min(width,height)*0.3/math.sqrt(activeDetail)
  for _=1,160 do
    if #points>=count+wanted then break end
    local candidate={x=range(rng,-width*0.42,width*0.42),y=range(rng,-height*0.42,height*0.28)}
    if pointInPolygon(candidate,boundary) then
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
  local regions={hull}
  -- Small stones get fewer cuts than big ones, so piles of pebbles stay calm.
  local cuts=(sectors-1-math.floor((mergeChance or 0.22)*4))*math.min(1,math.sqrt(width*height)/48)
  cuts=math.max(activeDetail<1 and 1 or 2,math.min(8*math.max(1,activeDetail),math.floor(cuts*activeDetail+0.5)))
  local minimum=width*height*0.02
  for _=1,cuts do
    local largest,largestArea=1,-1
    for index,region in ipairs(regions) do
      local area=polygonArea(region)
      if area>largestArea then largest,largestArea=index,area end
    end
    local region=regions[largest]
    local cx,cy=polygonCenter(region)
    local angle=range(rng,0,math.pi)
    local first,second=splitPolygon(region,cx+range(rng,-width*0.1,width*0.1),
      cy+range(rng,-height*0.1,height*0.1),math.cos(angle),math.sin(angle))
    if #first>=3 and #second>=3 and polygonArea(first)>minimum and polygonArea(second)>minimum then
      regions[largest]=first
      regions[#regions+1]=second
    end
  end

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

local function makeRock(rng,o,item)
  local pieces=math.max(1,math.min(o.pieces,7))
  local arrangement={
    { 0.00,0.86,1.18}, {-0.30,0.59,0.67}, {0.31,0.56,0.72},
    {-0.49,0.35,0.40}, {0.50,0.34,0.44}, {-0.12,0.32,0.36},
    { 0.18,0.27,0.31},
  }
  for index=1,pieces do
    local p=arrangement[index]
    local width=o.width*p[2]*range(rng,0.91,1.08)
    local height=o.height*p[3]*range(rng,0.90,1.08)
    local x=o.width*p[1]+range(rng,-2.5,2.5)
    local group=makeRockPiece(rng,width,height,x,
      shade(o.color,range(rng,-0.10,0.12)),o.sectors,o.mergeChance,o.palette)
    group.edgeColor=o.edgeColor
    group.edgeWidth=o.edgeWidth
    item.rigidGroups[#item.rigidGroups+1]=group
  end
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
      x*0.35+range(rng,-width*0.3,width*0.3),shade(o.color,range(rng,-0.10,0.14)))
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
    for _,triangle in ipairs(base.facets) do item.static[#item.static+1]=triangle end
  end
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

-- Moves the static facets so their footprint is centred on the asset's position, which from above
-- is the middle of the asset rather than a root on one side.
local function recenter(item)
  local left,top,right,bottom=Meshes.bounds({{item.static}})
  local cx,cy=(left+right)/2,(top+bottom)/2
  for _,triangle in ipairs(item.static) do
    local p=triangle.points
    for k=1,#p-1,2 do p[k],p[k+1]=p[k]-cx,p[k+1]-cy end
  end
  return math.max(right-left,bottom-top)
end

local function makeTopBush(rng,o,item)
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
    appendTranslatedFacets(item.static,facets,lobe.x,lobe.y)
  end
  item.shadowWidth=o.width*0.5
  item.selectY,item.selectRadius=0,o.width*0.6
end

local function makeTopRock(rng,o,item)
  local pieces=math.max(1,math.min(o.pieces,7))
  for index=1,pieces do
    local angle=index*2.4
    local distance=index==1 and 0 or o.width*range(rng,0.22,0.36)
    local size=o.width*(index==1 and 0.8 or range(rng,0.3,0.5))
    local height=o.height*(index==1 and 1 or range(rng,0.4,0.7))
    local group=makeRockPiece(rng,size,height,math.cos(angle)*distance,shade(o.color,range(rng,-0.10,0.12)),
      o.sectors,o.mergeChance,o.palette,math.sin(angle)*distance)
    group.edgeColor=o.edgeColor
    group.edgeWidth=o.edgeWidth
    item.rigidGroups[#item.rigidGroups+1]=group
  end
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
    setHeights(item.static,from,o.height*range(rng,0.68,1.0))
  end
  local size=recenter(item)
  item.shadowWidth=size*0.4
  item.selectY,item.selectRadius=0,size*0.5
end

local function makeTopMineral(rng,o,item)
  if o.baseVisible and o.baseHeight>0 then
    local base=makeRockPiece(rng,o.width*0.7,o.height*o.baseHeight,0,o.baseColor,6,0.18,nil,0)
    for _,triangle in ipairs(base.facets) do item.static[#item.static+1]=triangle end
  end
  -- Shards radiating from the middle, shortest first, each split along its ridge into two halves
  -- tilted to their own sides; the tips are the highest points.
  local count=math.max(1,math.min(o.crystals,7))
  local shards={}
  for index=1,count do
    shards[index]={angle=(index-1)/count*tau+range(rng,-0.25,0.25),
      length=o.height*range(rng,0.35,0.6)*(index==1 and 1.2 or 1),
      width=o.width/math.max(3,count)*range(rng,0.7,1.0),start=o.width*range(rng,0,0.12)}
  end
  table.sort(shards,function(a,b) return a.length<b.length end)
  for _,s in ipairs(shards) do
    local c,sn=math.cos(s.angle),math.sin(s.angle)
    local px,py=-sn,c
    local bx,by=c*s.start,sn*s.start
    local tx,ty=c*(s.start+s.length),sn*(s.start+s.length)
    local mx,my=c*(s.start+s.length*0.55),sn*(s.start+s.length*0.55)
    local color=shade(o.color,range(rng,-0.1,0.14))
    local left=Lighting.newFacet({bx,by,mx+px*s.width,my+py*s.width,tx,ty},color,
      Lighting.unit(px*0.8+c*0.2,py*0.8+sn*0.2,1))
    left.heights={s.length*0.2,s.length*0.55,s.length}
    local right=Lighting.newFacet({bx,by,tx,ty,mx-px*s.width,my-py*s.width},color,
      Lighting.unit(-px*0.8+c*0.2,-py*0.8+sn*0.2,1))
    right.heights={s.length*0.2,s.length,s.length*0.55}
    item.static[#item.static+1]=left
    item.static[#item.static+1]=right
  end
  local size=recenter(item)
  item.shadowWidth=size*0.35
  item.selectY,item.selectRadius=0,size*0.5
end

local topBuilders={bush=makeTopBush,flower=makeTopFlower,rock=makeTopRock,mineral=makeTopMineral}

local builders={bush=makeBush,flower=makeFlower,rock=makeRock,mineral=makeMineral}

function Nature.new(kind,options)
  local o=normalize(kind,options)
  activeDetail=o.detail
  local self=setmetatable({
    kind=kind,name=o.name,seed=o.seed,scale=o.scale,
    shadow=o.shadow,
    static={},animated={},flexible={},
    rigidGroups={},
  },Nature)
  self.view=o.view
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
function Nature:buildMeshes()
  self.staticMesh=Meshes.build({{self.static}})
  for _,list in ipairs({self.rigidGroups,self.flexible,self.animated}) do
    for _,group in ipairs(list) do group.mesh=Meshes.build({{group.facets}}) end
  end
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
      if self.kind=="bush" or self.kind=="flower" then leanX,leanY=Materials.topLean(rendering,seed) end
      send(material,"windMode",(leanX~=0 or leanY~=0) and 3 or 0)
      send(material,"topLean",{leanX,leanY})
      send(material,"heightSpan",self.maxHeight)
      send(material,"grid",rendering and rendering.pixelWind and (rendering.pixelGrid or 3) or 0)
      send(material,"topView",1)
    else
      send(material,"windMode",0)
      send(material,"topView",0)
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
      if wind then
        local time=rendering.elapsed or 0
        local strength=rendering.windStrength or 0
        local phase=seed*0.17+group.phase+index*0.41
        local breeze=math.sin(time*1.28+phase)
        local gust=math.sin(time*0.43+phase*1.61)*0.38
        send(material,"windMode",1)
        send(material,"lean",windSway(breeze+gust,rendering)*strength*1.34*group.flex)
        send(material,"lift",math.sin(time*1.71+phase*0.73)*strength*0.10*group.flex)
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

Nature.defaults=defaults

return Nature
