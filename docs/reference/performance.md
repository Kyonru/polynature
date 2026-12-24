---
icon: lucide/gauge
---

# Performance

## Choosing a representation

| Workload | Build once | Reuse each frame |
| --- | --- | --- |
| Interactive 2D grove | One renderer and seeded assets | Update wind and pushers, then draw |
| Large 2D background | Scatter with a limited variant pool and batching | Pass the camera bounds to `drawScene` |
| Nearby 3D trees | A mesh per variant or a small patch | Place or draw the shared mesh |
| Distant plants | One image per silhouette, then a billboard batch | Submit visible cells with optional sway |

## 3D costs

The adapter makes a temporary Lua vertex table during construction. Each triangle becomes three
vertices with eight floats apiece, or 96 bytes of vertex data before driver overhead. The patch
shares one palette texture. A merged patch repeats every instance's triangles and culls as a unit.
For a large forest, divide the ground into patches or reuse one tree mesh at several poses.
Start with `detail = 0.5` for distant trees. Compare the same view and seed as you tune.

Baking a billboard performs a canvas readback and an image upload. Do that when loading, reuse the
image, and release batches before the images they borrow. Keep a renderer around when baking many
variants. Pixel dimensions grow with the bake scale on both axes.

## Earlier 2D measurements

These are illustrative measurements from the original gallery, specific to its scene and host.
They cover the 2D renderer only.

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
