shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, skip_vertex_transform;
#include "res://scripts/atmosphere/hue.gdshaderinc"

// Each shaft starts at its rooftop lens. The far end sweeps across the city.
void vertex() {
 vec3 source = MODEL_MATRIX[3].xyz;
 float phase = dot(source.xz, vec2(0.73, 0.41));
 float h = 1.0 - UV.y;
 vec3 axis = normalize(vec3(0.94 * sin(TIME * 0.65 + phase), 1.0,
                            -0.46 + 0.30 * cos(TIME * 0.41 + phase)));
 vec3 across = normalize(cross(axis, INV_VIEW_MATRIX[3].xyz - source));
 vec3 position = source + axis * (h * 5.8) + across * ((UV.x * 2.0 - 1.0) * (0.17 + h * 0.56));
 VERTEX = (VIEW_MATRIX * vec4(position, 1.0)).xyz;
}

void fragment() {
 float h = 1.0 - UV.y;
 float radius = abs(2.0 * UV.x - 1.0);
 float edge = 1.0 - smoothstep(0.38, 1.0, radius);
 float fade = (1.0 - smoothstep(0.45, 1.0, h)) * mix(0.92, 0.26, h);
 ALBEDO = atmosphere_shift(mix(vec3(0.055, 0.82, 0.88), vec3(0.62, 1.0, 0.97), (1.0 - radius) * (1.0 - h)));
 ALPHA = 0.83 * edge * fade;
}
