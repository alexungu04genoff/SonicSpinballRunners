shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform float stroke = 0.0018;

void vertex() {
    VERTEX += NORMAL * stroke;
}

void fragment() {
    ALBEDO = vec3(0.019, 0.011, 0.013);
}
