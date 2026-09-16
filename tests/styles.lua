-- Custom colour styles, surfaces and post effects compile, draw, and recompile when re-registered;
-- broken GLSL is reported rather than thrown away.
local PolyTrees = require("polytrees")

return function(Tests)
  Tests.case("custom styles and surfaces", function(H)
    PolyTrees.registerSurface("testStipple", {
      declarations = "uniform float dots;",
      body = [[
    float d = fract(sin(dot(floor(screen / dots), vec2(12.9898, 78.233))) * 43758.5453);
    return vec4(lit.rgb * (0.85 + 0.15 * step(0.5, d)), lit.a);
  ]],
    })
    PolyTrees.registerColorStyle("testMono", [[
    float v = 0.5 + amount * 0.4;
    return vec3(v);
]])
    local renderer = PolyTrees.newRenderer({surface = "testStipple", colorStyle = "testMono",
      styleValues = {dots = 2}, windEnabled = false})
    assert(renderer:getMaterial(), tostring(renderer.shaderError))

    local tree = PolyTrees.new({species = "oak", seed = 1, shadow = false})
    local data = H.image(200, 200, function() renderer:draw(tree, 100, 190) end)
    local drawn, grey = 0, true
    for y = 0, 199 do
      for x = 0, 199 do
        local r, g, b, a = data:getPixel(x, y)
        if a > 0.9 then
          drawn = drawn + 1
          if math.abs(r - g) > 0.02 or math.abs(g - b) > 0.02 then grey = false end
        end
      end
    end
    assert(drawn > 500, "the custom colour style drew almost nothing")
    assert(grey, "the custom colour style should have drawn a grey tree")

    local before = renderer:getMaterial()
    PolyTrees.registerSurface("testStipple", "    return lit;\n")
    assert(renderer:getMaterial() ~= before, "a re-registered surface did not recompile")
    assert(not pcall(PolyTrees.registerSurface, "testBroken", {}), "a surface without a body must fail")

    local faulty = PolyTrees.newRenderer({surface = "plain", colorStyle = "rich"})
    PolyTrees.registerColorStyle("testTypo", "    return vec3(nope);\n")
    faulty:setColorStyle("testTypo")
    local material, problem = faulty:getMaterial()
    assert(material == nil and problem and problem:find("failed to compile"),
      "a broken colour style should report its compile error")

    -- Post effects: a chain compiles and draws over a canvas.
    PolyTrees.registerPost("testInvert", {body = [[
    vec4 c = Texel(tex, uv);
    return vec4((vec3(1.0) - c.rgb / max(c.a, 0.0001)) * c.a, c.a);
]]})
    local source = love.graphics.newCanvas(120, 120)
    love.graphics.push("all")
    love.graphics.setCanvas(source)
    love.graphics.clear(0, 0, 0, 0)
    PolyTrees.newRenderer({windEnabled = false}):draw(tree, 60, 115, {scale = 0.6})
    love.graphics.setCanvas()
    love.graphics.pop()
    local post = PolyTrees.newPost({"testInvert", "outline", {"paint", {paintRadius = 2}}})
    local after = H.image(120, 120, function() post:apply(source, 0, 0) end)
    local _, _, count = H.centre(after)
    assert(count > 200, "the post chain drew almost nothing")
    return "compiled, drew, recompiled, reported errors"
  end)
end
