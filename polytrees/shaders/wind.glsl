extern number elapsed;
extern number strength;
extern number phase;
extern number direction; // -1 to 1: 0 sways evenly both ways, otherwise leans that way

vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    // Tips and upper leaves travel farther than the dense lower crown. A slow
    // gust rides over the regular breeze to avoid mechanical looping.
    float exposure = clamp(0.50 - vertex_position.y / 96.0, 0.18, 1.0);
    float breeze = sin(elapsed * 1.65 + phase + vertex_position.y * 0.031);
    float gust = sin(elapsed * 0.47 + phase * 1.73) * 0.42;
    float flutter = sin(elapsed * 2.70 + phase * 0.63
        + vertex_position.x * 0.021 - vertex_position.y * 0.014);
    // A wind direction leans everything downwind; its gusts push further rather than back.
    float wave = breeze * 1.25 + gust;
    float sway = wave * (1.0 - abs(direction)) + direction * (1.25 + 0.55 * wave);
    vertex_position.x += (sway + flutter * 0.16) * strength * 1.75 * exposure;
    vertex_position.y += flutter * strength * 0.24 * exposure;
    return transform_projection * vertex_position;
}
