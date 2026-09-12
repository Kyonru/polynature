# Procedural low-poly trees

A standalone LÖVE 11.5 example that recreates the visual language of faceted
low-poly trees using only 2D drawing primitives. Every canopy is a deterministic
mesh of colored triangles; trunks, branches, and soft shadows are procedural too.
There are no image assets. An optional vertex shader bends only the canopy,
giving leaves and bushes a layered breeze-and-gust motion while trunks remain
rooted. Pixel mode uses grid-snapped canopy motion so animated edges stay crisp.
Trees alternate between slender classic trunks and wider, multi-fork faceted
trunks; triangulated joint caps keep every generated limb visibly connected.

## Run

```sh
/Applications/love.app/Contents/MacOS/love trees
```

Controls:

- `Space` or `R`: generate a new set of 24 trees
- Click a tree: show its palette name and reproducible seed
- `P`: switch between smooth vector rendering and 3x nearest-neighbor pixel art
- `W`: toggle animated canopy wind
- `[` / `]`: decrease or increase wind strength
- `S`: save a timestamped `procedural-trees-*.png` in LÖVE's save directory
- `Escape`: quit

The gallery is responsive, but its 6-by-4 layout is clearest at the default
1280-by-800 window size. `tree.lua` is independent from the gallery and can be
copied into another LÖVE project as a small procedural tree renderer.
