shader_type canvas_item;
render_mode unshaded;
uniform vec2 focus = vec2(0.5);

void fragment() {
    vec2 p = (UV - focus) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
    float falloff = smoothstep(0.03, 0.94, length(p * vec2(0.98, 1.14)));
    vec3 base = mix(vec3(0.19, 0.32, 0.43),vec3(0.036, 0.066, 0.13),falloff);
    float dots = length(fract(p * 72.0) - 0.5);
    float strength = smoothstep(0.20, 0.69, length(p)) * (1.0 - smoothstep(0.028,0.12,dots));
    COLOR = vec4(base + strength * 0.068,1.0);
}
