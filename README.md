# PolyTrees for LÖVE

Deterministic, procedural low-poly nature drawn entirely with LÖVE 2D geometry.
PolyTrees generates faceted trees, bushes, flowers, rocks, and mineral clusters
with soft shadows and plant wind animation—without image assets or dependencies.

![PolyTrees gallery showing vector and pixel render modes](docs/gallery.gif)

## Features

- Trees, bushes, flowers, rocks, and mineral clusters from one renderer
- Undergrowth: grass, ferns, mushrooms, logs and stumps, cacti, and ground cover (clover, moss,
  pebbles, fallen leaves)
- Eight tree species (oak, birch, maple, willow, acacia, baobab, pine, cypress) that vary
  by seed within their kind, and branched crowns grown from a branch structure
- Lighting on the GPU from any direction, free to animate, with rich, classic and toon colour
  styles, facet outlines, and custom GLSL colour styles and surfaces
- Side and top views of every asset, with cast shadows and wind in both
- Seasons and snow on the GPU (autumn colours, falling leaves, dry grass, snow on what faces up)
  and tree growth from sapling to full size
- Plants that react: pushers bend grass and stems aside as a player passes, and impulses throw
  them back and let them spring home
- Time of day (sunrise, noon, sunset, dusk, night) with a matching sky colour, and occlusion that
  darkens assets towards their base
- Seeded scenes from biomes (forest, meadow, taiga, swamp, desert, crystal, or your own), with
  spacing, clumps, paths to keep clear, and one call to draw them with culling
- Post effects for a canvas of assets (silhouette outlines, oil paint, ordered dithering,
  posterising, custom) and themes with live colour grading
- Ten tree-canopy silhouettes and three multi-crown arrangements, filled with large
  Delaunay facets shaded as planes lit from the upper left
- Classic and forked trunks with triangulated, gap-free joints
- Reproducible geometry from numeric seeds
- Wind animation for tree canopies, bush foliage, and flower heads
- Angular rock piles with optional outer and interior facet lines
- Grid-snapped foliage movement for pixel-art rendering
- Configurable color, proportions, facet density, branches, and scale
- Batched scenes that draw thousands of assets in a few calls, and sprite-sheet export
- Small public API with validated options and no external dependencies

## Quick start

Copy `polytrees/` into the root of a LÖVE 11.5 project, then use its public
module:

```lua
local PolyTrees = require("polytrees")

local tree
local rocks
local renderer

function love.load()
  tree = PolyTrees.new({
    seed = 42,
    color = {0.30, 0.62, 0.18, 1},
    shape = "windswept",
    trunkStyle = "forked",
  })
  rocks = PolyTrees.newRock({
    seed = 17,
    pieces = 3,
    color = {0.42, 0.44, 0.43, 1},
  })
  renderer = PolyTrees.newRenderer({windStrength = 3.2})
end

function love.update(dt)
  renderer:update(dt)
end

function love.draw()
  renderer:draw(tree, 320, 420)
  renderer:draw(rocks, 460, 420)
end
```

Create other assets with `newBush`, `newFlower`, `newMineral`, `newGrass`, `newFern`,
`newMushroom`, `newLog`, `newCactus`, and `newGroundCover`. See the
[API reference](docs/API.md) for every generator and renderer option.

Fine-grained controls include flower `stemWidth`, `leaves`, `leafSize`, and
height-weighted `windFlex`; mineral `baseVisible` and `baseHeight`; rock face
`palette`; per-part colors; and an independent `shadow` toggle on every asset
family.

## Gallery example

Run the paged nature-kit example from the parent directory. Its pages show an
overview, 24 variations each of trees, species, bushes, flowers, rocks, minerals and
undergrowth, trees at four ages, every biome as a scene, and one subject across 30 seeds:

```sh
/Applications/love.app/Contents/MacOS/love trees
```

Controls:

Every setting below is also a button in the toolbar under the title: click it to step forward,
right-click to step back.

- `Left` / `Right`, `A` / `D`, or `Tab`: change showcase page
- `1`–`9` or the page tabs (Overview, Trees, Species, Bushes, Flowers, Rocks, Minerals,
  Undergrowth, Growth, Scenes, Seeds): jump directly to a page
- `Space` or `R`: generate another deterministic set
- Click an item: select it, and a panel on the right shows its seed, its triangle count and the
  settings its kind is built from — a mineral's crystals, moss, rubble and host rock, a bush's lobes
  and berries, a rock's stones and merge, and so on. Click a row to step it, right-click to step
  back; changed rows are marked, and what you change is kept per card while the gallery runs. Under
  the rows, `Reset this card` puts it back as the preset had it, and `Copy as Lua` writes the call
  that would build exactly what you are looking at, onto the clipboard and into a `.lua` file in the
  save directory. Click the item again to deselect. A tree is built from its species, so its
  settings are not offered here
- Hover over plants to push them aside; right-click the gallery to set off a burst
- `P`: step through vector rendering and the pixel sizes (2×, 3×, 4× and 6×), each drawn small and
  scaled back up with nearest-neighbour filtering; the wind's steps follow whichever size is chosen
- `W`: toggle animated canopy wind
- `[` / `]`: adjust wind strength
- `V`: cycle the subject of the Seeds page, which shows one species or preset across 30 seeds
- `C`: switch between rich (warm light, cool shade) and classic colour
- `T`: cycle the detail (0.25 to 2) and see the page's triangle count in the header
- `J`: cycle how much the page's assets are made of (`parts`, from half to double), on any page
  building something it reaches
- `L`: cycle the style of the kind a page shows — mound, spreading and upright for bushes; pointed,
  prism, diamond and mixed for minerals — where a page shows one kind that has styles. Both of these
  stay out of the toolbar on pages they have nothing to say about
- `O`: switch the surface between plain and facet outlines
- `B`: cycle post effects: none, outline, paint, paint and outline, dither, dither and outline,
  posterize
- `G`: cycle themes: none, spring, autumn, night, desert
- `H`: cycle shadows: none (the default), soft ground shadows, cast shadows
- `F`: switch between side view and top view
- `N`: cycle seasons (summer, autumn, late autumn, winter, spring, or a running year); `K`: snow
- `Y`: cycle the time of day (off, dawn, sunrise, noon, sunset, dusk, night, or a running day); `U`: occlusion
- `,` / `.`: turn the light around the scene; `-` / `=`: lower or raise it
- `S`: save a timestamped screenshot
- `E`: export the page's assets as a sprite sheet (PNG and JSON) to the save directory
- `Escape`: quit

## Checks

The kit's own checks run headlessly and exit non-zero if anything fails, so a build server can use
them. They cover GPU lighting against the CPU reference, custom styles and post effects, scattered
scenes, batching and instanced wind, clump sway, pushers, and sprite sheets:

```sh
/Applications/love.app/Contents/MacOS/love trees --test
```

## Example scene

`examples/scene.lua` uses the kit the way a game would: a 6,000-wide forest scattered and batched,
a walker who pushes the grass aside, a camera that culls what is off screen, and a running day.
Walk with `A` / `D`, burst with `Space`, and change the biome, season and time with `B`, `N` and `T`:

```sh
/Applications/love.app/Contents/MacOS/love trees --scene
```

A scene in a few lines:

```lua
local scene = PolyTrees.scatter({biome = "forest", width = 4000, height = 90, seed = 3, batch = "static"})

function love.draw()
  love.graphics.translate(-cameraX, 420)
  renderer:drawScene(scene, {shadows = "cast", cull = {x = cameraX, y = -420, width = 1280, height = 800}})
end
```

## Project layout

```text
polytrees/
  init.lua              public API
  options.lua           defaults and validation
  renderer.lua          wind, light, colour style, surface and grade state
  lighting.lua          facet normals, and the CPU reference for lighting
  materials.lua         colour styles and surfaces spliced into the material shader
  meshes.lua            facet meshes with per-vertex lighting data
  post.lua              post effects over a canvas
  theme.lua             themes and their presets
  scatter.lua           biomes and seeded scenes
  daylight.lua          time-of-day keyframes
  batch.lua             scene batches in shared meshes
  sheet.lua             sprite sheets
examples/
  scene.lua             example scene: love trees --scene
tests/
  init.lua              the check runner: love trees --test
  *.lua                 one file per area
  species.lua           tree species
  detail.lua            the default detail
  nature.lua            bush, flower, rock, and mineral generators
  tree.lua              deterministic geometry and drawing
  shaders/material.glsl wind, lighting and surface shader template
docs/
  API.md                integration reference
  gallery.gif           generated visual overview
main.lua                 standalone gallery example
conf.lua                 gallery window configuration
```

Applications should depend only on `require("polytrees")`; the other library
modules are internal organization and may evolve independently.

## Performance notes

Assets are built once, when created, and drawn from meshes lit on the GPU, so drawing is cheap:
about 0.6 ms of CPU a frame for 80 assets and 17,000 triangles, at any `detail`, and the same
with the light moving every frame. Building scales with triangles: an oak takes about 2 ms at
detail 0.25, 14 ms at 1 and 45 ms at 2. Meshes take 72 bytes a vertex, and trees and scene
batches 84, which carry the wind each clump and asset sways by: about 3.6 MB for that scene.
Post effects cost per pixel of the canvas they run over; the oil-paint filter is the heavy one,
and is best run over a low-resolution layer.

Scenes draw one asset at a time unless batched. A batched scene (`scatter({batch = true})`)
instances instead: one mesh per different asset, drawn once for every copy, with each copy's place,
size and wind phase per instance. In a 3,000 x 1,600 top-view forest of 5,000 assets, drawing drops
from 37 ms and 10,000 draw calls a frame to 6 ms and 600, and its meshes take 9.7 MB rather than the
135 MB a copy of every asset's triangles would. Plants still sway on the GPU, a tree's crown clump by
clump, but batched plants take no pushers; `batch = "static"` batches only what never moves, keeping
plants interactive.
