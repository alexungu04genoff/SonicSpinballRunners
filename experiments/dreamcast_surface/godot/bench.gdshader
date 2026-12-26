shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

uniform vec2 center;
uniform float span;
varying vec2 position_on_table;

void vertex() {
    position_on_table = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
    vec2 p = (position_on_table - center) / span + vec2(.15, .12);
    float wash = 1.0 - smoothstep(.06, 1.04, length(p));
    vec3 surface = mix(vec3(.009, .018, .053), vec3(.042, .077, .151), wash);
    EMISSION = surface * .12;
    ALBEDO = surface * .88;
    ROUGHNESS = 1.0;
}
