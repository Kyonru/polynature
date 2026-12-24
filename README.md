# Polynature

Generate low-poly trees, flowers, grass, rocks and minerals from a seed. Draw them in
**LÖVE 11.5** or turn them into **3D meshes and billboards** with [Tua](https://github.com/Kyonru/tua).
Use `polytrees` for 2D drawing and `polytrees3d` for native low-poly geometry in world units.
All geometry and colors come from code.

![Maple Island rendered in Tua with a seeded meadow, autumn maple and grass billboards](docs/island.png)

## Try it

Run these from the repository root with LÖVE on your path. The third command also needs
Tua and Make.

| Command | What opens |
| --- | --- |
| `love .` | [Gallery](docs/start/gallery.md) with editable presets, seed controls and sprite sheet export |
| `love . --scene` | [Walkable forest](docs/start/grove.md) with wind, a moving camera and a day cycle |
| `make run` | [Maple Island](docs/tua/index.md) with a rotating camera, mesh shadows and swaying grass |

## Add a tree

Copy [polytrees/](polytrees/) into your LÖVE game beside `main.lua`, or into your Tua source
directory beside `main.tua`. Keep the shaders and type declarations. Include the [MIT license](LICENSE)
with your distribution.

```lua
local Trees = require("polytrees")
local oak = Trees.newTree({ species = "oak", seed = 42 })
local renderer = Trees.newRenderer()

function love.update(dt)
  renderer:update(dt)
end

function love.draw()
  renderer:draw(oak, 320, 420)
end
```

![The 2D gallery with vector and pixel rendering](docs/gallery.gif)

## Take it into 3D

Copy [polytrees3d/](polytrees3d/) alongside `polytrees/` and enable Scene3D in `tua.toml`.
Generate assets once, then reuse them at different positions.

```lua
local Trees = require("polytrees")
local Nature = require("polytrees3d")

local pine = Nature.newTree({ species = "pine", seed = 42, height = 3 })
local grass = Nature.billboard(Trees.newGrass({ seed = 23 }))
```

Use `Nature.batch` to combine placements in one mesh or `Nature.scatter` to plant a
seeded biome on uneven terrain. The [mesh guide](docs/tua/meshes.md) compares native
trees with meshes converted from existing 2D artwork.

Open the [complete 3D example](examples/tua/src/main.tua) to see how the camera, terrain,
lighting, billboard batch and cleanup fit together.

## Documentation

- [Installation and first steps](docs/start/index.md)
- [Tua setup and typed imports](docs/tua/index.md)
- [Meshes](docs/tua/meshes.md), [billboards](docs/tua/billboards.md) and [terrain placement](docs/tua/terrain.md)
- [Generator, renderer and biome reference](docs/API.md) and [3D adapter reference](docs/reference/scene3d.md)
- [Contributing and local documentation](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [MIT](LICENSE)
