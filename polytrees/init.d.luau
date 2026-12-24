-- Public interface for require("polytrees"). The implementation is ordinary Lua.
export type Color = { number }
export type Palette = { Color }
export type View = "side" | "top"
export type Species =
  "oak"
  | "birch"
  | "maple"
  | "willow"
  | "acacia"
  | "baobab"
  | "pine"
  | "cypress"
export type Shape =
  "round"
  | "umbrella"
  | "column"
  | "pear"
  | "wild"
  | "broad"
  | "droop"
  | "conifer"
  | "windswept"
  | "spiky"
export type Kind =
  "tree"
  | "bush"
  | "flower"
  | "rock"
  | "mineral"
  | "grass"
  | "fern"
  | "mushroom"
  | "log"
  | "cactus"
  | "groundcover"
export type Grade = {
  saturation: number?,
  brightness: number?,
  tint: Color?,
  tintAmount: number?,
}
export type Theme = {
  foliage: Palette?,
  stone: Palette?,
  blooms: Palette?,
  bloomCenters: Palette?,
  crystals: Palette?,
  bark: Color?,
  warm: Color?,
  cool: Color?,
  grade: Grade?,
}
export type ThemeSpec = "spring" | "autumn" | "night" | "desert" | Theme
export type Asset = {
  kind: Kind,
  name: string,
  seed: number,
  view: View,
  scale: number,
  shadow: boolean,
  --- Return left, top, right and bottom relative to the asset origin before wind.
  bounds: (self: Asset) -> (number, number, number, number),
  triangleCount: (self: Asset) -> number,
}
export type TreeOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,

  species: Species?,
  width: number?,
  shape: Shape?,
  rings: number?,
  sectors: number?,
  trunkHeight: number?,
  trunkWidth: number?,
  trunkColor: Color?,
  trunkStyle: ("classic" | "forked")?,
  branches: number?,
  canopyLift: number?,
  arrangement: ("clustered" | "tiered" | "branched")?,
  lobeShape: Shape?,
  branchDepth: number?,
  branchSpread: number?,
  branchRatio: number?,
  branchLength: number?,
  branchReach: number?,
  forkChance: number?,
  trunkTaper: number?,
  clumpSize: number?,
  clumpAspect: number?,
  clumpDroop: number?,
  clumpShape: Shape?,
  palette: Palette?,
  tiers: number?,
  evergreen: boolean?,
  growth: number?,
}
export type BushOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,

  width: number?,
  lobes: number?,
  sectors: number?,
  stemWidth: number?,
  stemColor: Color?,
  style: ("mound" | "spreading" | "upright")?,
  berries: number?,
  berryColor: Color?,
}
export type FlowerOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,

  centerColor: Color?,
  stemColor: Color?,
  bloomSize: number?,
  petals: number?,
  flowers: number?,
  spread: number?,
  style: ("mixed" | "daisy" | "star" | "lotus" | "tulip" | "spike" | "puff")?,
  stemWidth: number?,
  leaves: number?,
  leafSize: number?,
  windFlex: number?,
}
export type RockOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,

  width: number?,
  pieces: number?,
  sectors: number?,
  mergeChance: number?,
  palette: (Palette | false)?,
  edgeColor: Color?,
  edgeWidth: number?,
  moss: number?,
  mossColor: Color?,
  rubble: number?,
}
export type MineralOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,

  width: number?,
  crystals: number?,
  style: ("mixed" | "pointed" | "prism" | "diamond")?,
  baseVisible: boolean?,
  baseHeight: number?,
  baseColor: Color?,
  moss: number?,
  mossColor: Color?,
  rubble: number?,
}
export type GrassOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,
  read width: number?,
  blades: number?,
  windFlex: number?,
}
export type FernOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,
  read width: number?,
  fronds: number?,
  windFlex: number?,
}
export type MushroomOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,

  width: number?,
  stemColor: Color?,
  spotColor: Color?,
  caps: number?,
  style: ("round" | "flat" | "cone")?,
  spots: boolean?,
}
export type LogOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,

  width: number?,
  woodColor: Color?,
  mossColor: Color?,
  moss: number?,
  style: ("log" | "stump")?,
}
export type CactusOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,

  width: number?,
  flowerColor: Color?,
  arms: number?,
  style: ("saguaro" | "barrel" | "prickly")?,
  bloom: boolean?,
}
export type GroundCoverOptions = {
  seed: number?,
  name: string?,
  color: Color?,
  height: number?,
  scale: number?,
  shadow: boolean?,
  view: View?,
  detail: number?,
  parts: number?,
  theme: ThemeSpec?,

  width: number?,
  count: number?,
  palette: (Palette | false)?,
  style: ("clover" | "moss" | "pebbles" | "leaves")?,
}
export type BiomeEntry = {
  kind: Kind,
  spacing: number,
  name: string?,
  species: Species?,
  weight: number?,
  scale: { number }?,
  clump: { number }?,
  clumpSpread: number?,
  colors: Palette?,
  understory: boolean?,
  options: (
    TreeOptions
    | BushOptions
    | FlowerOptions
    | RockOptions
    | MineralOptions
    | GrassOptions
    | FernOptions
    | MushroomOptions
    | LogOptions
    | CactusOptions
    | GroundCoverOptions
  )?,
}
export type Biome = { entries: { BiomeEntry }, density: number?, theme: ThemeSpec? }
export type ScatterOptions = {
  width: number,
  height: number,
  x: number?,
  y: number?,
  biome: (string | Biome)?,
  seed: number?,
  view: View?,
  density: number?,
  detail: number?,
  theme: ThemeSpec?,
  avoid: { { x: number, y: number, radius: number } }?,
  mask: ((x: number, y: number) -> boolean)?,
  variants: (number | false)?,
  batch: ("static" | "all" | boolean)?,
  batchChunk: number?,
}
export type Entry = {
  asset: Asset,
  x: number,
  y: number,
  scale: number,
  kind: Kind,
  name: string,
  phase: number,
}
export type Scene = {
  entries: { Entry },
  view: View,
  biome: string,
  x: number,
  y: number,
  width: number,
  height: number,
}
export type BatchOptions = { mode: ("all" | "static")?, chunk: number?, size: number? }
export type DrawOptions = { scale: number?, shadow: boolean?, phase: number? }
export type SceneOptions = {
  shadows: ("none" | "soft" | "cast")?,
  cull: { x: number, y: number, width: number, height: number }?,
  cullMargin: number?,
}
export type Pusher = { x: number, y: number, radius: number?, strength: number? }
export type Uniform = number | boolean | { number } | Image | Canvas
export type Values = { [string]: Uniform }
export type Effect = { body: string, declarations: string?, values: Values? }
export type RendererOptions = {
  windStrength: number?,
  windEnabled: boolean?,
  windDirection: (number | { number } | { x: number, y: number })?,
  pixelMode: boolean?,
  pixelGrid: number?,
  shaderPath: string?,
  colorStyle: string?,
  surface: string?,
  styleValues: Values?,
  light: ({ number } | { x: number, y: number, z: number })?,
  season: number?,
  snow: number?,
  timeOfDay: number?,
  occlusion: number?,
}
export type LightColors = {
  warm: Color?,
  cool: Color?,
  warmth: number?,
  shadowDepth: number?,
  coolness: number?,
  saturation: number?,
}
export type Renderer = {
  elapsed: number,
  shaderError: string?,
  windEnabled: boolean,
  windStrength: number,
  pixelMode: boolean,
  pixelGrid: number,
  getMaterial: (self: Renderer) -> (Shader?, string?),
  update: (self: Renderer, dt: number) -> (),
  draw: (self: Renderer, asset: Asset, x: number, y: number, options: DrawOptions?) -> (),
  drawScene: (self: Renderer, scene: Scene | { Entry }, options: SceneOptions?) -> number,
  beginShadows: (self: Renderer) -> (),
  drawShadow: (self: Renderer, asset: Asset, x: number, y: number, options: DrawOptions?) -> (),
  endShadows: (self: Renderer) -> (),
  setPushers: (self: Renderer, list: { Pusher }?) -> (),
  addImpulse: (
    self: Renderer,
    impulse: { x: number, y: number, radius: number?, strength: number?, duration: number? }
  ) -> (),
  setPixelMode: (self: Renderer, enabled: boolean) -> (),
  setPixelGrid: (self: Renderer, size: number) -> (),
  setWindEnabled: (self: Renderer, enabled: boolean) -> (),
  toggleWind: (self: Renderer) -> (),
  setWindStrength: (self: Renderer, strength: number) -> (),
  setWindDirection: (self: Renderer, x: number, y: number?) -> (),
  getWindDirection: (self: Renderer) -> (number, number),
  setLight: (self: Renderer, x: number, y: number, z: number) -> (),
  getLight: (self: Renderer) -> (number, number, number),
  setSeason: (self: Renderer, season: number) -> (),
  getSeason: (self: Renderer) -> number,
  setSnow: (self: Renderer, amount: number, color: Color?) -> (),
  getSnow: (self: Renderer) -> number,
  setColorStyle: (self: Renderer, style: string?) -> (),
  getColorStyle: (self: Renderer) -> string,
  setSurface: (self: Renderer, surface: string) -> (),
  getSurface: (self: Renderer) -> string,
  setStyleValue: (self: Renderer, name: string, value: Uniform) -> (),
  getStyleValue: (self: Renderer, name: string) -> Uniform?,
  setGrade: (self: Renderer, grade: Grade?) -> (),
  setTimeOfDay: (self: Renderer, time: number?) -> (),
  getTimeOfDay: (self: Renderer) -> number?,
  getSkyColor: (self: Renderer) -> (number, number, number),
  setOcclusion: (self: Renderer, amount: number) -> (),
  getOcclusion: (self: Renderer) -> number,
  setLightColors: (self: Renderer, colors: LightColors) -> (),
  setTheme: (self: Renderer, theme: ThemeSpec?) -> (),
}
export type SheetOptions = {
  assets: { Asset },
  renderer: Renderer?,
  frames: number?,
  frameTime: number?,
  startTime: number?,
  columns: number?,
  padding: number?,
  scale: number?,
  shadow: boolean?,
  pixelScale: number?,
}
export type Frame = {
  asset: number,
  frame: number,
  name: string,
  x: number,
  y: number,
  width: number,
  height: number,
  originX: number,
  originY: number,
}
export type Sheet = {
  image: ImageData,
  canvas: Canvas,
  frames: { Frame },
  cellWidth: number,
  cellHeight: number,
  columns: number,
  rows: number,
  encode: (self: Sheet) -> FileData,
  save: (self: Sheet, filename: string) -> string,
  quads: (self: Sheet, image: Image | Canvas) -> { Quad },
  describe: (self: Sheet) -> string,
}
export type Post = {
  setValue: (self: Post, name: string, value: Uniform) -> (),
  apply: (self: Post, source: Canvas, x: number?, y: number?, sx: number?, sy: number?) -> (),
}
export type Library = {
  VERSION: string,
  shapes: { [string]: boolean },
  arrangements: { [string]: boolean },
  trunkStyles: { [string]: boolean },
  species: { Species },
  themes: { string },
  biomes: { string },
  new: (options: TreeOptions?) -> Asset,
  --- Generate a seeded tree. Use view = "top" for a Scene3D mesh.
  newTree: (options: TreeOptions?) -> Asset,
  newBush: (options: BushOptions?) -> Asset,
  newFlower: (options: FlowerOptions?) -> Asset,
  newRock: (options: RockOptions?) -> Asset,
  newMineral: (options: MineralOptions?) -> Asset,
  newGrass: (options: GrassOptions?) -> Asset,
  newFern: (options: FernOptions?) -> Asset,
  newMushroom: (options: MushroomOptions?) -> Asset,
  newLog: (options: LogOptions?) -> Asset,
  newCactus: (options: CactusOptions?) -> Asset,
  newGroundCover: (options: GroundCoverOptions?) -> Asset,
  --- Create shared 2D drawing state. Update it once per frame.
  newRenderer: (options: RendererOptions?) -> Renderer,
  --- Bake assets into a canvas with per-frame origins and PNG export.
  newSheet: (options: SheetOptions) -> Sheet,
  newTheme: (spec: ThemeSpec) -> Theme,
  newPost: (chain: { string | { string | Values } }?) -> Post,
  --- Populate a rectangle measured in pixels. Use a mask to reserve paths.
  scatter: (options: ScatterOptions) -> Scene,
  --- Rebuild the 2D batch after changing placements.
  batchScene: (scene: Scene, options: BatchOptions?) -> Scene,
  registerBiome: (name: string, spec: Biome) -> (),
  registerPost: (name: string, spec: Effect) -> (),
  registerSurface: (name: string, spec: Effect) -> (),
  registerColorStyle: (name: string, spec: Effect) -> (),
  setColorStyle: (style: string) -> (),
  getColorStyle: () -> string,
  defaults: () -> TreeOptions,
  speciesOptions: (name: Species, seed: number) -> TreeOptions,
  setDetail: (detail: number) -> (),
  getDetail: () -> number,
}
local function interface(): Library
  error("analysis-only PolyTrees interface")
end

return interface()
