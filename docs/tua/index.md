---
icon: lucide/box
---

# Tua and Scene3D

Tua reads each module's `init.d.luau` file and ships the Lua implementation. Install the
folders in your project. You can keep using the same modules from plain Lua.

## Run Maple Island

![A rotating island of mesh trees with swaying grass billboards](../island.png)

From the root of Polynature, run `make run` with Tua, Make and LÖVE 11.5 installed.
The camera orbits the meadow automatically. The demo builds one maple with
`Nature.newTree`, two pines with `Nature.batch`, and the meadow with `Nature.scatter`. Watch the maple change silhouette as you
move around it. The grass turns with the camera and sways in the wind.

On macOS, use `make run LOVE=/Applications/love.app/Contents/MacOS/love` if LÖVE is
outside your path. Set `TUA=/path/to/tua` in the same command to choose a local build.

## Add it to your project

| What you need | Copy into your source folder | Import |
| --- | --- | --- |
| 2D assets, scenes, sprite sheets and types | `polytrees/` | `local Trees = require("polytrees")` |
| Meshes and billboard images | Both `polytrees/` and `polytrees3d/` | Also use `local Nature = require("polytrees3d")` |

Keep the folder names, the declarations and `polytrees/shaders/material.glsl`. Include
the MIT license with the published game. For a new 3D project use this `tua.toml`.
Omit the last section for a 2D project.

```toml
language = "luau"
source = "src"
out = "build"
target = "love11-luajit"

[scene3d]
enabled = true
```

Open the project folder in VS Code or VSCodium with the
[Tua extension](https://github.com/Kyonru/tua). In `src/main.tua`, type `Trees.`
after the import to browse constructors. Use exported types to check a reusable preset.

```lua
local Trees = require("polytrees")
local preset: Trees.TreeOptions = { species = "birch", seed = 84 }
local tree: Trees.Asset = Trees.newTree(preset)
```

Run `tua check` for diagnostics, then `tua build` and `love build`. A misspelt
species such as `"brich"` should fail the check. If it passes, look for a missing
`polytrees/init.d.luau` or the wrong project root.

## Pick a representation

| Use case | Guide | What changes at runtime |
| --- | --- | --- |
| 2D game with living plants | [Your first grove](../start/grove.md) | Wind, lighting, seasons, reactions |
| A tree seen from all sides | [Plant a mesh](meshes.md) | Camera, placement and Scene3D lighting |
| Many distant plants | [Bake billboards](billboards.md) | Camera facing, placement and optional batch sway |
| A field on uneven ground | [Scatter on terrain](terrain.md) | Move the patch as a unit, rebuild after terrain edits |
