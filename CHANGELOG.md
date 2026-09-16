# Changelog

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
- **Batching.** `scatter({batch = true})` or `PolyTrees.batchScene` merges a scene into chunked
  meshes whose plants still sway on the GPU: a top-view forest of 5,000 assets draws in 4.5 ms and
  140 calls instead of 37 ms and 10,000. `batch = "static"` keeps plants interactive.
- **Sprite sheets.** `PolyTrees.newSheet` renders assets, or wind frames of them, into an image
  with frame rectangles and origins, and saves it as PNG and JSON.
- **Rendering styles** (since 0.2.0): GPU lighting from any direction, rich, classic and toon colour
  styles, facet-outline surfaces, custom GLSL styles, post effects (outline, oil paint, custom),
  themes with colour grading, cast shadows and a detail level.
- **Checks.** `love trees --test` runs the kit's own checks headlessly and exits non-zero if any
  fail: GPU lighting against the CPU reference, custom styles and post effects, scattered scenes,
  batching and instanced wind, clump sway, pushers, and sprite sheets.
- An example scene (`love trees --scene`) and a gallery with a clickable toolbar, Undergrowth,
  Growth and Scenes pages, and sheet export.

### Changed

- Assets are drawn from meshes lit on the GPU; meshes take 72 bytes a vertex.
- Renderer shadow modes are `none`, `soft` and `cast`; `drawScene` defaults to `none`.
