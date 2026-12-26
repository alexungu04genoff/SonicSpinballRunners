shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;

uniform sampler2DArray routes : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

// Preserve the Factory's packed RGB / UV, gloss and route-paint convention.
void fragment() {
    vec3 n = normalize(NORMAL);
    if (dot(n, VIEW) < 0.0) n = -n;
    NORMAL = n;
    float gloss = UV2.y;
    vec3 rgb = vec3(UV, UV2.x);
    vec3 base = pow(clamp(rgb, vec3(0.), vec3(1.)), vec3(2.2));
    if (gloss > 4.5) {
        vec2 st = UV;
        float mode = UV2.x;
        float mask = 1.;
        if (mode < -.5) st.y = .375 + .5 * fract(st.y * 2.);
        if (mode > .5) {
            float k = floor(st.y);
            mask = step(0., k) * (1.-step(mode,k));
            st = vec2((mod(k,4.)+clamp(st.x,.01,.99))*.25,clamp(1.-fract(st.y),.01,.99));
        }
        vec4 tx = texture(routes, vec3(st, round(gloss)-5.));
        base = mix(vec3(.009, .018, .059), tx.rgb, tx.a * mask);
        gloss = .45;
    }
    float edge = pow(1.0-clamp(dot(n, VIEW), 0.0, 1.0), 2.5);
    vec3 reflected = reflect(-VIEW, n);
    float strip = 1.0 - smoothstep(.024, .17, abs(reflected.y+.31*reflected.x-.37));
    float enamel = clamp(gloss * .6, 0., 1.);
    ALBEDO = base;
    EMISSION = base*vec3(.39,.415,.46) + enamel*(edge*vec3(.049,.073,.105) + .038*strip);
    if (gloss > 2.9) {
        ALBEDO = vec3(0.);
        EMISSION = mix(base,vec3(1.),.20);
    }
}

void light() {
    float incidence = max(dot(NORMAL, LIGHT), 0.);
    DIFFUSE_LIGHT += .74 * LIGHT_COLOR * incidence * ATTENUATION / PI;
    vec3 half_direction = normalize(VIEW + LIGHT);
    float sheen = pow(max(dot(NORMAL, half_direction),0.),31.);
    SPECULAR_LIGHT += .075 * min(UV2.y,1.8) * ATTENUATION * sheen * LIGHT_COLOR / PI;
}
