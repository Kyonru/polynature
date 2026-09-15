local Options = require("polytrees.options")
local Renderer = require("polytrees.renderer")
local Tree = require("polytrees.tree")
local Nature = require("polytrees.nature")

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

function PolyTrees.newRenderer(options)
  return Renderer.new(options)
end

function PolyTrees.defaults()
  return Options.defaults()
end

return PolyTrees
