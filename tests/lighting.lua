-- Lighting on the GPU must match the CPU reference in lighting.lua: the same facets, coloured in
-- Lua and drawn as plain polygons, for both colour styles and several light directions.
local PolyTrees = require("polytrees")
local Lighting = require("polytrees.lighting")

-- An asset's facet lists and the offsets they are drawn at.
local function lists(object)
  local parts = {}
  if object.canopies then
    parts[1] = {object.wood, 0, 0}
    for _, canopy in ipairs(object.canopies) do
      parts[#parts + 1] = {canopy.triangles, object.lean + canopy.x, object.canopyY + canopy.y}
    end
  else
    parts[1] = {object.static, 0, 0}
    for _, list in ipairs({object.rigidGroups, object.flexible}) do
      for _, group in ipairs(list) do parts[#parts + 1] = {group.facets, 0, 0} end
    end
    for _, group in ipairs(object.animated) do parts[#parts + 1] = {group.facets, group.x, group.y} end
  end
  return parts
end

return function(Tests)
  Tests.case("lighting matches the CPU", function(H)
    local assets = {
      {"oak", function() return PolyTrees.new({species = "oak", seed = 3, shadow = false}) end},
      {"pine", function() return PolyTrees.new({species = "pine", seed = 2, shadow = false}) end},
      {"bush", function() return PolyTrees.newBush({seed = 5, shadow = false}) end},
      {"rock", function() return PolyTrees.newRock({seed = 5, pieces = 3, shadow = false}) end},
    }
    local lights = {{Lighting.defaultX, Lighting.defaultY, Lighting.defaultZ}, {0.8, 0.3, 0.4}}
    local style = PolyTrees.getColorStyle()
    local worst, failures = 0, {}
    for _, colorStyle in ipairs({"rich", "classic"}) do
      PolyTrees.setColorStyle(colorStyle)
      for _, light in ipairs(lights) do
        local lx, ly, lz = Lighting.unit(light[1], light[2], light[3])
        local renderer = PolyTrees.newRenderer({windEnabled = false, light = {lx, ly, lz}})
        assert(renderer:getMaterial(), tostring(renderer.shaderError))
        for _, entry in ipairs(assets) do
          local object = entry[2]()
          local gpu = H.image(280, 280, function() renderer:draw(object, 140, 260) end)
          local cpu = H.image(280, 280, function()
            love.graphics.translate(140, 260)
            love.graphics.scale(object.scale)
            for _, part in ipairs(lists(object)) do
              Lighting.relight(part[1], lx, ly, lz)
              love.graphics.push()
              love.graphics.translate(part[2], part[3])
              for _, facet in ipairs(part[1]) do
                love.graphics.setColor(facet.color)
                love.graphics.polygon("fill", facet.points)
              end
              love.graphics.pop()
            end
          end)
          local differing, covered = H.differing(gpu, cpu)
          local share = differing / math.max(1, covered)
          worst = math.max(worst, share)
          if share > 0.002 then
            failures[#failures + 1] = string.format("%s %s %.2f%%", colorStyle, entry[1], share * 100)
          end
        end
      end
    end
    PolyTrees.setColorStyle(style)
    assert(#failures == 0, "GPU and CPU lighting differ: " .. table.concat(failures, ", "))
    return string.format("worst %.3f%% of pixels", worst * 100)
  end)
end
