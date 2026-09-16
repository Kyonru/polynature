-- Batched scenes draw by instancing. They must look like the same scene drawn asset by asset, sway
-- exactly as a lone asset does, and really instance rather than quietly falling back.
local PolyTrees = require("polytrees")

local function scene(view, asset, phases)
  return {view = view, entries = {
    {asset = asset, x = 150, y = view == "top" and 180 or 320, scale = 1, phase = phases[1]},
    {asset = asset, x = 470, y = view == "top" and 180 or 320, scale = 1, phase = phases[2]},
  }}
end

return function(Tests)
  Tests.case("batched scenes look the same", function(H)
    local renderer = PolyTrees.newRenderer({windStrength = 4})
    renderer.elapsed = 2.3
    local worst = 0
    for _, view in ipairs({"side", "top"}) do
      for _, biome in ipairs({"forest", "meadow", "crystal"}) do
        local options = {biome = biome, seed = 21, width = 1200, height = view == "top" and 500 or 80, view = view}
        local plain = PolyTrees.scatter(options)
        options.batch = true
        local batched = PolyTrees.scatter(options)
        local instanced = 0
        for _, item in ipairs(batched.drawList) do
          if item.batch then instanced = instanced + item.batch.count end
        end
        assert(instanced > 0, biome .. " from the " .. view .. " instanced nothing")
        local function draw(target)
          return H.image(620, 360, function()
            love.graphics.scale(0.5)
            love.graphics.translate(0, view == "top" and 40 or 640)
            renderer:drawScene(target, {shadows = "cast"})
          end)
        end
        local differing, covered = H.differing(draw(plain), draw(batched), 0.06)
        local share = differing / math.max(1, covered)
        worst = math.max(worst, share)
        assert(share < 0.05, string.format("%s from the %s differs by %.1f%% of drawn pixels",
          biome, view, share * 100))
      end
    end
    return string.format("worst %.2f%% of drawn pixels", worst * 100)
  end)

  Tests.case("instanced wind matches", function(H)
    local still = PolyTrees.newRenderer({windEnabled = false})
    local blowing = PolyTrees.newRenderer({windStrength = 12})
    blowing.elapsed = 2.3
    local cases = {
      {"top oak", PolyTrees.new({species = "oak", seed = 7, view = "top", shadow = false}), "top"},
      {"top grass", PolyTrees.newGrass({seed = 7, view = "top", shadow = false}), "top"},
      {"side grass", PolyTrees.newGrass({seed = 7, shadow = false}), "side"},
    }
    local worst = 0
    for _, case in ipairs(cases) do
      local name, asset, view = case[1], case[2], case[3]
      local phases = {0, 37.5}
      local function centre(renderer, target)
        local x, y = H.centre(H.image(620, 420, function() renderer:drawScene(target) end))
        return x, y
      end
      local baseX, baseY = centre(still, scene(view, asset, phases))
      local aloneX, aloneY = centre(blowing, scene(view, asset, phases))
      local batched = scene(view, asset, phases)
      PolyTrees.batchScene(batched, {chunk = 100000, size = 10000})
      local instanced = 0
      for _, item in ipairs(batched.drawList) do
        if item.batch then instanced = instanced + item.batch.count end
      end
      assert(instanced == 2, name .. " was not instanced (" .. instanced .. " of 2)")
      local batchX, batchY = centre(blowing, batched)
      -- The wind has to move it at all, and instancing has to move it the same way.
      local moved = math.abs(aloneX - baseX) + math.abs(aloneY - baseY)
      assert(moved > 0.05, name .. " did not move in the wind at all")
      local gap = math.abs(aloneX - batchX) + math.abs(aloneY - batchY)
      worst = math.max(worst, gap)
      assert(gap < 0.05, string.format("%s sways %.3f px differently when instanced", name, gap))
    end
    return string.format("worst %.4f px apart", worst)
  end)

  Tests.case("batches carry each height share", function()
    -- Every batched vertex packs its share of its asset's height beside the material. Losing it
    -- silently stops top-view assets swaying, so check the mesh itself.
    local asset = PolyTrees.new({species = "oak", seed = 7, view = "top", shadow = false})
    local target = scene("top", asset, {0, 12})
    PolyTrees.batchScene(target, {chunk = 100000, size = 10000})
    local mesh
    for _, item in ipairs(target.drawList) do
      if item.batch then mesh = item.batch.mesh.mesh end
    end
    assert(mesh, "the scene did not batch")
    local shares = 0
    for index = 1, mesh:getVertexCount() do
      local vertex = {mesh:getVertex(index)}
      local material = vertex[18] or 0
      if material - math.floor(material) > 0.001 then shares = shares + 1 end
    end
    assert(shares > mesh:getVertexCount() * 0.5,
      string.format("only %d of %d vertices carry a height share", shares, mesh:getVertexCount()))
    return shares .. " vertices carry their share"
  end)
end
