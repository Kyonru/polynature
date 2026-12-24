---
icon: lucide/images
---

# Bake billboards

Bake a **side-view** plant once, then reuse the resulting LÖVE Image. This keeps
the original 2D silhouette, palette and shader shading. A billboard is flat, so a
mesh is a better choice for an overhead camera or a close inspection.

## One plant

Add this after importing `Nature` in [the mesh example](meshes.md). Choose the texture
resolution with `scale` and the on-screen plant's world size with `height`.

```lua
local Trees = require("polytrees")
local flower = Trees.newFlower({ style = "daisy", seed = 8 })
local image = Nature.billboard(flower, { scale = 2 })
local feet = { x = 1, y = 0, z = 0 }
```

Replace the draw call inside `love.draw` with the following.

```lua
world:draw(camera, "solid", function(frame: SceneFrame)
  frame:billboard(image, feet, { height = 0.65, facing = "upright" })
end)
```

Release the image after its final draw.

## A field with wind

For repeated silhouettes, prepare a batch once. This example reuses the image above.

```lua
local placements: { SceneBillboardPlacement } = {}
for i = 1, 100 do
  placements[i] = {
    position = { x = (i % 10) * 0.5, y = 0, z = math.floor((i - 1) / 10) * 0.5 },
    height = 0.5,
  }
end
local plants = Scene3D.billboardBatch(image, placements, 4)
local sway = { x = 0.2, z = 0.05, phase = 0, waveX = 1.3, waveZ = 0.5 }
```

1. In `love.update`, advance `sway.phase += dt * 2.5`.
2. Inside the solid draw callback, call `frame:billboardBatch(plants, 40, sway)`.
3. In `love.quit`, release `plants` first and `image` second.

A supplied renderer captures its current season, light and wind pose. Bake another
image when that appearance changes. For continuous motion, animate the batch instead
of reading back an image each frame.
