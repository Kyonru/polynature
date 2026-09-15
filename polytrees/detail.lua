-- Detail: how many triangles assets are built from. 1 is the kit's own look; lower gives fewer,
-- bolder facets, higher finer faceting. It scales crown points, bush lobe facets, rock faces,
-- petals and stem segments together, so one number moves everything between chunky low poly and
-- smooth. Assets take a `detail` option; without one they use the default set here, read when
-- they are built. Pure Lua.
local Detail = {
  value = 1,
  minimum = 0.1,
  maximum = 4,
}

local function check(detail)
  assert(type(detail) == "number" and detail >= Detail.minimum and detail <= Detail.maximum,
    "polytrees: detail must be a number from " .. Detail.minimum .. " to " .. Detail.maximum)
  return detail
end

-- The default detail for assets built from now on.
function Detail.set(detail)
  Detail.value = check(detail)
end

-- An asset's detail: its own if given, otherwise the default.
function Detail.resolve(detail)
  if detail == nil then return Detail.value end
  return check(detail)
end

return Detail
