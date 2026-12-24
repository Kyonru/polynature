---
icon: lucide/box
---

# Scene3D adapter

`local Nature = require("polytrees3d")` imports the optional [Tua integration](../tua/index.md).
Build assets once with an active LÖVE graphics context. Each native constructor
returns a `SceneMeshAsset` for `world:addModel` or `frame:mesh`. Use a daylight
world to see lighting on the faces. Release each mesh after its last placement.

## Native constructors

| Constructor | Shape | Default height |
| --- | --- | --- |
| `Nature.newTree` | Tapered trunk with branches and crowns, or stacked pine tiers | 3 |
| `Nature.newBush` | Overlapping leaf clusters | 0.77 |
| `Nature.newRock` | Irregular faceted stone | 0.83 |
| `Nature.newMineral` | Cluster of pointed prisms on a stone base | 1.18 |
| `Nature.newFlower` | Stem with leaves, petals and a center | 0.47 |
| `Nature.newGrass` | Clump of curved blades | 0.35 |
| `Nature.newFern` | Arching fronds with leaflets | 0.57 |
| `Nature.newMushroom` | Stem and domed cap | 0.31 |
| `Nature.newLog` | Fallen log with cut ends | 0.46 |
| `Nature.newCactus` | Faceted stem with two arms | 1.82 |
| `Nature.newGroundCover` | Small spreading clumps | 0.12 |

All constructors accept an optional table. Height is measured along Y, including for
a horizontal log. Each mesh is generated around its own ground origin.

| Field | Default | Meaning |
| --- | --- | --- |
| `height` | By family | Positive size in world units. Scales all three axes together. |
| `seed` | 1 | Local deterministic random stream |
| `detail` | 1 | Values from 0.1 to 4. Below 0.75 selects low detail, 1.5 and up selects high. |
| `theme` | Family colors | A PolyTrees theme or preset name |
| `color` | From theme or family | Main RGB color in [0, 1]. Overrides the theme. |

`Nature.newTree` also accepts `species` (oak by default), `trunkColor`, `turn`
in radians and `tiers` for a pine (2 to 8, default 3). Species include oak, birch,
maple, willow, acacia, baobab, pine and cypress. Native geometry uses opaque
palette colors and per-face normals. The default pine costs 36, 56 or 76 triangles
at low, normal or high detail. These are fixed construction settings.

## Nature.batch

`Nature.batch(placements)` combines a nonempty list into one static mesh.
Each record takes a `kind`, a local `position = { x, y, z }` and the same optional
fields as its constructor. Kind names are lowercase, including `groundcover`.
Use `kind = "tree", species = "pine"` for a pine. [Placement example](../tua/meshes.md#place-a-group)

## Nature.scatter

`Nature.scatter(options)` returns one mesh, or `nil` if no roots fit. Supply positive
`width` and `depth` in world units. Optional `x` and `z` set the starting corner
(default 0, 0). Choose a registered `biome` name (default forest), `seed`, positive
`density`, `detail` and `theme`. The optional callbacks `mask(x, z)` and
`elevation(x, z)` select candidates and place roots in the same coordinate system.

Native scatter reuses biome spacing, weights, clumps, entry scales, species and
colors. The catalog uses 32 pixels per world unit. Native forms use their own
proportions and ignore 2D-only styling options. To reproduce a particular 2D layout
and its presets, pass the original top-view scene to `Nature.mesh` instead.
[Terrain example](../tua/terrain.md)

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
