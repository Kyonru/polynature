---
icon: lucide/boxes
---

# Plant a mesh

Start with `Nature.newTree` for a tree you can walk around. It builds a mesh
directly in world units, with a tapered trunk, solid crowns and flat normals.
Change the seed for another specimen or move the same mesh to several poses.

![A converted pine with visible rings on the left and a native pine with three solid tiers on the right](../pines.png)

Both trees use seed 42 and stand three units tall. The left tree converts a top-view
drawing with `Nature.mesh` (124 triangles). The right tree uses `Nature.newTree`
(56 triangles). Its three overlapping cones follow the proportions of Tua's island pines.

## A complete scene

After [setup](index.md#add-it-to-your-project), save this as `src/main.tua`.
The trunk starts at the origin. The camera circles the tree.

```lua
local Nature = require("polytrees3d")
local world = Scene3D.world({ lighting = "daylight" })
world.sun:setDirection({ x = 0.7, y = -0.85, z = 0.45 })
local camera = Scene3D.camera({ projection = "perspective", fovY = math.rad(45) })
local mesh = Nature.newTree({ species = "pine", seed = 42, height = 3 })
local pose: SceneMeshPose = { position = { x = 0, y = 0, z = 0 } }
local model: SceneModelAsset = { parts = { { mesh = mesh } } }
world:addModel(model, pose)
local angle = 0

function love.update(dt: number)
  angle += dt * 0.3
end

function love.draw()
  local w, h = love.graphics.getDimensions()
  camera:setViewport(0, 0, w, h)
  camera:lookAt({ x = math.sin(angle) * 6, y = 3, z = math.cos(angle) * 6 }, { x = 0, y = 1.5, z = 0 })
  world:draw(camera, "solid")
end

function love.quit()
  world:release()
  mesh:release()
end
```

## Place a group

For identical trees, call `world:addModel` again with the same model and a different pose.
For a fixed group with different sizes, species or colors, build one mesh and place it once.

```lua
local Nature = require("polytrees3d")
local grove = Nature.batch({
  { kind = "tree", species = "pine", height = 3, position = { x = -1, y = 0, z = 0 } },
  { kind = "tree", species = "birch", height = 2.8, position = { x = 1, y = 0, z = 1 } },
  { kind = "rock", height = 0.6, seed = 23, position = { x = 0, y = 0, z = -1 } },
})
```

Use `grove` in place of `mesh` in the complete scene. The three placements share
one palette, one local origin and one lifetime. Add separate collision shapes for
trunks and rocks. For a larger area, [scatter on terrain](terrain.md).

## Convert existing artwork

When you already use top-view assets, `Nature.mesh` can reuse their exact generated
facets. Map X and Y become local X and Z. Height becomes local Y. By default 32
generator pixels make one world unit. Pass `pixelsPerUnit = 64` to halve the size.

```lua
local Trees = require("polytrees")
local Nature = require("polytrees3d")
local oak = Trees.newTree({ view = "top", species = "oak", seed = 42 })
local mesh = Nature.mesh(oak, { pixelsPerUnit = 64 })
```

Both paths produce static render geometry. Use [billboard sway](billboards.md)
for moving foliage. See the [3D reference](../reference/scene3d.md) for every family.
