local Trees = require("polytrees")

export type Options = {
  seed: number?,
  height: number?,
  detail: number?,
  color: Trees.Color?,
  theme: Trees.ThemeSpec?,
}
export type TreeOptions = {
  seed: number?,
  height: number?,
  detail: number?,
  color: Trees.Color?,
  theme: Trees.ThemeSpec?,
  species: Trees.Species?,
  trunkColor: Trees.Color?,
  tiers: number?,
  turn: number?,
}
export type Placement = {
  kind: Trees.Kind,
  position: ScenePoint,
  seed: number?,
  height: number?,
  detail: number?,
  color: Trees.Color?,
  theme: Trees.ThemeSpec?,
  species: Trees.Species?,
  trunkColor: Trees.Color?,
  tiers: number?,
  turn: number?,
}

export type ScatterOptions = {
  width: number,
  depth: number,
  x: number?,
  z: number?,
  seed: number?,
  detail: number?,
  theme: Trees.ThemeSpec?,
  density: number?,
  biome: string?,
  elevation: ((x: number, z: number) -> number)?,
  mask: ((x: number, z: number) -> boolean)?,
}
export type MeshOptions = {
  --- Generator pixels per world unit. Defaults to 32.
  pixelsPerUnit: number?,
  --- Local Y, sampled once at each root in world units.
  elevation: ((x: number, z: number) -> number)?,
}
export type BillboardOptions = {
  renderer: Trees.Renderer?,
  scale: number?,
}
local function interface(): {
  --- Build a native tree in world units. The default pine uses three overlapping tiers.
  newTree: (options: TreeOptions?) -> SceneMeshAsset,
  newBush: (options: Options?) -> SceneMeshAsset,
  newRock: (options: Options?) -> SceneMeshAsset,
  newMineral: (options: Options?) -> SceneMeshAsset,
  newFlower: (options: Options?) -> SceneMeshAsset,
  newGrass: (options: Options?) -> SceneMeshAsset,
  newFern: (options: Options?) -> SceneMeshAsset,
  newMushroom: (options: Options?) -> SceneMeshAsset,
  newLog: (options: Options?) -> SceneMeshAsset,
  newCactus: (options: Options?) -> SceneMeshAsset,
  newGroundCover: (options: Options?) -> SceneMeshAsset,
  --- Combine local placements into one static mesh with a shared palette.
  batch: (placements: { Placement }) -> SceneMeshAsset,
  --- Scatter a biome in world units. Returns nil when no roots fit.
  scatter: (options: ScatterOptions) -> SceneMeshAsset?,
  --- Build once from a top-view asset or nonempty patch. Release after the final draw.
  mesh: (source: Trees.Asset | Trees.Scene, options: MeshOptions?) -> SceneMeshAsset,
  --- Bake a side-view asset into a reusable transparent Image. The caller owns the image.
  billboard: (asset: Trees.Asset, options: BillboardOptions?) -> Image,
}
  error("analysis-only PolyTrees Scene3D interface")
end

return interface()
