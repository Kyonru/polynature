---
icon: lucide/sprout
---

# Getting started

Install [LÖVE 11.5](https://love2d.org/) and download
[Polynature](https://github.com/Kyonru/polynature). Open a terminal at the repository
root and run `love .`. On macOS you can use `/Applications/love.app/Contents/MacOS/love .`.

![Gallery showing trees, flowers and rocks in two rendering modes](../gallery.gif)

Press **Space** for another seed, **F** to change views, or **E** to export a sprite sheet.
The [gallery guide](gallery.md) lists the other controls.

## Draw your first tree

Copy the whole `polytrees/` folder beside your game's `main.lua`. Keep the shader at
`polytrees/shaders/material.glsl`. For typed code see [Tua setup](../tua/index.md).

```lua
local Trees = require("polytrees")
local renderer
local tree

function love.load()
  renderer = Trees.newRenderer({ windStrength = 3 })
  tree = Trees.newTree({ species = "birch", seed = 12, scale = 2 })
end

function love.update(dt)
  renderer:update(dt)
end

function love.draw()
  love.graphics.clear(0.76, 0.87, 0.92)
  renderer:draw(tree, 400, 460)
end
```

Run `love .` in the game folder. The trunk meets the ground at (400, 460).
Move the tree by changing those coordinates. Change `species` to `"pine"` for a
different crown or add `theme = "autumn"` to the tree options.

If the tree stays still, check `renderer.shaderError` and the shader path.
Next, [scatter a grove](grove.md) or [build a 3D tree](../tua/meshes.md).
