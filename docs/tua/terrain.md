---
icon: lucide/mountain
---

# Scatter on terrain

Use one mesh for a compact patch of scenery. The generator picks the plants and
spacing in pixels. The adapter samples the ground once per entry in world units.

```lua
local Trees = require("polytrees")
local Nature = require("polytrees3d")

local patch = Trees.scatter({
  biome = "forest",
  view = "top",
  width = 384,
  height = 256,
  seed = 19,
  detail = 0.5,
  mask = function(x: number, y: number)
    return math.abs(x - 192) > 24
  end,
})

local function elevation(x: number, z: number): number
  return 0.4 * math.sin(x) * math.cos(z)
end

local mesh = Nature.mesh(patch, { pixelsPerUnit = 32, elevation = elevation })
```

This covers 12 by 8 units. The mask leaves a 1.5-unit strip free of roots.
Plants can still overhang the path. Use the mesh with [the same pose and draw
callback as a single tree](meshes.md#a-complete-scene).

## Match an existing heightfield

If your game already has a Scene3D heightfield, sample `field:surface(x, z)`
and return its first result. Place the patch at the origin when the scatter coordinates
are already absolute. For a translated patch, add the pose's horizontal offset before
sampling and subtract its vertical offset from the returned height.

| Input | Units | When applied |
| --- | --- | --- |
| Scatter `x`, `y`, `width`, `height`, mask, spacing | Generator pixels | Before choosing entries |
| Entry `scale` and asset `scale` | Multipliers | Applied to the shape around its root |
| `elevation(x, z)` | Local world units | Once for each root at construction |
| Mesh pose | World units and radians | When placing the finished patch |

A mask can reject every candidate. Check `#patch.entries > 0` before building that patch.
Skip 2D batching when you only need a mesh. See [performance](../reference/performance.md)
for guidance on splitting a large area.
