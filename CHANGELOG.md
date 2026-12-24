# Changelog

## Unreleased

- Generate all eleven families directly in world units with `polytrees3d`. The native
  pine follows the proportions and tier rotation of Tua's island. Build a static
  batch or scatter whole biomes without generating 2D artwork first.

- Added Luau declarations to `polytrees` and an optional `polytrees3d` adapter for Tua.
  Build static meshes from top-view assets or whole scatter patches and bake side views
  into reusable billboard images.
- Added the Maple Island example, native rendering checks, and a Zensical documentation site.
- Added an MIT license and contribution instructions.

## 0.3.0

### Added

- **Top view.** Every asset can be generated seen from straight above (`view = "top"`), with wind
  that sways taller parts further and cast shadows that fall away from the light by height. Pines
  stack as layered tiers.
- **Scenes and biomes.** `PolyTrees.scatter` fills an area with seeded assets from a biome: largest
  first with room around each, clumps, understory plants, `avoid` circles, a `mask`, and a pool of
  variants per entry so big scenes build quickly. Six biomes are built in (forest, meadow, taiga,
  swamp, desert, crystal) and `registerBiome` adds more. `renderer:drawScene` draws a scene with
  culling and a shadow mode.
- **Undergrowth.** Grass, ferns, mushrooms, logs and stumps, cacti (saguaro, barrel, prickly pear)
  and ground cover (clover, moss, pebbles, fallen leaves), each in both views.
- **Seasons, snow and growth.** `renderer:setSeason` turns broadleaf crowns in autumn and drops their
  leaves and blooms by winter, dries grass and dulls evergreens; `renderer:setSnow` settles snow on
  what faces up. Both run on the GPU. Trees take `growth` (sapling to full size) and `evergreen`.
- **Interaction.** `renderer:setPushers` bends plants away from a passer-by and `renderer:addImpulse`
  throws them back from a burst.
- **Time of day and occlusion.** `renderer:setTimeOfDay` moves the light and grades the scene from
  sunrise to night, over any theme, with `getSkyColor` for a matching background;
  `renderer:setOcclusion` darkens assets towards their base.
- **Batching by instancing.** `scatter({batch = true})` or `PolyTrees.batchScene` draws one mesh per
  different asset, once for every copy, with that copy's place, size and wind phase per instance: a
  top-view forest of 5,000 assets draws in 6 ms and 600 calls instead of 37 ms and 10,000, from
  9.7 MB of meshes rather than the 135 MB a copy of every asset's triangles would take. Plants keep
  their wind, a tree's clump by clump; `batch = "static"` keeps plants reacting to pushers.
- **Sprite sheets.** `PolyTrees.newSheet` renders assets, or wind frames of them, into an image
  with frame rectangles and origins, and saves it as PNG and JSON.
- **Better shapes.** The ten crown shapes now differ (flat umbrella, tall column, bottom-heavy pear,
  weeping droop, windswept leaning downwind, spiky star) and each seats its crown at its own height,
  so trunks and limbs show. Bushes rest on a dark inner mass reaching the ground, take a style
  (mound, spreading, upright) and berries. Flower stems curve, leaves are slender and arching, and
  puffs are dandelion seed heads.
- **Layered sway.** Each crown clump sways on its own phase over the crown's bend, as a bush's lobes
  do, drawn alone or instanced in a batch.
- **Weathered stone.** Rocks and minerals settle into the ground with a dark skirt, grow moss in
  patches on the faces that look up, and scatter rubble at their foot (`moss`, `mossColor`,
  `rubble`); moss dries to straw through autumn.
- **Rendering styles** (since 0.2.0): GPU lighting from any direction, rich, classic and toon colour
  styles, facet-outline surfaces, custom GLSL styles, post effects (outline, oil paint, custom),
  themes with colour grading, cast shadows and a detail level.
- **Checks.** `love trees --test` runs the kit's own checks headlessly and exits non-zero if any
  fail: GPU lighting against the CPU reference, custom styles and post effects, scattered scenes,
  batching and instanced wind, clump sway, pushers, and sprite sheets.
- An example scene (`love trees --scene`) and a gallery with a clickable toolbar, Undergrowth,
  Growth and Scenes pages, and sheet export.

### Changed

- Assets are drawn from meshes lit on the GPU: 72 bytes a vertex, and 84 for trees and scene
  batches, which carry the wind each clump and copy sways by.
- Renderer shadow modes are `none`, `soft` and `cast`; `drawScene` defaults to `none`.
- A batched scene is one chunk across by default instead of 2048 units, and the uniforms every batch
  of a scene shares are sent once a frame rather than once a group. Together those take a top-view
  forest of 5,000 assets from 6.4 ms in 596 draw calls to 4.7 ms in 316.
- A bush lobe sets its inner points along rays within its outline instead of throwing them at the
  rectangle around it and testing each one, and a stone of three faces or fewer skips a relaxation
  that has nothing to settle. A bush builds in 0.58 ms where it took 1.20, a stone in 0.35 against
  0.40, and both look as they did.
- `moss = false` grows no moss on logs, rocks and minerals, the same as `moss = 0`, instead of
  raising an error.
- Moss from above grows on the faces that stand high against their own stone, rather than against
  the whole asset's height, so a mineral's low host rock grows it too.
- A facet built from a hand-shaded colour keeps the colour it was shaded from and carries its tone
  as a bias, so the colour style lights it: lit faces lean warm and shaded ones cool, instead of
  being mixed towards white or black before any light reaches them.
- A tuft of grass and a cluster of crystals set their parts a golden angle apart instead of dividing
  a circle between them, so neither reads as spokes and no two clusters repeat. Ferns, bush lobes
  and the leaves at a flower's foot keep even spacing, having too few parts for the golden angle to
  fill the circle without leaving a gap.
- A stone is cut into the ground closest to each of a handful of seeds, settled by two rounds of
  Lloyd's relaxation, rather than split by random lines. Its faces come out round and much of a
  size instead of as slivers, at every size of stone and every detail, and a small flat stone now
  has a face that stands above the rest for moss to catch on.
- A bush's lobes read their outline at a turned angle rather than at the angle itself, so a lobe
  carries bulges and inlets at two sizes instead of being a circle with one wave and some jitter on
  it. It is what a bush is built from in both views.
- The crystals of a cluster walk around the colour they were given, a step of a cosine palette
  apart, so a cluster is a family of neighbouring hues instead of one colour at several
  brightnesses. How far they walk follows how much colour there is to walk with: a pale quartz
  stays a pale quartz rather than becoming a handful of pastels.
- Moss patches take their shape from where they sit on the stone rather than from the face they
  grow on, so a patch has lobes and inlets instead of being its face again at a smaller size, and
  the moss reads as one growth across a stone rather than as a mark on each face. It also holds its
  shape far better as the detail changes than the old patch did.
- `parts` scales how much an asset is made of with one number — a bush's lobes, a cluster's
  crystals, a tuft's blades, the rubble at a stone's foot — so a kind's counts need not be named one
  by one. A count given by name is left as it was asked for, and `parts` moves only the rest.
- The gallery can set `parts` and `style` for the assets on a page, where before only the view, the
  theme, the detail and the seed could be changed and everything else was fixed in its presets. Both
  keep out of the toolbar on pages they have nothing to say about, and `TREES_PARTS` and
  `TREES_STYLE` set them for captures as the other settings do.
- Selecting an asset in the gallery opens a panel of the settings its kind is built from, stepped a
  row at a time, so a mineral's crystals or a bush's lobes can be tried by eye rather than edited in
  a preset and run again. The cards give up the room it takes rather than sitting under it. A card
  can be put back as its preset had it, and written out as the call that would build exactly what is
  on screen — onto the clipboard and into a `.lua` file beside the sprite sheets — so that what was
  found by eye can be used as it stands.
- Two more post effects: `dither`, which cuts colour to a few steps and lets a four by four pattern
  decide which way each pixel rounds, so what would be a band becomes a weave, and `posterize`,
  which makes the same cut without the pattern. Both work in either render mode, as the outline and
  paint effects already did.
- Pixel rendering can be coarse or fine: the gallery's render setting steps through vector and pixel
  at 2×, 3×, 4× and 6×, `TREES_PIXEL=4` says which to start at, and `renderer:setPixelGrid` sets how
  coarse the wind's steps are so a swaying leaf lands on the pixels it is drawn with.
