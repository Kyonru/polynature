// Bends a mesh sideways by height, for wind: nothing at `bendBase`, the full `lean` at
// `bendSpan` above it, and `lift` vertically in the same proportion. Tree crowns bend in a
// straight line, like a sheet of leaves; flower stems ease into the bend (`ease`). `grid`
// snaps the movement to whole pixel-art pixels, and 0 leaves it smooth.
extern number lean;
extern number lift;
extern number bendBase;
extern number bendSpan;
extern number ease;
extern number grid;

vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    float amount = clamp((bendBase - vertex_position.y) / max(bendSpan, 0.0001), 0.0, 1.0);
    if (ease > 0.5) amount = amount * amount * (3.0 - 2.0 * amount);
    vec2 offset = vec2(lean, lift) * amount;
    if (grid > 0.0) offset = floor(offset / grid + 0.5) * grid;
    vertex_position.xy += offset;
    return transform_projection * vertex_position;
}
