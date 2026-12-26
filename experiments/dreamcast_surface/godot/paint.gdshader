shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

uniform sampler2D finish : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

// UV2.x carries the enamel response. Preserve the atlas brushwork on the shaded side.
void fragment() {
    vec3 n = normalize(NORMAL);
    if (dot(n, VIEW) < 0.0) n = -n;
    NORMAL = n;
    vec3 base = texture(finish, UV).rgb;
    float coat = clamp(UV2.x, 0.0, 1.0);
    float edge = pow(1.0-clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
    vec3 reflection = reflect(-VIEW, n);
    float strip = 1.0 - smoothstep(.024, .17, abs(reflection.y + .31*reflection.x - .37));
    ALBEDO = base;
    EMISSION = base * vec3(.405, .42, .46)
        + coat * (edge * vec3(.046, .069, .096) + .038 * strip);
}

void light() {
    float incidence = max(dot(NORMAL, LIGHT), 0.0);
    DIFFUSE_LIGHT += .74 * LIGHT_COLOR * incidence * ATTENUATION / PI;
    vec3 half_direction = normalize(VIEW + LIGHT);
    float shine = pow(max(dot(NORMAL, half_direction), 0.0), 31.0);
    SPECULAR_LIGHT += .10 * UV2.x * ATTENUATION * shine * LIGHT_COLOR / PI;
}
