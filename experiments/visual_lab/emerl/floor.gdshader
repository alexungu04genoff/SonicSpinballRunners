shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled, ambient_light_disabled;
varying vec2 point;

void vertex() {
    point = VERTEX.xz;
}

float ring(float r, float d, float half_width) {
    return 1.0 - smoothstep(half_width, half_width + max(0.0007, fwidth(r)), abs(r - d));
}

void fragment() {
    float r = length(point);
    float theta = atan(point.y, point.x);
    float tick = 1.0 - smoothstep(0.10, 0.25, abs(sin(theta*48.0)));
    float mark = smoothstep(0.96, 0.985, cos(theta*8.0));
    float trim = ring(r,0.407,0.001) + ring(r,0.452,0.0007) + ring(r,0.43,0.009)*tick;
    float dash = ring(r,0.43,0.006) * mark;
    float contact = exp(-24.0*dot(point,point));
    vec3 surface = vec3(0.045,0.09,0.147) * (1.0 - 0.7*contact);
    ALBEDO = surface;
    EMISSION = surface * 0.52 + trim*vec3(0.032,0.15,0.22) + dash*vec3(0.85,0.415,0.11);
    ALPHA = 1.0 - smoothstep(0.46, 0.75, r);
}

void light() {
    DIFFUSE_LIGHT += ATTENUATION * max(dot(NORMAL, LIGHT),0.0) * LIGHT_COLOR * 0.19;
}
