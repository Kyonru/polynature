---
icon: lucide/book-open
---

# PolyTrees API

For the optional 3D adapter, see [Scene3D reference](reference/scene3d.md).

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
`newMineral(options)` create the other asset families, and `newGrass`, `newFern`, `newMushroom`,
`newLog`, `newCactus` and `newGroundCover` the undergrowth. Supplying the same
constructor, options, and seed always produces the same geometry.

`PolyTrees.scatter(options)` fills an area with assets from a biome, `registerBiome(name, spec)`
adds a biome and `PolyTrees.biomes` lists them; `batchScene(scene, options)` merges a scene into
shared meshes (see [Scenes and biomes](#scenes-and-biomes)). `PolyTrees.newSheet(options)` renders
assets into a sprite sheet (see [Sprite sheets](#sprite-sheets)).

`PolyTrees.newRenderer(options)` creates independent drawing state (wind, light, colour style,
surface, style values and grade) and compiles its material shader. One renderer can draw any
number of assets.

`PolyTrees.defaults()` returns a fresh copy of the default tree options.

`renderer:draw(object, x, groundY, options)` draws any generated asset. Draw options are `scale`,
an additional scale multiplier; `shadow = false`, which leaves out the asset's own soft ground
shadow (for example when drawing cast shadows instead); and `phase`, an offset for the wind's
timing, so one asset drawn in several places does not sway in step. Highlighting a selected asset is left to the application;
the gallery outlines it with the `outline` post effect, drawing just that asset into a canvas.

`renderer:update(dt)` advances wind time. The renderer also exposes `setWindEnabled`, `toggleWind`,
`setWindStrength`, `setWindDirection`, `setLight`, `getLight`, `setPixelMode`, `setPixelGrid`
(how coarse the wind's steps are in pixel mode: give it the same number the drawing is scaled down
by), `setColorStyle`,
`getColorStyle`, `setSurface`, `getSurface`, `setStyleValue`, `getStyleValue`, `setGrade`,
`setLightColors`, `setTheme`, `getWindDirection`, `beginShadows`, `drawShadow`, `endShadows`,
`drawScene`, `setSeason`, `getSeason`, `setSnow`, `getSnow`, `setTimeOfDay`, `getTimeOfDay`,
`getSkyColor`, `setOcclusion`, `getOcclusion`, `setPushers`, `addImpulse`, and `getMaterial` (which
returns the compiled shader, or nil and the compile error, also kept in `renderer.shaderError`).

### Drawing and bounds

Each asset draws from meshes rather than one call per facet: a tree is a single mesh, and bushes,
flowers, rocks and minerals one per part. Meshes are built the first time an asset is drawn, since
they need a graphics context, and never change afterwards. Every vertex carries its facet's base
colour, the direction the facet faces, its shade adjustments, a random value and which corner of
its triangle it is, its height above the ground in top view, and what it is made of, for seasons:
72 bytes a vertex. Trees add the wind: each crown clump's own phase and how far it sways, 84 bytes a
vertex, so every clump moves a little on its own over the crown's bend, as a bush's lobes do, still in
one draw. A scene batch's meshes carry the same, with each asset's own wind alongside its clumps'. One material shader (`shaders/material.glsl`) then moves
the mesh for wind and lights it, so wind, light, colour style and grade are all shader uniforms
and cost nothing to change. Pixel mode only snaps the wind's movement to its grid.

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

Every facet of every asset keeps a base colour and a direction, and is coloured on the GPU by how
squarely it faces the renderer's light. `renderer:setLight(x, y, z)` sets where the light comes
from, in screen space: x to the right, y down, z towards the viewer; only the direction counts.
The default, about `(-0.55, -0.62, 0.56)`, is up and to the left, in front of the scene. A light
with a negative z sits behind the scene and leaves the front faces dim. The light is free to move
every frame: nothing is rebuilt or re-uploaded.

Tree crowns are lit from their real facet geometry. Trunks, bushes, flowers, rocks and minerals
were shaded by hand; each of those facets leans outwards from the middle of its part, like a dome,
and tilts by its hand-picked tone, so under the default light it looks exactly as authored and
under any other its bright and dark sides turn with the light. `polytrees/lighting.lua` keeps the
same maths on the CPU, used to set facets up and as the reference the shader is checked against.

### Colour styles and surfaces

A colour style decides how light and shade change a colour. `"rich"`, the default, leans lit faces
towards a warm light and darkens shaded ones towards a cool shadow rather than grey, keeping
mid-tones saturated; `"classic"` blends towards white and black; `"toon"` is rich colour in flat
bands (`toonBands`, 3 by default). `PolyTrees.setColorStyle(style)` sets the style renderers use
unless given their own with the `colorStyle` option or `renderer:setColorStyle`.

A surface decides what a lit pixel finally looks like. `"plain"` is the lit colour; `"facets"`
draws a line along every facet edge, `outlineWidth` screen pixels wide in `outlineColor`, fading
out on facets too small on screen to hold one. Set it with the `surface` option or
`renderer:setSurface`.

Style values are the uniforms styles and surfaces read: `toonBands`, `outlineColor`,
`outlineWidth`, the light colours `warm`, `cool`, `warmth`, `shadowDepth`, `coolness` and
`saturation`, and anything a custom style declares. Set them with the `styleValues` option or
`renderer:setStyleValue(name, value)`; `renderer:setLightColors{warm =, cool =, ...}` sets the
light colours together.

### Custom colour styles and surfaces

`PolyTrees.registerColorStyle(name, spec)` adds a colour style: the GLSL body of
`vec3 styleColor(vec3 base, float amount)`, as a string or `{body = "...", declarations =
"uniform float myValue;"}`. `amount` runs from -1 (fully shaded) to 1 (fully lit), and the light
colours above are available. `PolyTrees.registerSurface(name, spec)` adds a surface: the body of
`vec4 surface(vec4 lit, vec3 corner, vec4 shade, vec2 screen)`, where `lit` is the lit colour,
`corner` how near the pixel is to each edge of its triangle (0 on an edge, above 1 for edges
inside a split polygon), `shade.w` a random value per facet and `screen` the pixel position.
Registering an existing name replaces it, and renderers pick up the change on their next draw.

```lua
PolyTrees.registerSurface("stipple", {
  declarations = "uniform float dots;",
  body = [[
    float d = fract(sin(dot(floor(screen / dots), vec2(12.9898, 78.233))) * 43758.5453);
    return vec4(lit.rgb * (0.85 + 0.15 * step(0.5, d)), lit.a);
  ]],
})
renderer:setSurface("stipple")
renderer:setStyleValue("dots", 2)
```

### Post effects

Post effects run over a canvas of drawn assets. `PolyTrees.newPost(chain)` builds a chain from
effect names or `{name, {value = ...}}` entries, and `post:apply(canvas, x, y, sx, sy)` runs it and
draws the result into the current target. Draw the assets into a canvas cleared to transparent so
effects can find their silhouettes. Built in: `"outline"`, a line around every solid silhouette
(`outlineColor`, `outlineWidth` in texels; pixels under half coverage, such as soft shadows, are
ignored), `"paint"`, an oil-paint Kuwahara filter (`paintRadius` 1 to 4 texels, `paintGrain`)
that keeps every pixel's coverage, so silhouettes stay put, `"dither"`, colour cut to
`ditherLevels` steps with a four by four ordered pattern deciding which way each pixel rounds
(`ditherScale`, how many screen pixels one cell of the pattern covers), and `"posterize"`, the same
cut without the pattern (`posterizeLevels`). Both take colour out of its coverage before cutting it
and put it back after, so a soft edge is banded by its colour rather than by its transparency. `post:setValue(name, value)` changes a
value on every effect that has it. `PolyTrees.registerPost(name, {body =, declarations =,
values =})` adds an effect: the body of `vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screen)`
with `texelSize` available and premultiplied colours.

```lua
local post = PolyTrees.newPost({{"paint", {paintRadius = 2}}, "outline"})
love.graphics.setCanvas(layer); love.graphics.clear(0, 0, 0, 0)
-- draw assets with the renderer
love.graphics.setCanvas()
post:apply(layer, 0, 0)
```

### Top view

Every asset takes `view = "side"` (the default) or `view = "top"`, seen from straight above. It is
chosen when the asset is built, and everything else (species, detail, themes, colour styles,
surfaces, post effects, shadows) works the same in both. From above:

- Tree crowns are round domes over the trunk, which mostly hides beneath them; a tree's `width` is
  its crown's diameter and its `height` how deep the crown is. Clustered crowns sit around the
  trunk, tiered ones stack as rings of needles, and branched crowns grow their branches in three
  dimensions, so they spread out in every direction with the highest clumps drawn last.
- Bushes are lobes gathered around a middle, rocks round stones cut into faces and highest in the
  middle, flowers leaf rosettes with blooms at the height of their stems (tulips become cups and
  spikes clusters), and minerals shards radiating from a rock base.
- Every vertex keeps its height above the ground. Wind moves each point along the renderer's wind
  direction (both axes) by its share of the asset's height, so tops sway further than rims, and a
  cast shadow shifts each point away from the light by its height.
- An asset's origin is the base of its trunk or stem on the ground plane, rather than its foot on a
  ground line. Sorting assets for drawing, by that origin's y for instance, is left to the game.

### Cast shadows

Cast shadows lay each asset's silhouette flat on the ground and stretch it away from the light,
longer as the light gets lower, swaying with the wind. In top view they fall along the ground away
from the light, each point shifted by its height. Draw every asset's shadow first, between
`renderer:beginShadows()` and `renderer:endShadows()`, then the assets themselves with
`shadow = false`. The shadows collect in a canvas the size of the current target and are laid over
the ground once, so overlapping shadows darken it once rather than stacking.

```lua
renderer:beginShadows()
for _, entry in ipairs(scene) do renderer:drawShadow(entry.asset, entry.x, entry.y) end
renderer:endShadows()
for _, entry in ipairs(scene) do renderer:draw(entry.asset, entry.x, entry.y, {shadow = false}) end
```

Style values: `shadowColor` (`{0.06, 0.08, 0.10, 1}`), `shadowOpacity` (`0.3`), `shadowLength`
(`0.6`, how far shadows stretch from the side), `topShadowLength` (`0.3`, how far they fall per unit of
height in top view) and `shadowSquash` (`0.2`, how flat they lie).

### Themes and colour grading

A theme holds a scene's colours: palettes for `foliage`, `bark`, `stone`, `blooms`, `bloomCenters`
and `crystals`, light colours `warm` and `cool`, and a `grade`. `PolyTrees.newTheme(spec)` takes a
preset name (`PolyTrees.themes`: `spring`, `autumn`, `night`, `desert`) or a table; every part is
optional. Give it to assets as their `theme` option, and they pick their colours from its palettes
by seed; a theme wins over a species' own colours, and explicit colour options win over the theme.
Give it to a renderer with `renderer:setTheme(theme)` for its light colours and grade.

`renderer:setGrade{saturation =, brightness =, tint = {r, g, b}, tintAmount =}` grades everything
the renderer draws, live: saturation and brightness multiply, and colours lean towards a tinted grey
by `tintAmount`. Missing fields go back to no change, so `renderer:setGrade()` clears it.

### Seasons, snow and growth

Seasons and snow are part of the material, so a whole scene changes at no cost and can change
every frame:

```lua
renderer:setSeason(0.5)  -- 0 spring, 0.25 summer (the default), 0.5 autumn, 0.75 winter; wraps round
renderer:setSnow(0.6)    -- 0 to 1, settling first on what faces up; setSnow(amount, {r, g, b}) recolours it
```

Through the year, broadleaf crowns and bush foliage freshen in spring, turn orange and red facet by
facet in autumn, and drop their leaves towards winter before leafing out again. Blooms fall with them,
grass and herbs dry to straw, and evergreens (pines, cypresses, tiered and conifer crowns, ferns)
keep their needles but dull in winter. Wood, stone, mushrooms and cacti only take snow. From the
side, snow settles on upward-facing facets first; from above, on what stands highest. The renderer
options `season` and `snow` set both from the start.

A tree's `evergreen` option overrides whether it keeps its leaves. Its `growth` option, from 0.05 to
1, builds it younger: shorter and thinner, with a smaller crown, fewer forks and fewer tiers, so a
row of the same seed at 0.15, 0.4, 0.7 and 1 shows one tree growing up.

### Time of day and occlusion

```lua
renderer:setTimeOfDay(0.72)          -- 0 midnight, 0.25 dawn, 0.5 noon, 0.75 sunset; wraps round
love.graphics.setBackgroundColor(renderer:getSkyColor())
renderer:setOcclusion(0.6)           -- 0 (the default) to 1: darker towards each asset's base
```

A time of day moves the light (the sun rises low on the left, stands high at noon and sets low on the
right; the moon lights the night from up and left), tints the warm and cool light colours, grades the
scene (golden at sunrise and sunset, violet at dusk, dim and blue at night) and weakens cast shadows
in the dark. It layers over whatever `setTheme`, `setGrade` and `setLightColors` set, so a night theme
at noon is still a night theme. It is free to change every frame; `setTimeOfDay(nil)` stops it and
leaves the light where it is. `getSkyColor()` returns a matching sky colour, and the keyframes live
in `polytrees/daylight.lua`.

Occlusion darkens each asset towards its base, as if the ground and the asset's own mass shaded its
lower parts: from the side by height above the ground, from above by each facet's height. It grounds
assets in a scene, especially at low detail.

### Sprite sheets

For engines and workflows that want pictures rather than live meshes, `PolyTrees.newSheet` renders
assets into one image, in the renderer's current light, style, theme, season and time of day:

```lua
local sheet = PolyTrees.newSheet({assets = {oak, pine, rock}, renderer = renderer, frames = 4, frameTime = 0.15})
sheet:save("nature.png")                       -- a PNG in the save directory; returns its path
love.filesystem.write("nature.json", sheet:describe())
local image = love.graphics.newImage(sheet.image)
local quads = sheet:quads(image)
-- sheet.frames[i] = {asset, frame, name, x, y, width, height, originX, originY}
```

| Option | Default | Description |
| --- | --- | --- |
| `assets` | required | The assets to render |
| `renderer` | a default renderer | Light, style, theme, season, snow, time of day and wind |
| `frames` | `1` | Wind frames per asset, `frameTime` (0.1) seconds apart from `startTime` (0) |
| `columns` | square, or one row per asset | Cells per row |
| `padding` | `4` | Pixels inside each cell |
| `scale` | `1` | Scale of every asset |
| `shadow` | `false` | Whether to include each asset's soft ground shadow |
| `pixelScale` | `1` | Render each cell this many times smaller and scale it back up without smoothing |

Every cell is as big as the largest asset (with room for sway when there are several frames), and each
frame's `originX`, `originY` is where the asset's base (from above, its middle) sits in the cell, so
sprites drawn at their origin line up with live assets. Wind frames are snapshots, not a seamless loop.

### Interaction

Plants can react to what happens around them. Pushers lean plants away as they pass, such as a
player walking through grass, and impulses shove them away and let them spring back, such as an
explosion or a landing. Both use the coordinates assets are drawn at:

```lua
function love.update(dt)
  renderer:update(dt)
  renderer:setPushers({{x = player.x, y = player.y, radius = 60, strength = 12}})
end

function explode(x, y)
  renderer:addImpulse({x = x, y = y, radius = 120, strength = 40, duration = 1.2})
end
```

Grass, ferns and flower stems bend by up to `strength` pixels at their tops (times `windFlex`), bush
lobes shift, and tree crowns bend about a third as far; stone, wood and cacti stay put. From the side,
how far in front or behind a source stands counts for less than how far across; from above, plants
lean away in both directions. `setPushers` replaces the last list, so call it whenever pushers move;
impulses fade out on their own as `renderer:update` runs. With no pushers or impulses nothing is
computed.

### Scenes and biomes

`PolyTrees.scatter(options)` fills an area with seeded assets from a biome. Bigger things are placed
first and smaller ones fill the gaps, each with room around it, and some come in clumps (flowers in
patches, stones in piles). The same options always give the same scene.

```lua
local scene = PolyTrees.scatter({biome = "forest", width = 1200, height = 80, seed = 7})
function love.draw()
  love.graphics.translate(0, 420)
  renderer:drawScene(scene, {shadows = "cast", cull = {x = cameraX, y = -300, width = 1280, height = 400}})
end
```

| Option | Default | Description |
| --- | --- | --- |
| `width`, `height` | required | The area. From the side it is a band of ground and y is how far back an asset stands |
| `x`, `y` | `0` | Where the area starts |
| `biome` | `"forest"` | A biome name or table |
| `seed` | `1` | Picks a different scene |
| `density` | `1` | Higher packs things closer |
| `view` | `"side"` | `"side"` or `"top"`; top-view scenes draw taller things over shorter ones |
| `theme` | the biome's | A theme for every asset |
| `detail` | the default | Detail for every asset |
| `avoid` | none | `{x =, y =, radius =}` circles to keep clear, such as paths or buildings |
| `mask` | none | `function(x, y)` returning false where nothing may grow |
| `variants` | `12` | How many different assets each entry builds before reusing them; `false` for all different |
| `batch` | `false` | `true` merges assets into shared meshes (see below); `"static"` leaves plants and trees out |
| `batchChunk` | the scene's own size | Size of the chunks a batched scene is split into, in scene units; smaller culls more finely and draws more groups |

The result is `{entries = {{asset =, x =, y =, scale =, kind =, name =, phase =}, ...}, view =, biome =}`,
in drawing order. Reused assets share one mesh, so a meadow of hundreds of flowers builds a dozen;
each entry's `phase` shifts the wind's timing so copies do not sway in step (pass it to
`renderer:draw` as `phase` when drawing entries yourself). `renderer:drawScene(scene, options)` draws it: `shadows` is `"none"` (the default),
`"soft"` or `"cast"`, and `cull = {x =, y =, width =, height =}` skips entries outside that rectangle
(widened by `cullMargin`, 32). It returns how many entries it drew. The entries are plain data, so a
game can also draw, sort or collide with them itself.

#### Batching

A scene of thousands of assets draws one asset at a time unless it is batched. `batch = true` (or
`PolyTrees.batchScene(scene, options)` for a scene you built or changed yourself) draws it by
instancing: one mesh for each different asset, drawn once for every copy of it, with each copy's
place, size and wind phase attached per instance. Since `scatter` builds a pool of `variants` per
entry, a scene of thousands holds only a few dozen different assets: a 3,000 × 1,600 top-view forest
of 5,000 assets draws in about 600 calls from 9.7 MB of meshes, where drawing each copy's triangles
would take 135 MB. Plants in a batch still sway in the wind, worked out on the GPU from each asset's
phase and each copy's own, and seasons, snow, occlusion, time of day, cast and soft shadows all work
as before. What batching changes:

- Batched plants and trees do not react to pushers or impulses. Their wind still works, including a
  tree's clump-by-clump sway. `batch = "static"` (or `{mode = "static"}`) batches only what never
  moves (stone, wood, cacti, mushrooms, ground cover), so plants and trees stay interactive.
- From the side, trees and bushes are always drawn on their own; from above, everything can be batched.
- Drawing order is kept within each chunk (from above, within bands of similar height), except that
  copies of one asset draw together, so assets that overlap inside a chunk, or across its border, may
  swap order. In practice that shifts well under a percent of a scene's pixels.
- A batch is built from the entries as they were: call `batchScene` again after adding or removing any.
- Batching pays from a few hundred assets upwards. A 300 asset scene draws about as fast either way,
  since it holds barely fewer groups than it has assets; a 5,000 asset one draws in a fifth of the
  time. `batch = true` is always honoured, whatever the size.

`batchScene` options: `mode` (`"all"` or `"static"`), `chunk`, which sets how finely the scene culls,
and `size`, the most copies in one group (10000). `chunk` defaults to the whole scene (2048 for a
scene that does not know its own size), which draws in the fewest groups; pass a smaller one when
drawing a small view out of a large scene, so that culling has something to throw away. Chunks are
wide because each one draws once for every different asset it holds, and a scene holds far more
copies than different assets: splitting a 3,000 unit scene in two across doubles the groups and
costs about a quarter of the frame.

Built-in biomes, in `PolyTrees.biomes`: `forest`, `meadow`, `taiga`, `swamp`, `desert` (with the
desert theme) and `crystal`. Register your own:

```lua
PolyTrees.registerBiome("orchard", {
  density = 0.8,
  entries = {
    {kind = "tree", species = "maple", weight = 2, spacing = 110, scale = {0.9, 1}},
    {kind = "flower", weight = 5, spacing = 24, scale = {0.5, 0.7}, clump = {3, 5}, options = {style = "daisy"}},
  },
})
```

Each entry has a `kind` (`tree`, `bush`, `flower`, `rock`, `mineral`, `grass`, `fern`, `mushroom`,
`log`, `cactus` or `groundcover`), `understory` (true for small plants that may grow inside larger
things' room, like grass under a tree), `species` for trees,
`weight` (how often it is picked, 1), `spacing` (the room it needs at scale 1), `scale` (a `{min,
max}` range), `clump` (a `{min, max}` count gathered around each one, within `clumpSpread`, 1.6
spacings), `colors` (a list each asset picks its colour from, unless the scene has a theme), `name`,
and `options` for the asset itself.

## Tree options

| Option | Default | Meaning |
| --- | --- | --- |
| `seed` | `1` | Deterministic numeric seed |
| `view` | `"side"` | `side`, or `top` to see the tree from straight above; see Top view |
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
| `growth` | `1` | How grown the tree is, 0.05 (a sapling) to 1 |
| `evergreen` | conifers | Whether the crown keeps its leaves through winter |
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
| `windDirection` | `0` | -1 to 1, or `{x, y}`: 0 sways evenly both ways; otherwise crowns, bushes and flowers lean that way and gusts push further. Side view uses x |
| `season` | `0.25` | Time of year, 0 to 1: 0 spring, 0.25 summer, 0.5 autumn, 0.75 winter; see `setSeason` |
| `snow` | `0` | Snow cover, 0 to 1; see `setSnow` |
| `timeOfDay` | none | Time of day, 0 to 1; see `setTimeOfDay` |
| `occlusion` | `0` | Darkening towards each asset's base, 0 to 1; see `setOcclusion` |
| `colorStyle` | follows `PolyTrees.setColorStyle` | `rich`, `classic`, `toon`, or a registered style |
| `surface` | `"plain"` | `plain`, `facets`, or a registered surface |
| `styleValues` | built-in defaults | Values for style and surface uniforms, such as `toonBands` or `outlineColor` |
| `pixelMode` | `false` | Snaps wind movement to `pixelGrid`; bush lobes step by whole pixels instead of swaying |
| `pixelGrid` | `3` | Snap interval for pixel-mode wind |
| `shaderPath` | bundled path | Path to `material.glsl`, for unusual project layouts |

Pixel canvas creation is intentionally left to the host application because it
usually applies to an entire scene or layer. The gallery's `main.lua` shows a
3x nearest-neighbor implementation.

## How much an asset is made of

`parts` scales the counts of the things an asset is built from, so one number stands in for whichever
counts a kind happens to have.

| Kind | What `parts` scales |
| --- | --- |
| Bush | `lobes`, `berries` |
| Flower | `flowers`, `leaves` |
| Rock | `pieces`, `rubble` |
| Mineral | `crystals`, `rubble` |
| Grass | `blades` |
| Fern | `fronds` |
| Mushroom | `caps` |
| Cactus | `arms` |
| Ground cover | `count` |

`parts = 0.5` halves them, `2` doubles them, and the default of `1` changes nothing. A count given by
name is left exactly as it was asked for, so `parts` moves only what you left to it:
`newMineral({crystals = 5, parts = 0.5})` keeps its five crystals and thins the rubble at their foot.
Counts an asset cannot do without keep at least one; `berries`, `rubble`, `arms` and `leaves` may
fall to none. Several counts have a ceiling of their own as well — a bush's `lobes`, a rock's
`pieces` and a cluster's `crystals` all stop at seven — and `parts` adds nothing to a count that has
already reached it: a cluster of four crystals is a cluster of seven at `parts = 2` and no more than
seven however much higher it goes.

It does not touch `sectors` or `rings`, which say how finely a shape is cut rather than how much of
it there is — that is what `detail` is for. A tree takes `parts` and does nothing with it: its
`branches` decide what a species is rather than how much of it there is. It is accepted so that a
scene can set `parts` on everything it builds without having to know which kinds answer to it.

## Bush options

| Option | Default | Meaning |
| --- | --- | --- |
| `seed`, `name`, `scale` | `1`, `"Bush"`, `1` | Identity and local scale |
| `color` | green RGBA | Foliage base color |
| `stemColor` | brown RGBA | Interior stem color |
| `stemWidth` | `2` | Half-width of the twigs at the foot |
| `width`, `height` | `72`, `42` | Overall proportions |
| `style` | `"mound"` | `mound`, `spreading` (wide and low) or `upright` (narrow and tall) |
| `lobes` | `3` | Foliage masses, up to 7: a row resting on the ground, and on fuller bushes a few piled on top |
| `berries` | `0` | Small bright berries over the front lobes |
| `berryColor` | red RGBA | Berry colour |
| `sectors` | `8` | Facet density of each foliage mass |
| `shadow` | `true` | Draw the soft ground shadow |

A dark inner mass reaches the ground under the foliage, so a bush reads as one grounded shrub. Each
foliage mass is filled with irregular facets and lit as a dome, like a small crown, and sways as a
whole in both vector and pixel wind modes, carrying its berries. Berries fall with the blooms towards
winter.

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
| `moss` | `0.25` | How much of the upward-facing stone grows moss, 0 to 1; `false` for none |
| `mossColor` | green RGBA | Moss colour; a theme takes it from its foliage |
| `rubble` | `3` | Small stones scattered at the foot |
| `edgeColor` | pale gray RGBA | Optional facet-line color |
| `edgeWidth` | `0` | Facet-line width; zero disables outlines |
| `shadow` | `true` | Draw the soft ground shadow |

Each stone is a convex outline cut by straight lines into flat faces, each lit as one plane
leaning outwards from the middle of the stone, so stones read as chiselled with sharp edges. Moss
grows in patches inset from the edges of the faces that look up (from above, on whatever stands
highest), and rubble lies at the foot. Moss is a herb to the seasons, drying to straw through autumn.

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
| `moss` | `0` | Moss on the host rock, 0 to 1; `false` for none |
| `mossColor` | green RGBA | Moss colour |
| `rubble` | `2` | Small stones scattered at the foot |
| `shadow` | `true` | Draw the soft ground shadow independently of the base |

## Undergrowth

Every undergrowth kind takes `seed`, `name`, `scale`, `shadow`, `detail`, `theme` and `view`, like
the other nature assets. Grass and ferns sway in the wind (by `windFlex`); mushrooms, logs, cacti and
ground cover stay still.

### Grass options (`PolyTrees.newGrass`)

| Option | Default | Description |
| --- | --- | --- |
| `color` | green RGBA | Blade colour |
| `width`, `height` | `34`, `30` | Size of the tuft |
| `blades` | `9` | How many blades |
| `windFlex` | `1` | How far the wind bends it |

### Fern options (`PolyTrees.newFern`)

| Option | Default | Description |
| --- | --- | --- |
| `color` | green RGBA | Frond colour |
| `width`, `height` | `64`, `42` | Size of the fern |
| `fronds` | `7` | How many fronds |
| `windFlex` | `1` | How far the wind bends it |

### Mushroom options (`PolyTrees.newMushroom`)

| Option | Default | Description |
| --- | --- | --- |
| `style` | `"round"` | Cap shape: `round`, `flat` or `cone` |
| `color`, `stemColor`, `spotColor` | red, cream, white | Cap, stem and spot colours |
| `width`, `height` | `24`, `26` | Cap width and overall height of the biggest mushroom |
| `caps` | `1` | How many mushrooms in the cluster, up to 5 |
| `spots` | `true` | Pale spots on the caps |

### Log options (`PolyTrees.newLog`)

| Option | Default | Description |
| --- | --- | --- |
| `style` | `"log"` | `log` (lying on the ground) or `stump` |
| `color`, `woodColor`, `mossColor` | brown, tan, green | Bark, cut wood and moss colours |
| `width`, `height` | `90`, `24` (stump `40`, `30`) | Length and thickness, or a stump's width and height |
| `moss` | `0.3` | How much moss grows along a log, 0 to 1; `false` for none |

### Cactus options (`PolyTrees.newCactus`)

| Option | Default | Description |
| --- | --- | --- |
| `style` | `"saguaro"` | `saguaro` (a trunk with arms), `barrel` or `prickly` (prickly pear pads) |
| `color`, `flowerColor` | green, pink | Body and flower colours |
| `width`, `height` | `18`, `72` | Trunk width and height; barrels and pads scale from them |
| `arms` | `2` | Saguaro arms (up to 3), or how many pads a prickly pear grows |
| `bloom` | `true` | Flowers on top |

### Ground cover options (`PolyTrees.newGroundCover`)

| Option | Default | Description |
| --- | --- | --- |
| `style` | `"clover"` | `clover`, `moss`, `pebbles` or `leaves` |
| `color` | green RGBA | Colour, varied a little per piece |
| `palette` | `false` | A list of colours to pick from instead, such as autumn leaves |
| `width`, `height` | `70`, `16` | The patch's width, and from the side how deep it is |
| `count` | `12` | How many pieces |
| `shadow` | `false` | Ground cover lies flat, so it has no soft shadow by default |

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
