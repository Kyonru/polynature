// The PolyTrees material. The vertex stage moves the mesh for wind and lights each facet; the
// pixel stage hands the lit colour to a surface style. Colour styles and surfaces are spliced
// in by materials.lua at the two marked places, so every combination is one compiled shader.
//
// Per vertex, from meshes.lua: FacetBase (base colour), FacetNormal (unit direction the facet
// faces), FacetShade (bias, lowest and highest share of the light, per-facet random) and
// FacetCorner (which corner of its triangle this is; edges inside a split polygon read past 1).

varying vec4 vLit;
varying vec3 vCorner;
varying vec4 vShade;

#ifdef VERTEX
attribute vec4 FacetBase;
attribute vec3 FacetNormal;
attribute vec4 FacetShade;
attribute vec3 FacetCorner;

// Wind. windMode 0 leaves the mesh still; 1 bends it by height, with nothing at `bendBase`
// and the full `lean` and `lift` at `bendSpan` above it (eased when `ease` is 1, snapped to
// `grid` when above 0); 2 sways it like foliage, more towards the top.
uniform int windMode;
uniform float lean;
uniform float lift;
uniform float bendBase;
uniform float bendSpan;
uniform float ease;
uniform float grid;
uniform float elapsed;
uniform float strength;
uniform float phase;
uniform float direction;

// Light: a unit direction in screen space (x right, y down, z towards the viewer). A facet
// facing it by `lightNeutral` is unshaded; `lightGain` sets how strongly facing changes that.
uniform vec3 lightDirection;
uniform float lightNeutral;
uniform float lightGain;

// Colour style settings, for styles that use them.
uniform vec3 warm;
uniform vec3 cool;
uniform float warmth;
uniform float shadowDepth;
uniform float coolness;
uniform float saturation;

// Colour grade, for a scene's mood: saturation and brightness multipliers, and a tint the colour
// leans towards by `gradeTintAmount`. The defaults (1, 1, white, 0) change nothing.
uniform float gradeSaturation;
uniform float gradeBrightness;
uniform vec3 gradeTint;
uniform float gradeTintAmount;

// Whatever the colour style declares for itself.
//COLOR_STYLE_DECLARATIONS

// A base colour lit by a shade amount from -1 (fully shaded) to 1 (fully lit).
vec3 styleColor(vec3 base, float amount) {
//COLOR_STYLE
}

vec4 position(mat4 transform_projection, vec4 vertex_position) {
    if (windMode == 1) {
        float share = clamp((bendBase - vertex_position.y) / max(bendSpan, 0.0001), 0.0, 1.0);
        if (ease > 0.5) share = share * share * (3.0 - 2.0 * share);
        vec2 offset = vec2(lean, lift) * share;
        if (grid > 0.0) offset = floor(offset / grid + 0.5) * grid;
        vertex_position.xy += offset;
    } else if (windMode == 2) {
        float exposure = clamp(0.50 - vertex_position.y / 96.0, 0.18, 1.0);
        float breeze = sin(elapsed * 1.65 + phase + vertex_position.y * 0.031);
        float gust = sin(elapsed * 0.47 + phase * 1.73) * 0.42;
        float flutter = sin(elapsed * 2.70 + phase * 0.63
            + vertex_position.x * 0.021 - vertex_position.y * 0.014);
        float wave = breeze * 1.25 + gust;
        float sway = wave * (1.0 - abs(direction)) + direction * (1.25 + 0.55 * wave);
        vertex_position.x += (sway + flutter * 0.16) * strength * 1.75 * exposure;
        vertex_position.y += flutter * strength * 0.24 * exposure;
    }

    float facing = dot(FacetNormal, lightDirection);
    float amount = clamp((facing - lightNeutral) * lightGain, FacetShade.y, FacetShade.z);
    amount = clamp(amount + FacetShade.x, -1.0, 1.0);
    vec3 color = clamp(styleColor(FacetBase.rgb, amount), 0.0, 1.0);
    float gradeLuma = dot(color, vec3(0.299, 0.587, 0.114));
    color = mix(vec3(gradeLuma), color, gradeSaturation) * gradeBrightness;
    color = mix(color, gradeLuma * gradeTint, gradeTintAmount);
    vLit = vec4(clamp(color, 0.0, 1.0), FacetBase.a);
    vCorner = FacetCorner;
    vShade = FacetShade;
    return transform_projection * vertex_position;
}
#endif

#ifdef PIXEL
// Whatever the surface declares for itself.
//SURFACE_DECLARATIONS

// The final colour of a facet's pixel: `lit` is its lit colour, `corner` its place in the
// triangle, `shade` its bias, light limits and random value, `screen` the pixel position.
vec4 surface(vec4 lit, vec3 corner, vec4 shade, vec2 screen) {
//SURFACE
}

vec4 effect(vec4 color, Image tex, vec2 texture_coords, vec2 screen_coords) {
    return surface(vLit, vCorner, vShade, screen_coords) * color;
}
#endif
