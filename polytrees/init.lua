local Options = require("polytrees.options")
local Renderer = require("polytrees.renderer")
local Tree = require("polytrees.tree")
local Nature = require("polytrees.nature")
local Lighting = require("polytrees.lighting")
local Species = require("polytrees.species")
local Detail = require("polytrees.detail")

local PolyTrees = {
  VERSION = "0.2.0",
  shapes = Options.shapes,
  arrangements = Options.arrangements,
  trunkStyles = Options.trunkStyles,
  species = Options.species,
}

function PolyTrees.new(options)
  return Tree.new(options)
end

-- Explicit alias for mixed nature-kit call sites; `new` remains compatible.
function PolyTrees.newTree(options)
  return Tree.new(options)
end

function PolyTrees.newBush(options)
  return Nature.new("bush", options)
end

function PolyTrees.newFlower(options)
  return Nature.new("flower", options)
end

function PolyTrees.newRock(options)
  return Nature.new("rock", options)
end

function PolyTrees.newMineral(options)
  return Nature.new("mineral", options)
end

-- "rich" (the default) warms lit faces and cools shade; "classic" blends towards white and
-- black. Shared by every asset; renderers recolour what they draw after a change.
function PolyTrees.setColorStyle(style)
  Lighting.setStyle(style)
end

function PolyTrees.getColorStyle()
  return Lighting.style
end

-- The tree options a species gives for a seed, before any explicit options; for callers that
-- want to adjust them (a level's palette, say) and pass them back to PolyTrees.new.
function PolyTrees.speciesOptions(name, seed)
  return Species.options(name, seed)
end

-- The default detail for assets built from now on: 1 is the kit's own look, lower gives fewer and
-- bolder facets, higher finer ones. An asset's own `detail` option wins.
function PolyTrees.setDetail(detail)
  Detail.set(detail)
end

function PolyTrees.getDetail()
  return Detail.value
end

function PolyTrees.newRenderer(options)
  return Renderer.new(options)
end

function PolyTrees.defaults()
  return Options.defaults()
end

return PolyTrees
