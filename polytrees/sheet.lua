-- Sprite sheets: assets rendered once into an image, for engines and workflows that want pictures
-- rather than live meshes. Every cell is as big as the largest asset, with room for wind, and each
-- frame records where its asset's origin (the base of a tree, the middle of an asset from above)
-- sits in its cell.
local Renderer = require("polytrees.renderer")

local Sheet = {}
Sheet.__index = Sheet

-- Options: `assets`, a list of assets; `renderer`, whose light, style, theme, season and time of day
-- the sheet takes (a default renderer); `frames` (1), wind frames for each asset, `frameTime` (0.1)
-- seconds apart from `startTime` (0); `columns` (a square sheet, or one row of frames per asset);
-- `padding` (4) pixels inside each cell; `scale` (1); `shadow` (false), whether to include each
-- asset's soft ground shadow; and `pixelScale` (1), which renders each cell that many times smaller
-- and scales it back up without smoothing, for a pixel-art sheet.
function Sheet.new(options)
  options = options or {}
  local assets = options.assets
  assert(type(assets) == "table" and #assets > 0, "polytrees: a sheet needs a list of assets")
  local renderer = options.renderer or Renderer.new({})
  local frames = options.frames or 1
  assert(type(frames) == "number" and frames >= 1 and frames % 1 == 0, "polytrees: frames must be a whole number of at least 1")
  local scale, padding = options.scale or 1, options.padding or 4
  local pixel = math.max(1, math.floor(options.pixelScale or 1))

  -- Room for the widest and tallest asset, and for how far wind can move it between frames.
  local sway = frames > 1 and renderer.windEnabled and renderer.windStrength * 3 + 4 or 0
  local width, height, bounds = 0, 0, {}
  for index, asset in ipairs(assets) do
    local left, top, right, bottom = asset:bounds()
    bounds[index] = {left * scale, top * scale, right * scale, bottom * scale}
    width = math.max(width, (right - left) * scale)
    height = math.max(height, (bottom - top) * scale)
  end
  local cellWidth = math.ceil((width + sway * 2 + padding * 2) / pixel) * pixel
  local cellHeight = math.ceil((height + sway + padding * 2) / pixel) * pixel
  local count = #assets * frames
  local columns = options.columns or (frames > 1 and frames or math.ceil(math.sqrt(count)))
  local rows = math.ceil(count / columns)

  local self = setmetatable({frames = {}, cellWidth = cellWidth, cellHeight = cellHeight,
    columns = columns, rows = rows}, Sheet)
  local canvas = love.graphics.newCanvas(columns * cellWidth, rows * cellHeight)
  local small = pixel > 1 and love.graphics.newCanvas(cellWidth / pixel, cellHeight / pixel)
  if small then small:setFilter("nearest", "nearest") end
  -- The sheet is drawn still: no pushers or impulses, and the renderer's own clock put back after.
  local elapsed, pushers, impulses = renderer.elapsed, renderer.pushers, renderer.impulses
  renderer.pushers, renderer.impulses = {}, {}
  love.graphics.push("all")
  love.graphics.origin()
  local index = 0
  for assetIndex, asset in ipairs(assets) do
    local box = bounds[assetIndex]
    local originX = math.floor(cellWidth / 2 - (box[1] + box[3]) / 2 + 0.5)
    local originY = math.floor(cellHeight - padding - box[4] + 0.5)
    for frame = 1, frames do
      local x, y = index % columns * cellWidth, math.floor(index / columns) * cellHeight
      renderer.elapsed = (options.startTime or 0) + (frame - 1) * (options.frameTime or 0.1)
      local drawOptions = {scale = scale / pixel, shadow = options.shadow == true}
      if small then
        love.graphics.setCanvas(small)
        love.graphics.clear(0, 0, 0, 0)
        renderer:draw(asset, originX / pixel, originY / pixel, drawOptions)
        love.graphics.setCanvas(canvas)
        love.graphics.setBlendMode("alpha", "premultiplied")
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(small, x, y, 0, pixel, pixel)
        love.graphics.setBlendMode("alpha")
      else
        love.graphics.setCanvas(canvas)
        drawOptions.scale = scale
        renderer:draw(asset, x + originX, y + originY, drawOptions)
      end
      self.frames[#self.frames + 1] = {asset = assetIndex, frame = frame, name = asset.name, x = x, y = y,
        width = cellWidth, height = cellHeight, originX = originX, originY = originY}
      index = index + 1
    end
  end
  love.graphics.pop()
  renderer.elapsed, renderer.pushers, renderer.impulses = elapsed, pushers, impulses
  self.canvas = canvas
  self.image = canvas:newImageData()
  return self
end

-- The sheet as PNG file data.
function Sheet:encode()
  return self.image:encode("png")
end

-- Writes the sheet as a PNG to `filename` in the game's save directory and returns its full path.
function Sheet:save(filename)
  assert(type(filename) == "string" and filename ~= "", "polytrees: a sheet needs a file name")
  assert(love.filesystem.write(filename, self:encode()), "polytrees: could not write " .. filename)
  return love.filesystem.getSaveDirectory() .. "/" .. filename
end

-- A quad for every frame, in order, for drawing from `image` (the sheet loaded as an Image).
function Sheet:quads(image)
  local quads = {}
  local width, height = image:getDimensions()
  for index, frame in ipairs(self.frames) do
    quads[index] = love.graphics.newQuad(frame.x, frame.y, frame.width, frame.height, width, height)
  end
  return quads
end

-- The frames as JSON, for other tools and engines: each frame's cell and the asset's origin in it.
function Sheet:describe()
  local lines = {}
  for index, frame in ipairs(self.frames) do
    lines[index] = string.format(
      '    {"asset": %d, "frame": %d, "name": "%s", "x": %d, "y": %d, "width": %d, "height": %d, "originX": %d, "originY": %d}',
      frame.asset, frame.frame, tostring(frame.name or ""):gsub('[%c"\\]', ""), frame.x, frame.y,
      frame.width, frame.height, frame.originX, frame.originY)
  end
  return string.format('{\n  "cellWidth": %d,\n  "cellHeight": %d,\n  "columns": %d,\n  "rows": %d,\n  "frames": [\n%s\n  ]\n}\n',
    self.cellWidth, self.cellHeight, self.columns, self.rows, table.concat(lines, ",\n"))
end

return Sheet
