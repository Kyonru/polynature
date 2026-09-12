# PolyTrees for LÖVE

Deterministic, procedural low-poly trees drawn entirely with LÖVE 2D geometry.
PolyTrees generates faceted canopies, connected branching trunks, bushes, soft
shadows, and wind animation without runtime image assets or dependencies.

![PolyTrees gallery showing vector and pixel render modes](docs/gallery.gif)

## Features

- Nine canopy silhouettes and two multi-crown arrangements
- Classic and forked trunks with triangulated, gap-free joints
- Reproducible geometry from numeric seeds
- Canopy-only wind shader with per-tree phase variation
- Grid-snapped foliage movement for pixel-art rendering
- Configurable color, proportions, facet density, branches, and scale
- Small public API with validated options and no external dependencies

## Quick start

Copy `polytrees/` into the root of a LÖVE 11.5 project, then use its public
module:

```lua
local PolyTrees = require("polytrees")

local tree
local renderer

function love.load()
  tree = PolyTrees.new({
    seed = 42,
    color = {0.30, 0.62, 0.18, 1},
    shape = "windswept",
    trunkStyle = "forked",
  })
  renderer = PolyTrees.newRenderer({windStrength = 3.2})
end

function love.update(dt)
  renderer:update(dt)
end

function love.draw()
  renderer:draw(tree, 320, 420)
end
```

See the [API reference](docs/API.md) for every tree and renderer option.

## Gallery example

Run the included 24-tree example from the parent directory:

```sh
/Applications/love.app/Contents/MacOS/love trees
```

Controls:

- `Space` or `R`: generate another deterministic set
- Click a tree: inspect its name, trunk type, and seed
- `P`: switch between vector and 3x nearest-neighbor pixel rendering
- `W`: toggle animated canopy wind
- `[` / `]`: adjust wind strength
- `S`: save a timestamped screenshot
- `Escape`: quit

## Project layout

```text
polytrees/
  init.lua              public API
  options.lua           defaults and validation
  renderer.lua          animation and shader state
  tree.lua              deterministic geometry and drawing
  shaders/wind.glsl     canopy vertex shader
docs/
  API.md                integration reference
  gallery.gif           generated visual overview
main.lua                 standalone gallery example
conf.lua                 gallery window configuration
```

Applications should depend only on `require("polytrees")`; the other library
modules are internal organization and may evolve independently.
