---
icon: lucide/box
---

# Scene3D adapter

`local Nature = require("polytrees3d")` imports the optional [Tua integration](../tua/index.md).
Both calls need an active LÖVE graphics context. Use them during setup.

## Nature.mesh

`Nature.mesh(source, options?)` returns a `SceneMeshAsset` for a top-view
`Trees.Asset` or nonempty `Trees.Scene`.

| MeshOptions field | Default | Meaning |
| --- | --- | --- |
| `pixelsPerUnit` | `32` | Finite positive number of generator pixels per world unit |
| `elevation` | Flat at zero | Function of local X and Z returning a finite Y in world units |

The adapter triangulates the generated facets and supplies flat normals, a color
palette and local bounds. Trunks, branches and stems have volume. Thin parts such
as petals, leaves and grass blades are surfaces. Ground cover follows the height
of its root. Meshes are visual assets and may have open edges.

The palette captures the generated facet colors. The 2D renderer's live season,
snow, wind, interaction, strokes, post effects and shadow passes stay in 2D.
Use Scene3D lighting and shadows on a retained model. Rebuild after editing the
source or the ground. Release the mesh once after its final use.

## Nature.billboard

`Nature.billboard(asset, options?)` returns an `Image` for a side-view `Trees.Asset`.

| BillboardOptions field | Default | Meaning |
| --- | --- | --- |
| `renderer` | A fresh renderer with wind off | Optional `Trees.Renderer` with your current lighting and style |
| `scale` | `1` | Finite positive pixel multiplier for the bake |

Baking centers the origin horizontally, leaves room for the visible base, and
excludes the soft ground shadow. The output has a transparent background. Submit
it directly or use it with `Scene3D.billboardBatch`. The caller owns the image.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Missing `tuascene3d` or `SceneMeshAsset` | Enable Scene3D, run `tua build`, and launch the build directory |
| Missing shader or flat fallback colors | Keep the shader in `polytrees/shaders/` and check `renderer.shaderError` |
| Wrong view error | Use `view = "top"` for meshes or the default side view for billboards |
| Large geometry or misplaced roots | Check pixels per unit and apply the scatter offset only once |
| Empty patch error | Skip patches with no entries or relax the mask |
