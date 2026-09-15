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

`PolyTrees.new(options)` creates deterministic tree geometry. `newTree` is an
explicit alias that can make mixed nature-kit code easier to read.

`PolyTrees.newBush(options)`, `newFlower(options)`, `newRock(options)`, and
`newMineral(options)` create the other asset families. Supplying the same
constructor, options, and seed always produces the same geometry.

`PolyTrees.newRenderer(options)` creates independent wind-animation state and
loads the bundled shader. One renderer can draw any number of trees.

`PolyTrees.defaults()` returns a fresh copy of the default tree options.

`renderer:draw(object, x, groundY, options)` draws any generated asset. Draw options are
`scale` (additional scale multiplier) and `selected` (selection outline).

`renderer:update(dt)` advances wind time. The renderer also exposes
`setWindEnabled`, `toggleWind`, `setWindStrength`, `setWindDirection`, `setLight`, `getLight`, and `setPixelMode`.

### Drawing and bounds

Each asset draws from meshes rather than one call per facet: a tree is a single mesh, and bushes,
flowers, rocks and minerals one per part. Meshes are built the first time an asset is drawn,
since they need a graphics context, and recoloured in place when the light or colour style
changes. Wind bends tree crowns and flower stems in a vertex shader (`shaders/bend.glsl`), the
same way in vector and pixel mode, which only snaps the movement to its grid.

`object:bounds()` returns left, top, right and bottom around the asset's base, at its own scale
and before wind, so callers can skip drawing what is off screen. Multiply by the draw scale, and
leave room for sway.

### Detail

Every asset takes a `detail` option, a number from 0.1 to 4 that scales how many triangles it is
built from: crown outline and interior points, the small facets along a crown's edge (only at
0.75 and above), bush lobe facets, rock faces, petals, spike florets, puff spokes, stem segments
and crystal shards. `1` is the kit's own look and gives exactly the assets it always has; lower
gives fewer, bolder facets and costs less to build and draw, higher gives finer faceting.
`PolyTrees.setDetail(detail)` sets the default for assets built afterwards, and
`PolyTrees.getDetail()` reads it. `object:triangleCount()` reports what an asset draws.

### Lighting

Every facet of every asset keeps a base colour and a surface direction, and is coloured by how
squarely it faces the renderer's light. `renderer:setLight(x, y, z)` sets where the light comes
from, in screen space: x to the right, y down, z towards the viewer; only the direction counts.
The default, about `(-0.55, -0.62, 0.56)`, is up and to the left, in front of the scene. A light
with a negative z sits behind the scene and leaves the front faces dim.

Tree crowns are lit from their real facet geometry. Trunks, bushes, flowers, rocks and minerals
are shaded by hand; each hand-picked tone is turned into a tilt towards the default light, so
under the default light they look exactly as authored and under any other their bright and dark
sides turn with it. An asset is recoloured when it is drawn with a light that has turned more than the renderer's
`relightAngle` (half a degree by default) from the direction it was last lit by, or after the
colour style changes. Assets drawn with `object:draw` directly keep the default lighting.

**Relighting is not free.** Lighting is worked out on the CPU: a relight recomputes every facet's
colour and re-uploads the mesh colours, so its cost follows the triangle count. A still light
costs nothing, which suits most scenes. A moving light costs one relight each time it turns past
`relightAngle`. On the benchmark scene of 80 assets and about 17,000 triangles, measured on an
Apple Silicon Mac:

| Light movement | Average frame cost | Frames that relight |
| --- | --- | --- |
| Still | about 0.5 ms (drawing only) | none |
| 0.02° a frame (a very slow sun) | about 0.9 ms | 12 to 13 ms |
| 0.1° a frame (one turn a minute) | about 2.3 ms | 12 to 14 ms |
| 3° a frame (a fast sweep) | about 12.7 ms | every frame |

A slow sun therefore averages out cheaply but still hitches on the frames that relight. For a
light that animates continuously, lower `detail`, raise `relightAngle`, or relight fewer assets
(for example only those on screen).

`PolyTrees.setColorStyle(style)` chooses how light and shade change a colour. `"rich"`, the
default, leans lit faces towards a warm light and darkens shaded faces towards a cool shadow
rather than grey, keeping mid-tones saturated. `"classic"` blends towards white and black. The
style is shared by every asset, and renderers recolour whatever they draw after a change;
`PolyTrees.getColorStyle()` returns it. The warm and cool colours and their strengths are fields
of `polytrees/lighting.lua` (`warm`, `cool`, `warmth`, `shadowDepth`, `coolness`, `saturation`).

## Tree options

| Option | Default | Meaning |
| --- | --- | --- |
| `seed` | `1` | Deterministic numeric seed |
| `species` | `nil` | A kind of tree whose settings for the seed fill in first; see Species |
| `detail` | default | Triangle density from 0.1 to 4; see Detail |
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
| `shadow` | `true` | Draw the soft ground shadow |
| `tiers` | `3` | Tier count for `tiered` crowns, 2 to 8 |

Branched crowns (`arrangement = "branched"`) grow a branching structure from the trunk and put a
clump of leaves at the end of every branch, with larger, darker clumps behind the last forks. The
outline, the gaps and the wood showing through all come from that structure. `height` sets how
long the first branches are and `width` how big the clumps are.

| Option | Default | Meaning |
| --- | --- | --- |
| `branchDepth` | `3` | How many times the branches fork, 1 to 5 |
| `branchSpread` | `38` | Degrees each fork spreads its branches either side |
| `branchRatio` | `0.72` | How much shorter each fork's branches are |
| `branchLength` | `0.42` | First branches' length, as a fraction of `height` |
| `branchReach` | `95` | Furthest a branch may turn from upright, in degrees |
| `forkChance` | `0.3` | Chance a fork gives three branches rather than two |
| `trunkTaper` | `0.66` | How much the trunk narrows from bottom to top |
| `clumpSize` | `0.5` | Clump width, as a fraction of `width` |
| `clumpAspect` | `0.8` | Clump height over width |
| `clumpDroop` | `0` | How far a clump hangs below its branch tip, in clump heights |
| `clumpShape` | `"wild"` | Silhouette of each clump |
| `palette` | `{color}` | Colours the clumps pick from |

### Species

`species` picks a kind of tree: `oak`, `birch`, `maple`, `willow`, `acacia`, `baobab`, `pine`, or
`cypress`. A species ties its settings together (a short oak trunk is a thick one, a birch is
tall, thin and pale, a willow's clumps hang in curtains) and the seed varies the tree within its
kind, so every seed gives a different tree of the same species. Settings given explicitly win
over the species. `PolyTrees.species` lists them.

```lua
local oak = PolyTrees.new({species = "oak", seed = 42})
local tallOak = PolyTrees.new({species = "oak", seed = 42, trunkHeight = 70})
```

Shapes: `round`, `umbrella`, `column`, `pear`, `wild`, `broad`, `droop`,
`conifer`, `windswept`, and `spiky`.

Arrangements: `clustered`, `tiered`, and `branched`. Trunk styles: `classic` and `forked`.

Unknown options and invalid values raise errors early to catch integration
mistakes. `PolyTrees.shapes`, `PolyTrees.arrangements`, and
`PolyTrees.trunkStyles` expose the supported value sets, and `PolyTrees.species` the species.

## Renderer options

| Option | Default | Meaning |
| --- | --- | --- |
| `windEnabled` | `true` | Enables canopy movement |
| `windStrength` | `3.2` | Wind amplitude, clamped from 0 to 12 |
| `light` | `{x = -0.55, y = -0.62, z = 0.56}` | Direction the light comes from, as `{x, y, z}` or `{x =, y =, z =}`; see Lighting |
| `relightAngle` | `0.5` | Degrees the light must turn before assets are recoloured; see Lighting |
| `windDirection` | `0` | -1 to 1: 0 sways evenly both ways; otherwise crowns, bushes and flowers lean that way and gusts push further |
| `pixelMode` | `false` | Snaps wind movement to `pixelGrid`; tree crowns move the same way in both modes, bushes and flowers use the shader outside pixel mode |
| `pixelGrid` | `3` | Snap interval for pixel-mode wind |
| `shaderPath` | bundled path | Override for unusual project layouts |
| `bendShaderPath` | bundled path | Override for the bend shader, as `shaderPath` |

Pixel canvas creation is intentionally left to the host application because it
usually applies to an entire scene or layer. The gallery's `main.lua` shows a
3x nearest-neighbor implementation.

## Bush options

| Option | Default | Meaning |
| --- | --- | --- |
| `seed`, `name`, `scale` | `1`, `"Bush"`, `1` | Identity and local scale |
| `color` | green RGBA | Foliage base color |
| `stemColor` | brown RGBA | Interior stem color |
| `stemWidth` | `2` | Nominal interior stem half-width |
| `width`, `height` | `72`, `42` | Overall proportions |
| `lobes` | `3` | Foliage masses along a low arc, up to 7; every other one sits behind, darker |
| `sectors` | `8` | Facet density of each foliage mass |
| `shadow` | `true` | Draw the soft ground shadow |

Each foliage mass is filled with irregular facets and lit as a dome, like a small crown. Bush
foliage responds to both vector and pixel wind modes.

## Flower options

| Option | Default | Meaning |
| --- | --- | --- |
| `seed`, `name`, `scale` | `1`, `"Flower"`, `1` | Identity and local scale |
| `color`, `centerColor` | pink, gold | Petal and center colors |
| `stemColor` | green RGBA | Stem and leaf color |
| `stemWidth` | `1.8` | Nominal stem half-width before seed variation |
| `leaves`, `leafSize` | `2`, `1` | Leaves per stem and their scale multiplier |
| `windFlex` | `1` | Per-flower bend multiplier; zero disables bending |
| `height`, `spread` | `72`, `42` | Patch proportions |
| `bloomSize` | `18` | Nominal flower-head radius |
| `petals` | `7` | Petals per flower |
| `flowers` | `3` | Stems in the patch, up to 7 |
| `style` | `"mixed"` | `mixed`, `daisy`, `star`, `lotus`, `tulip`, `spike` (stacked florets, like lavender), or `puff` (fine spokes, like a dandelion) |
| `shadow` | `true` | Draw the soft ground shadow |

Flowers deform as one flexible mesh: stem bases remain rooted, displacement
increases smoothly with height, and attached leaves and blooms follow the same
bend. Pixel mode applies the same weighting with grid-snapped offsets. In a patch of several
stems, some stems away from the middle carry a closed bud instead of a bloom.

## Rock options

| Option | Default | Meaning |
| --- | --- | --- |
| `seed`, `name`, `scale` | `1`, `"Rock"`, `1` | Identity and local scale |
| `color` | gray RGBA | Stone base color |
| `palette` | `false` | Optional RGBA list sampled by face-color groups |
| `width`, `height` | `78`, `42` | Overall proportions |
| `pieces` | `1` | Layered stones, up to 7 |
| `sectors` | `7` | Silhouette complexity and how many faces a stone is cut into |
| `mergeChance` | `0.22` | Higher gives fewer, larger faces |
| `edgeColor` | pale gray RGBA | Optional facet-line color |
| `edgeWidth` | `0` | Facet-line width; zero disables outlines |
| `shadow` | `true` | Draw the soft ground shadow |

Each stone is a convex outline cut by straight lines into flat faces, each lit as one plane
leaning outwards from the middle of the stone, so stones read as chiselled with sharp edges.

## Mineral options

Crystals fan out from the middle of the cluster, and small shards break out around its foot.

| Option | Default | Meaning |
| --- | --- | --- |
| `seed`, `name`, `scale` | `1`, `"Mineral"`, `1` | Identity and local scale |
| `color` | cyan RGBA | Crystal base color |
| `baseColor` | gray RGBA | Host-rock color |
| `baseVisible` | `true` | Include the host-rock base |
| `baseHeight` | `0.19` | Base height as a fraction of mineral height |
| `width`, `height` | `58`, `76` | Cluster proportions |
| `crystals` | `4` | Crystal points, up to 7 |
| `style` | `"mixed"` | `mixed`, `pointed`, `prism`, or `diamond` bodies |
| `shadow` | `true` | Draw the soft ground shadow independently of the base |

## Color controls

Every generated region has an explicit RGBA control:

| Asset | Color options |
| --- | --- |
| Tree | `color`, `trunkColor` |
| Bush | `color`, `stemColor` |
| Flower | `color`, `centerColor`, `stemColor` |
| Rock | `color`, optional multi-color `palette`, `edgeColor` |
| Mineral | `color`, `baseColor` |

For example, a rock can mix colors across its irregular face groups:

```lua
local rock = PolyTrees.newRock({
  seed = 9,
  color = {0.30, 0.31, 0.33, 1},
  palette = {
    {0.24, 0.28, 0.34, 1},
    {0.42, 0.29, 0.22, 1},
    {0.35, 0.38, 0.31, 1},
  },
})
```

All constructors validate unknown options and invalid values early. Rocks and
minerals are intentionally rigid when wind is enabled.
