shader_type spatial;
render_mode unshaded;
uniform sampler2D atlas : filter_nearest, repeat_disable;

void fragment() {
    vec3 paint = texture(atlas, UV).rgb;
    vec3 sun = normalize(vec3(-0.45,0.82,0.48));
    float diffuse = dot(NORMAL,sun);
    float band = smoothstep(-0.13,-0.06,diffuse);
    float edge = smoothstep(0.61,0.96,1.0 - max(0.0,dot(NORMAL,VIEW)));
    float rim = smoothstep(0.59,0.73,dot(NORMAL,normalize(vec3(0.88,0.58,-0.2))));
    vec3 light = mix(vec3(0.78,0.69,0.78),vec3(1.05,1.02,0.97),band);
    vec3 color = paint * light * (0.975 + 0.075 * diffuse);
    color += (1.0 - band) * vec3(0.004,0.029,0.078);
    color += edge * rim * vec3(0.35,0.31,0.17) * paint.r;
    color += smoothstep(0.952,0.97,diffuse) * vec3(0.13,0.115,0.082) * paint.r;
    ALBEDO = OUTPUT_IS_SRGB ? color : pow(max(color,vec3(0.0)),vec3(2.2));
}
