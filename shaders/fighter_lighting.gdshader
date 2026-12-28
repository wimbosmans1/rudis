shader_type canvas_item;
render_mode unshaded;

// Job 92 lighting. Apply to a dedicated body CanvasItem only. Lighting values are ASSUMED.
// frame_rect is the current atlas cell in normalized UV: origin.xy, size.zw.
uniform vec4 frame_rect = vec4(0.0, 0.0, 0.125, 0.2);
uniform float facing = 1.0; // -1 when the fighter is mirrored to face left
uniform float flash = 0.0;
uniform float opacity = 1.0;

#define ALPHA_AT(uv) texture(TEXTURE, clamp((uv), frame_rect.xy + px * 0.5, frame_rect.xy + frame_rect.zw - px * 0.5)).a

float bayer4(vec2 p) {
    vec2 q = mod(floor(p), 4.0);
    int i = int(q.x) + int(q.y) * 4;
    float m[16] = float[16](0., 8., 2., 10., 12., 4., 14., 6., 3., 11., 1., 9., 15., 7., 13., 5.);
    return (m[i] + 0.5) / 16.0;
}

void fragment() {
    vec4 c = texture(TEXTURE, UV);
    if (c.a < 0.01) {
        discard;
    }
    vec2 px = vec2(1.0) / vec2(textureSize(TEXTURE, 0));
    vec2 local = floor((UV - frame_rect.xy) / frame_rect.zw * 128.0);
    vec2 sun_dir = vec2(-facing, 0.0); // world sunlight always comes from upper left
    float a_up = ALPHA_AT(UV + vec2(0.0, -px.y));
    float a_side = ALPHA_AT(UV + sun_dir * px);
    float a_up2 = ALPHA_AT(UV + vec2(0.0, -2.0 * px.y));
    float a_side2 = ALPHA_AT(UV + sun_dir * 2.0 * px);
    float a_down = ALPHA_AT(UV + vec2(0.0, px.y));
    float a_opp = ALPHA_AT(UV - sun_dir * px);
    float d = bayer4(local);

    vec3 col = c.rgb * vec3(1.035, 1.005, 0.925);
    col = mix(col, vec3(196.0, 160.0, 108.0) / 255.0, 0.04);
    vec3 sun = vec3(255.0, 224.0, 151.0) / 255.0;
    vec3 ochre = vec3(211.0, 164.0, 91.0) / 255.0;

    bool rim = a_up < 0.5 || a_side < 0.5;
    if (rim) {
        col = mix(col, sun, 0.45);
    } else if ((a_up2 < 0.5 || a_side2 < 0.5) && d < 0.65) {
        col = mix(col, sun, 0.25);
    }
    float low = clamp((local.y - 82.0) / 37.0, 0.0, 1.0);
    if (low > 0.0 && d < low * 0.85) {
        col = mix(col, ochre, 0.06 + 0.20 * low);
    }
    if (a_down < 0.5 && local.y > 55.0) {
        col = mix(col, ochre, 0.28);
    }
    if (!rim && a_opp < 0.5) {
        col *= vec3(0.86, 0.83, 0.81);
    }
    col = mix(clamp(col, 0.0, 1.0), vec3(1.0), flash);
    COLOR = vec4(clamp(col, 0.0, 1.0), c.a * opacity);
}
