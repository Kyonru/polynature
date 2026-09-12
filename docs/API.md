# PolyTrees API

PolyTrees targets LÖVE 11.5 and has no dependencies or image assets. Copy the
`polytrees` directory to the root of a LÖVE project.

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

## Public functions

`PolyTrees.new(options)` creates deterministic tree geometry. Supplying the same
options and seed produces the same tree.

`PolyTrees.newRenderer(options)` creates independent wind-animation state and
loads the bundled shader. One renderer can draw any number of trees.

`PolyTrees.defaults()` returns a fresh copy of the default tree options.

`renderer:draw(tree, x, groundY, options)` draws a tree. Draw options are
`scale` (additional scale multiplier) and `selected` (selection outline).

`renderer:update(dt)` advances wind time. The renderer also exposes
`setWindEnabled`, `toggleWind`, `setWindStrength`, and `setPixelMode`.

## Tree options

| Option | Default | Meaning |
| --- | --- | --- |
| `seed` | `1` | Deterministic numeric seed |
| `name` | `"Tree"` | Consumer-facing name |
| `color` | green RGBA | Base canopy color |
| `shape` | `"round"` | Canopy silhouette |
| `arrangement` | `nil` | Optional multi-crown layout |
| `width`, `height` | `48`, `52` | Canopy dimensions |
| `rings`, `sectors` | `3`, `11` | Facet density |
| `scale` | `1` | Tree-local scale |
| `trunkHeight`, `trunkWidth` | `68`, `9` | Trunk dimensions |
| `trunkColor` | brown RGBA | Base wood color |
| `trunkStyle` | `"classic"` | Trunk construction |
| `branches` | `3` | Generated branch count |
| `canopyLift` | `5` | Gap above nominal trunk top |
| `lobeShape` | `nil` | Shape used by clustered crowns |

Shapes: `round`, `umbrella`, `column`, `pear`, `wild`, `broad`, `droop`,
`conifer`, and `windswept`.

Arrangements: `clustered` and `tiered`. Trunk styles: `classic` and `forked`.

Unknown options and invalid values raise errors early to catch integration
mistakes. `PolyTrees.shapes`, `PolyTrees.arrangements`, and
`PolyTrees.trunkStyles` expose the supported value sets.

## Renderer options

| Option | Default | Meaning |
| --- | --- | --- |
| `windEnabled` | `true` | Enables canopy movement |
| `windStrength` | `3.2` | Wind amplitude, clamped from 0 to 12 |
| `pixelMode` | `false` | Uses grid-snapped rather than shader movement |
| `pixelGrid` | `3` | Snap interval for pixel-mode wind |
| `shaderPath` | bundled path | Override for unusual project layouts |

Pixel canvas creation is intentionally left to the host application because it
usually applies to an entire scene or layer. The gallery's `main.lua` shows a
3x nearest-neighbor implementation.
