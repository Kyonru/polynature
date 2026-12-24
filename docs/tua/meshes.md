---
icon: lucide/boxes
---

# Plant a mesh

Use a mesh for a nearby tree. Walk around it and the branches overlap differently.
The adapter uses the generator's **top view** because it records each corner's height
above the ground. Map X and Y become world X and Z. Height becomes world Y.

![Maple Island seen from a second angle](../orbit.png)

## A complete scene

After [setup](index.md#add-it-to-your-project), save this as `src/main.tua`.
The trunk starts at the origin. The camera circles the tree.

```lua
local Trees = require("polytrees")
local Nature = require("polytrees3d")
local world = Scene3D.world()
local camera = Scene3D.camera({ projection = "perspective", fovY = math.rad(45) })
local oak = Trees.newTree({ view = "top", species = "oak", seed = 42 })
local mesh = Nature.mesh(oak)
local pose: SceneMeshPose = { position = { x = 0, y = 0, z = 0 } }
local angle = 0

function love.update(dt: number)
  angle += dt * 0.3
end

function love.draw()
  local w, h = love.graphics.getDimensions()
  camera:setViewport(0, 0, w, h)
  camera:lookAt({ x = math.sin(angle) * 6, y = 3, z = math.cos(angle) * 6 }, { x = 0, y = 1.5, z = 0 })
  world:draw(camera, "solid", function(frame: SceneFrame)
    frame:mesh(mesh, pose)
  end)
end

function love.quit()
  world:release()
  mesh:release()
end
```

## Size and placement

By default 32 generator pixels make one world unit. A 64-pixel trunk at scale 1
is two units high. Set `pixelsPerUnit = 64` to halve the whole asset.
To plant a second copy, call `frame:mesh` with the same mesh and a new pose.

For sunlight and shadows, use a daylight world and register the mesh once during
setup. Remove the per-frame submission for that mesh.

```lua
local world = Scene3D.world({ lighting = "daylight" })
local model: SceneModelAsset = { parts = { { mesh = mesh } } }
world:addModel(model, pose)
```

The result is static render geometry. Add separate collision shapes for solid trunks.
For moving foliage, use [billboard sway](billboards.md) or the 2D renderer.
