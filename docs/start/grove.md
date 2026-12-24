---
icon: lucide/trees
---

# Your first grove

Run `love . --scene` from the repository root. Walk with **A** and **D**,
press **Space** to push plants away, and change biome, season and time with **B**, **N** and **T**.

## Keep plants interactive

Generate the scene once. A static batch combines the rigid scenery while plants can still
react to a pusher. This example uses the mouse in the same coordinate system as the plants.

```lua
local Trees = require("polytrees")
local renderer = Trees.newRenderer()
local grove = Trees.scatter({
  biome = "forest",
  width = 800,
  height = 100,
  y = 380,
  seed = 3,
  batch = "static",
})

function love.update(dt)
  local x, y = love.mouse.getPosition()
  renderer:setPushers({ { x = x, y = y, radius = 90, strength = 22 } })
  renderer:update(dt)
end

function love.draw()
  renderer:drawScene(grove, { shadows = "cast" })
end
```

## Move the camera

A long forest benefits from culling. Replace the draw callback, keeping the pusher in
scene coordinates by adding `cameraX` to the mouse X position.

```lua
local cameraX = 120
function love.draw()
  love.graphics.push()
  love.graphics.translate(-cameraX, 0)
  renderer:drawScene(grove, {
    shadows = "soft",
    cull = { x = cameraX, y = 0, width = 800, height = 600 },
  })
  love.graphics.pop()
end
```

For a background without interactions, try `batch = true`. See
[scenes and biomes](../API.md#scenes-and-biomes) for custom plant lists, spacing,
clumps and masks. [Measure the tradeoffs](../reference/performance.md) before
choosing a batch size.
