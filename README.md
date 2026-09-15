# PolyTrees for LÖVE

Deterministic, procedural low-poly nature drawn entirely with LÖVE 2D geometry.
PolyTrees generates faceted trees, bushes, flowers, rocks, and mineral clusters
with soft shadows and plant wind animation—without image assets or dependencies.

![PolyTrees gallery showing vector and pixel render modes](docs/gallery.gif)

## Features

- Trees, bushes, flowers, rocks, and mineral clusters from one renderer
- Eight tree species (oak, birch, maple, willow, acacia, baobab, pine, cypress) that vary
  by seed within their kind, and branched crowns grown from a branch structure
- Ten tree-canopy silhouettes and three multi-crown arrangements, filled with large
  Delaunay facets shaded as planes lit from the upper left
- Classic and forked trunks with triangulated, gap-free joints
- Reproducible geometry from numeric seeds
- Wind animation for tree canopies, bush foliage, and flower heads
- Angular rock piles with optional outer and interior facet lines
- Grid-snapped foliage movement for pixel-art rendering
- Configurable color, proportions, facet density, branches, and scale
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

Create other assets with `newBush`, `newFlower`, and `newMineral`. See the
[API reference](docs/API.md) for every generator and renderer option.

Fine-grained controls include flower `stemWidth`, `leaves`, `leafSize`, and
height-weighted `windFlex`; mineral `baseVisible` and `baseHeight`; rock face
`palette`; per-part colors; and an independent `shadow` toggle on every asset
family.

## Gallery example

Run the paged nature-kit example from the parent directory. Its six pages show
an overview plus 24 variations each for trees, bushes, flowers, rocks, and
minerals:

```sh
/Applications/love.app/Contents/MacOS/love trees
```

Controls:

- `Left` / `Right`, `A` / `D`, or `Tab`: change showcase page
- `1`–`6` or the page tabs: jump directly to a page
- `Space` or `R`: generate another deterministic set
- Click an item: inspect its name, kind, and seed
- `P`: switch between vector and 3x nearest-neighbor pixel rendering
- `W`: toggle animated canopy wind
- `[` / `]`: adjust wind strength
- `V`: cycle the subject of the Seeds page, which shows one species or preset across 30 seeds
- `C`: switch between rich (warm light, cool shade) and classic colour
- `T`: cycle the detail (0.25 to 2) and see the page's triangle count in the header
- `,` / `.`: turn the light around the scene; `-` / `=`: lower or raise it
- `S`: save a timestamped screenshot
- `Escape`: quit

## Project layout

```text
polytrees/
  init.lua              public API
  options.lua           defaults and validation
  renderer.lua          animation, light and shader state
  lighting.lua          facet normals and relighting for a light direction
  nature.lua            bush, flower, rock, and mineral generators
  tree.lua              deterministic geometry and drawing
  shaders/wind.glsl     bush and flower vertex shader
docs/
  API.md                integration reference
  gallery.gif           generated visual overview
main.lua                 standalone gallery example
conf.lua                 gallery window configuration
```

Applications should depend only on `require("polytrees")`; the other library
modules are internal organization and may evolve independently.

## Performance notes

Assets are built once, when created, and drawn from meshes, so drawing is cheap: about 0.5 ms of
CPU a frame for 80 assets and 17,000 triangles, at any `detail`. Building scales with triangles:
an oak takes about 2 ms at detail 0.25, 14 ms at 1 and 45 ms at 2.

Lighting is computed on the CPU. A still light costs nothing, but every time the light turns
past the renderer's `relightAngle` (half a degree by default) all assets are recoloured, about
12 ms for that same scene. A slowly moving sun averages out cheaply yet hitches on the frames
that relight; see Lighting in [docs/API.md](docs/API.md) for measurements and ways around it.
