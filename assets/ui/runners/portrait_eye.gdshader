shader_type spatial;
render_mode cull_disabled;
uniform sampler2D diffuse : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 lid_color : source_color;
uniform vec4 eye_rect;
uniform float blink = 0.0;

void fragment() {
 vec3 eye = texture(diffuse, UV).rgb;
 // Use the surface's unwrapped UV bounds so mirrored eyes close together.
 vec2 p = (UV - eye_rect.xy) / eye_rect.zw;
 float arc = 0.10 * (1.0 - pow(abs(p.x * 2.0 - 1.0), 2.0));
 float upper = mix(-0.15, 0.68 + arc, blink);
 float lower = mix(1.15, 0.68 + arc, blink);
 float distance_to_lid = min(p.y - upper, lower - p.y);
 float edge = max(0.012, fwidth(p.y));
 vec3 lid = mix(lid_color, vec3(0.008, 0.005, 0.02), smoothstep(-0.065 - edge, -0.035, distance_to_lid));
 ALBEDO = mix(lid, eye, smoothstep(0.0, edge, distance_to_lid));
 ROUGHNESS = 0.93;
}
