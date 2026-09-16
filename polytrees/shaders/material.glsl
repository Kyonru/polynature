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

// 1 while drawing a cast shadow (see renderer:drawShadow): the mesh is laid flat on the ground,
// stretched away from the light, and drawn in shadowColor.
uniform float shadowPass;

#ifdef VERTEX
attribute vec4 FacetBase;
attribute vec3 FacetNormal;
attribute vec4 FacetShade;
attribute vec3 FacetCorner;
attribute float FacetHeight;
attribute float FacetMaterial;

// Scene batches (see batch.lua) merge many assets into one mesh. There heights are in scene units,
// each vertex's share of its asset's height rides on the fraction of FacetMaterial, and FacetSway
// holds the asset's wind phase and how far it bends, so plants sway here, as the per-asset path
// does on the CPU, from `elapsed`, `strength` and the wind's `direction` and `directionY`.
attribute vec3 FacetSway;
uniform float batched;
uniform float directionY;

// An instanced batch draws one asset's mesh once for every copy of it: the mesh stays in the asset's
// own units, and each copy's place, size and wind phase arrive per instance.
attribute vec2 InstanceOffset;
attribute float InstanceScale;
attribute float InstancePhase;
uniform float instanced;

// Tree clumps: a tree's FacetSway holds each clump's own phase and how far it sways (0 for wood), so
// every clump moves a little on its own over the crown's bend, as bush lobes do. In a batch the
// clump's phase rides in FacetSway.z instead, since x and y carry the asset's own wind.
// `clumpSway` scales it and is 0 without wind.
uniform float clumpSway;

// Seasons, from Materials.seasonValues, act on what a facet is made of (FacetMaterial: 0 wood,
// stone and the rest, 1 broadleaf foliage, 2 evergreen, 3 grass and herbs, 4 blooms). Spring
// freshens broadleaf crowns; autumn turns them, facet by facet; `seasonBare` is the share of their
// leaves and of blooms that has fallen; winter dulls evergreens and dries grass. `snow` settles
// first on what faces up, or from above on what stands highest.
uniform float seasonSpring;
uniform float seasonAutumn;
uniform float seasonBare;
uniform float seasonWinter;
uniform float snow;
uniform vec3 snowColor;

// Occlusion darkens facets towards the asset's base: by height above the ground (from the side,
// measured from `groundOffset`), as a share of `heightSpan`, the asset's height.
uniform float occlusion;

// Top view: 1 for assets seen from straight above, whose vertices carry their height above the
// ground. windMode 3 moves each point along `topLean` by its share of `heightSpan`, so higher
// parts sway further; a cast shadow shifts each point by `shadowOffset` per unit of height.
uniform float topView;
uniform vec2 topLean;
uniform float heightSpan;
uniform vec2 shadowOffset;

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

// Cast shadows. `groundOffset` is how far the mesh's own origin sits below the asset's ground
// line (bush lobes are drawn from their centres), so heights are measured from the ground;
// `shadowSkew` is how far sideways the shadow runs per unit of height, and `shadowSquash` how
// flat it lies.
uniform float groundOffset;
uniform float shadowSkew;
uniform float shadowSquash;

// One clump's sway, from its phase (see `clumpSway` above); declared here, after the wind it reads.
vec2 clumpOffset(float clumpPhase, float share) {
    float wave = sin(elapsed * 1.9 + clumpPhase) + sin(elapsed * 0.83 + clumpPhase * 1.7) * 0.45;
    float sway = wave * (1.0 - abs(direction)) * 0.8 + direction * (0.5 + 0.3 * wave);
    return topView > 0.5
        ? vec2(sway, sin(elapsed * 1.6 + clumpPhase * 0.9) * 0.8) * share
        : vec2(sway, sin(elapsed * 2.3 + clumpPhase * 1.3) * 0.35);
}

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
    float instScale = instanced > 0.5 ? InstanceScale : 1.0;
    float instPhase = instanced > 0.5 ? InstancePhase : 0.0;
    // Height above the ground, in the scene's units, before wind or a shadow moves the vertex.
    float above = (topView > 0.5 || batched > 0.5)
        ? FacetHeight * instScale
        : max(0.0, -(vertex_position.y + groundOffset));
    // The vertex's share of its asset's height.
    float share = batched > 0.5
        ? fract(FacetMaterial) / 0.998
        : clamp(above / max(heightSpan, 0.0001), 0.0, 1.0);
    // A batch's wind, in the asset's own units; the instance below scales and snaps it.
    vec2 batchWind = vec2(0.0);
    if (batched > 0.5 && FacetSway.y > 0.0 && strength > 0.0) {
        float swayPhase = FacetSway.x + instPhase;
        if (topView > 0.5) {
            float bx = sin(elapsed * 1.65 + swayPhase) + sin(elapsed * 0.47 + swayPhase * 1.73) * 0.38;
            float by = sin(elapsed * 1.37 + swayPhase * 1.3) + sin(elapsed * 0.41 + swayPhase * 2.1) * 0.38;
            batchWind = vec2(bx * (1.0 - abs(direction)) * 0.6 + direction * (1.0 + 0.45 * bx),
                by * (1.0 - abs(directionY)) * 0.6 + directionY * (1.0 + 0.45 * by)) * strength * 1.2 * share;
        } else {
            float wave = sin(elapsed * 1.28 + swayPhase) + sin(elapsed * 0.43 + swayPhase * 1.61) * 0.38;
            float sway = wave * (1.0 - abs(direction)) + direction * (1.0 + 0.45 * wave);
            float eased = share * share * (3.0 - 2.0 * share);
            batchWind = vec2(sway * strength * 1.34, sin(elapsed * 1.71 + swayPhase * 0.73) * strength * 0.10) * eased;
        }
        // A batched tree's clumps each sway a little on their own, as they do drawn on their own.
        if (FacetSway.z > 0.0 && clumpSway > 0.0) {
            batchWind += clumpOffset(FacetSway.z + instPhase, share) * strength * clumpSway;
        }
        batchWind *= FacetSway.y;
    }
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
    if (windMode == 3) {
        vec2 offset = topLean * clamp(FacetHeight / max(heightSpan, 0.0001), 0.0, 1.0);
        if (grid > 0.0) offset = floor(offset / grid + 0.5) * grid;
        vertex_position.xy += offset;
    }
    if (batched < 0.5 && clumpSway > 0.0 && FacetSway.y > 0.0) {
        vec2 offset = clumpOffset(FacetSway.x + phase, share) * strength * clumpSway * FacetSway.y;
        if (grid > 0.0) offset = floor(offset / grid + 0.5) * grid;
        vertex_position.xy += offset;
    }
    // Where this instance stands, then the batch's wind in the scene's units, snapped to the grid.
    if (instanced > 0.5) vertex_position.xy = vertex_position.xy * InstanceScale + InstanceOffset;
    if (batched > 0.5) {
        vec2 offset = batchWind * instScale;
        if (grid > 0.0) offset = floor(offset / grid + 0.5) * grid;
        vertex_position.xy += offset;
    }
    if (shadowPass > 0.5) {
        if (topView > 0.5) {
            vertex_position.xy += shadowOffset * above;
        } else {
            float height = batched > 0.5 ? above : max(0.0, -(vertex_position.y + groundOffset));
            float ground = batched > 0.5 ? vertex_position.y + above : -groundOffset;
            vertex_position.x += height * shadowSkew;
            vertex_position.y = ground - height * shadowSquash;
        }
    }

    vec3 base = FacetBase.rgb;
    float alpha = FacetBase.a;
    float random = FacetShade.w;
    float baseLuma = dot(base, vec3(0.299, 0.587, 0.114));
    int material = int(floor(FacetMaterial + 0.001));
    if (material == 1) {
        base = mix(base, base * vec3(1.02, 1.12, 0.78) + vec3(0.05, 0.07, 0.0), seasonSpring * 0.6);
        vec3 turned = mix(vec3(0.93, 0.55, 0.12), vec3(0.78, 0.20, 0.10), random) * (0.55 + baseLuma * 1.1);
        base = mix(base, turned, clamp(seasonAutumn * 1.6 - random * 0.6, 0.0, 1.0));
        if (random < seasonBare) alpha = 0.0;
    } else if (material == 2) {
        base = mix(base, base * vec3(0.82, 0.88, 0.95), seasonWinter * 0.5);
    } else if (material == 3) {
        vec3 straw = vec3(0.74, 0.64, 0.38) * (0.6 + baseLuma * 0.9);
        base = mix(base, straw, max(seasonAutumn * 0.45, seasonWinter * 0.8));
    } else if (material == 4) {
        if (random * 0.9 + 0.05 < seasonBare) alpha = 0.0;
    }
    if (occlusion > 0.0) {
        base *= 1.0 - occlusion * 0.45 * (1.0 - smoothstep(0.0, 0.55, share));
    }
    if (snow > 0.0) {
        float up = topView > 0.5
            ? share * 0.7 + 0.3 * FacetNormal.z
            : clamp(0.2 - FacetNormal.y * 1.6, 0.0, 1.0);
        base = mix(base, snowColor, smoothstep(1.0 - snow, 1.3 - snow, up * 0.85 + random * 0.15));
    }
    // A fallen facet collapses to a point, so it costs nothing to draw and casts no shadow.
    if (alpha == 0.0) vertex_position = vec4(0.0, 0.0, 0.0, 1.0);

    float facing = dot(FacetNormal, lightDirection);
    float amount = clamp((facing - lightNeutral) * lightGain, FacetShade.y, FacetShade.z);
    amount = clamp(amount + FacetShade.x, -1.0, 1.0);
    vec3 color = clamp(styleColor(base, amount), 0.0, 1.0);
    float gradeLuma = dot(color, vec3(0.299, 0.587, 0.114));
    color = mix(vec3(gradeLuma), color, gradeSaturation) * gradeBrightness;
    color = mix(color, gradeLuma * gradeTint, gradeTintAmount);
    vLit = vec4(clamp(color, 0.0, 1.0), alpha);
    vCorner = FacetCorner;
    vShade = FacetShade;
    return transform_projection * vertex_position;
}
#endif

#ifdef PIXEL
uniform vec4 shadowColor;

// Whatever the surface declares for itself.
//SURFACE_DECLARATIONS

// The final colour of a facet's pixel: `lit` is its lit colour, `corner` its place in the
// triangle, `shade` its bias, light limits and random value, `screen` the pixel position.
vec4 surface(vec4 lit, vec3 corner, vec4 shade, vec2 screen) {
//SURFACE
}

vec4 effect(vec4 color, Image tex, vec2 texture_coords, vec2 screen_coords) {
    if (shadowPass > 0.5) return shadowColor * color;
    return surface(vLit, vCorner, vShade, screen_coords) * color;
}
#endif
