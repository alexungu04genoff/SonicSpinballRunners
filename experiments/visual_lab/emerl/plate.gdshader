shader_type spatial;
render_mode unshaded;

uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform float charge : hint_range(0, 1) = 0.0;
uniform int finish = 0;

void fragment() {
    vec3 smooth_n = normalize(NORMAL);
    vec3 face_n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
    vec3 n = normalize(mix(smooth_n, face_n, finish == 1 ? 0.91 : 0.31));
    vec3 paint = texture(atlas, UV).rgb;
    vec3 key = normalize(vec3(-0.52, 0.79, 0.46));
    float diffuse = dot(n, key);
    float lit = smoothstep(-0.16, 0.025, diffuse);
    float edge = pow(1.0 - clamp(dot(smooth_n, VIEW), 0.0, 1.0), 3.2);
    float rim = smoothstep(0.35, 0.9, dot(n, normalize(vec3(0.88, 0.54, -0.5))));
    float shine = dot(n, normalize(key + VIEW));
    vec3 shaded = paint * mix(vec3(0.68, 0.54, 0.48), vec3(1.02, 0.99, 0.93), lit);
    shaded *= 0.94 + 0.12 * diffuse;
    shaded += vec3(0.22, 0.26, 0.24) * (smoothstep(0.90, 0.995, shine) * 0.42
              + smoothstep(0.981, 0.992, shine)) * paint.r;
    shaded += vec3(0.90, 0.89, 0.73) * (0.32 * rim + 0.41 * edge) * paint.r;
    shaded += vec3(0.08, 0.12, 0.18) * (1.0 - lit) * (1.0 - paint.r * 0.45);
    if (paint.b > paint.r) {
        float glint = dot(smooth_n, normalize(vec3(-0.22, 0.49, 0.90)));
        shaded = mix(vec3(0.06, 0.46, 0.92), vec3(0.54, 0.94, 1.0), smoothstep(-0.72, 0.35, smooth_n.y));
        shaded += 0.28 * edge + vec3(0.22, 0.16, 0.03) * charge;
        shaded += vec3(0.8) * smoothstep(0.915, 0.935, glint);
    }
    ALBEDO = OUTPUT_IS_SRGB ? shaded : pow(max(shaded, vec3(0.0)), vec3(2.2));
}
