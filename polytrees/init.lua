local Options = require("polytrees.options")
local Renderer = require("polytrees.renderer")
local Tree = require("polytrees.tree")
local Nature = require("polytrees.nature")
local Lighting = require("polytrees.lighting")
local Species = require("polytrees.species")
local Detail = require("polytrees.detail")
local Materials = require("polytrees.materials")
local Post = require("polytrees.post")
local Theme = require("polytrees.theme")
local Scatter = require("polytrees.scatter")
local Batch = require("polytrees.batch")
local Sheet = require("polytrees.sheet")

local PolyTrees = {
  VERSION = "0.3.0",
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

-- Undergrowth.
function PolyTrees.newGrass(options)
  return Nature.new("grass", options)
end

function PolyTrees.newFern(options)
  return Nature.new("fern", options)
end

function PolyTrees.newMushroom(options)
  return Nature.new("mushroom", options)
end

-- A lying log, or a stump with style = "stump".
function PolyTrees.newLog(options)
  return Nature.new("log", options)
end

function PolyTrees.newCactus(options)
  return Nature.new("cactus", options)
end

function PolyTrees.newGroundCover(options)
  return Nature.new("groundcover", options)
end

-- The colour style renderers use unless given their own: "rich" (the default) warms lit faces
-- and cools shade, "classic" blends towards white and black, "toon" lights in flat bands, or a
-- style registered with PolyTrees.registerColorStyle.
function PolyTrees.setColorStyle(style)
  assert(Materials.colorStyles[style], "polytrees: unknown colour style " .. tostring(style))
  Lighting.setStyle(style)
end

-- A custom colour style or surface, as GLSL; see Materials.registerColorStyle and
-- Materials.registerSurface in polytrees/materials.lua for what the code receives.
function PolyTrees.registerColorStyle(name, spec)
  Materials.registerColorStyle(name, spec)
end

function PolyTrees.registerSurface(name, spec)
  Materials.registerSurface(name, spec)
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

-- A chain of post effects to run over a canvas of drawn assets: names ("outline", "paint", or
-- registered ones), or {name, {value = ...}} entries. Draw it with post:apply(canvas, x, y, sx, sy).
function PolyTrees.newPost(chain)
  return Post.new(chain)
end

-- A custom post effect; see Post.register in polytrees/post.lua for what the code receives.
function PolyTrees.registerPost(name, spec)
  Post.register(name, spec)
end

-- A theme: a preset name ("spring", "autumn", "night", "desert") or a table of palettes, light
-- colours and a grade; see polytrees/theme.lua. Pass it as an asset's `theme` option for the asset's
-- colours, and to renderer:setTheme for the light colours and grade.
function PolyTrees.newTheme(spec)
  return Theme.new(spec)
end

PolyTrees.themes = {"spring", "autumn", "night", "desert"}

-- A seeded scene of assets over an area, from a biome: {entries = {{asset, x, y, scale, kind,
-- name}, ...}, view, biome}. Draw it with renderer:drawScene. See polytrees/scatter.lua for options.
function PolyTrees.scatter(options)
  return Scatter.new(options)
end

-- A custom biome: {entries = {{kind =, species =, weight =, spacing =, scale =, clump =, options =},
-- ...}, density =, theme =}. Registering an existing name replaces it.
function PolyTrees.registerBiome(name, spec)
  Scatter.register(name, spec)
end

-- Built-in and registered biome names.
PolyTrees.biomes = Scatter.list

-- Merges a scene's assets into shared meshes for renderer:drawScene; see polytrees/batch.lua. Options:
-- `mode` ("all" or "static", which keeps plants and trees reacting to pushers), `chunk` and `size`.
-- Call it again after changing the scene's entries.
function PolyTrees.batchScene(scene, options)
  return Batch.build(scene, options)
end

-- Renders assets into a sprite sheet: {image, canvas, frames, cellWidth, cellHeight}, with
-- sheet:save(filename), sheet:quads(image) and sheet:describe() for JSON. See polytrees/sheet.lua.
function PolyTrees.newSheet(options)
  return Sheet.new(options)
end

function PolyTrees.newRenderer(options)
  return Renderer.new(options)
end

function PolyTrees.defaults()
  return Options.defaults()
end

return PolyTrees
