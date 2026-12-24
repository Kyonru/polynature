---
icon: lucide/mountain
---

# Scatter on terrain

Build a compact patch directly in world units. The mask keeps a path clear of roots.
The elevation function places each accepted root on the ground.

```lua
local Nature = require("polytrees3d")
local world = Scene3D.world({ lighting = "daylight" })
local forest = Nature.scatter({
  biome = "forest",
  width = 12,
  depth = 8,
  seed = 19,
  detail = 0.5,
  mask = function(x: number, z: number)
    return math.abs(x - 6) > 0.75
  end,
  elevation = function(x: number, z: number)
    return 0.4 * math.sin(x) * math.cos(z)
  end,
})

if forest then
  local model: SceneModelAsset = { parts = { { mesh = forest } } }
  world:addModel(model, { position = { x = 0, y = 0, z = 0 } })
end
```

This covers 12 by 8 units and leaves a path 1.5 units wide. Branches can still
overhang the path. If the mask rejects every candidate, `forest` is `nil`.
Draw the world as in [the complete scene](meshes.md#a-complete-scene).
Release the world, then call `forest:release()` if the patch exists.

## Match an existing heightfield

For a Scene3D heightfield, call `field:surface(x, z)` and return its first result.
The adapter samples elevation once per accepted placement. Coordinates are local
to the patch. If you translate the patch, add its horizontal offset before sampling
and subtract its vertical offset from the returned height.

Use `Nature.batch` for hand-placed objects along the path. For a large area,
[split the ground into patches](../reference/performance.md) so the camera can cull
each one separately.
