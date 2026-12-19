shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform vec3 foot_l;
uniform vec3 foot_r;
uniform float ripple;
uniform float height;
uniform float pool;
uniform bool sphere;
uniform int stage;
varying vec2 point;

void vertex() {
    point = VERTEX.xz;
}

float ring(float r, float d, float half_width) {
    return 1.0 - smoothstep(half_width, half_width + max(0.001, fwidth(r)), abs(r - d));
}

float shadow(vec3 foot) {
    vec2 p = point - foot.xz;
    return exp(-dot(p,p)*21.0) * clamp(1.34-foot.y*2.7,0.0,1.0);
}

void fragment() {
    float r = length(point);
    float angle = atan(point.y,point.x);
    float contact = sphere ? exp(-dot(point,point)*9.0)/(1.0+height*4.0) : shadow(foot_l)+shadow(foot_r);
    float marks = ring(r,1.012,0.013) * smoothstep(0.83,0.95,cos(angle*64.0));
    float arc = ring(r,1.096,0.005)*smoothstep(0.29,0.31,cos(angle*4.0));
    float trim = 0.42*ring(r,1.039,0.002) + 0.19*ring(r,0.979,0.002) + 0.36*marks + 0.7*arc;
    float wave = (ring(r,0.33+ripple*0.95,0.008)+0.4*ring(r,0.17+ripple,0.004))*sin(3.14159*ripple);
    vec3 floor_color = stage == 1 ? vec3(0.28,0.43,0.56) : vec3(0.009,0.057,0.091);
    vec3 paint = stage == 1 ? vec3(0.01,0.2,0.39) : vec3(0.09,0.67,0.78);
    ALBEDO = floor_color * (1.0-0.87*contact*(1.0-pool)) + paint*(trim+wave);
    ALPHA = clamp(0.92*(1.0-smoothstep(0.35,1.42,r)) + 0.73*trim + wave,0.0,1.0);
}
