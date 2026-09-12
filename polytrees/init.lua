local Options = require("polytrees.options")
local Renderer = require("polytrees.renderer")
local Tree = require("polytrees.tree")

local PolyTrees = {
  VERSION = "0.1.0",
  shapes = Options.shapes,
  arrangements = Options.arrangements,
  trunkStyles = Options.trunkStyles,
}

function PolyTrees.new(options)
  return Tree.new(options)
end

function PolyTrees.newRenderer(options)
  return Renderer.new(options)
end

function PolyTrees.defaults()
  return Options.defaults()
end

return PolyTrees
