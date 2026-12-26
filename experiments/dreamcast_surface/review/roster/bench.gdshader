shader_type spatial;
render_mode specular_disabled, diffuse_lambert;

uniform vec2 center;
uniform vec3 deep : source_color;
uniform vec3 fair : source_color;
uniform float mark;
varying vec2 position_on_table;

void vertex() {
    position_on_table = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
    vec2 p = (position_on_table - center) + vec2(.15, .12);
    float wash = 1.0 - smoothstep(.06, 1.04, length(p));
    vec3 surface = mix(deep, fair, wash);
    surface *= 1.0 + mark * .055 * sign(sin(29. * p.x) * sin(29. * p.y));
    EMISSION = surface * .12;
    ALBEDO = surface * .88;
    ROUGHNESS = 1.0;
}
