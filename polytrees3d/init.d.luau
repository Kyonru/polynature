local Trees = require("polytrees")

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
  --- Build once from a top-view asset or nonempty patch. Release after the final draw.
  mesh: (source: Trees.Asset | Trees.Scene, options: MeshOptions?) -> SceneMeshAsset,
  --- Bake a side-view asset into a reusable transparent Image. The caller owns the image.
  billboard: (asset: Trees.Asset, options: BillboardOptions?) -> Image,
}
  error("analysis-only PolyTrees Scene3D interface")
end

return interface()
