local Scene3D = require("tuascene3d")
local Trees = require("polytrees")
local Geometry = require("polytrees3d.geometry")

local Nature = {}
local format = {
  {"VertexPosition", "float", 3},
  {"VertexTexCoord", "float", 2},
  {"VertexNormal", "float", 3},
}

function Nature.mesh(source, options)
  local rows, extent, colors, width, height = Geometry.build(source, options)
  local pixels = love.image.newImageData(width, height)
  for i, color in ipairs(colors) do
    pixels:setPixel((i - 1) % width, math.floor((i - 1) / width), color[1], color[2], color[3], 1)
  end
  local palette = love.graphics.newImage(pixels)
  pixels:release()
  palette:setFilter("nearest", "nearest")
  local buffer = love.graphics.newMesh(format, rows, "triangles", "static")
  buffer:setTexture(palette)
  -- LÖVE retains the texture until Scene3D releases the mesh.
  palette:release()
  return Scene3D.adoptMesh(buffer, extent)
end

-- Bake once, centered on the root, with transparent pixels outside the silhouette.
-- Keep all state local so loading an asset cannot disturb the next draw.
function Nature.billboard(asset, options)
  assert(asset.view == "side", 'polytrees3d: billboard needs view = "side"')
  options = options or {}
  local scale = options.scale or 1
  assert(type(scale) == "number" and scale > 0 and scale < math.huge, "polytrees3d: invalid billboard scale")
  local renderer = options.renderer or Trees.newRenderer({windEnabled = false})
  local left, top, right, bottom = asset:bounds()
  local margin = renderer.windEnabled and math.ceil((renderer.windStrength * 3 + 4) * scale) or 1
  local half = math.ceil(math.max(-left, right) * scale) + margin
  local base = math.ceil(-top * scale) + margin
  local height = base + math.ceil(math.max(0, bottom) * scale)
  local canvas = love.graphics.newCanvas(half * 2, height, {dpiscale = 1})
  local g = love.graphics
  g.push("all")
  local ok, problem = pcall(function()
    g.reset()
    g.setCanvas(canvas)
    g.clear(0, 0, 0, 0)
    renderer:draw(asset, half, base, {scale = scale, shadow = false})
  end)
  g.pop()
  if not ok then
    canvas:release()
    error(problem, 2)
  end
  local pixels = canvas:newImageData()
  canvas:release()
  local image = g.newImage(pixels)
  pixels:release()
  return image
end

return Nature
