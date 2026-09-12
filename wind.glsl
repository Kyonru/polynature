extern number elapsed;
extern number strength;
extern number phase;

vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    // Tips and upper leaves travel farther than the dense lower crown. A slow
    // gust rides over the regular breeze to avoid mechanical looping.
    float exposure = clamp(0.46 - vertex_position.y / 108.0, 0.12, 1.0);
    float breeze = sin(elapsed * 1.65 + phase + vertex_position.y * 0.031);
    float gust = sin(elapsed * 0.47 + phase * 1.73) * 0.38;
    vertex_position.x += (breeze + gust) * strength * exposure;
    return transform_projection * vertex_position;
}
