shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;
varying vec2 point;

void vertex() {
    point = VERTEX.xz;
}

float line(float d, float half_width) {
    return 1.0 - smoothstep(half_width,half_width+max(fwidth(d),0.0007),abs(d));
}

void fragment() {
    float r = length(point);
    float theta = atan(point.y,point.x);
    float ticks = line(sin(theta*48.0),0.115)*line(r-0.427,0.012);
    float compass = line(r-0.462,0.0014)+line(r-0.403,0.0023)+ticks;
    float a = mod(theta+0.392699,0.785398)-0.392699;
    vec2 q = vec2(cos(a),abs(sin(a)))*r;
    float rose = 1.0-smoothstep(0.38,0.39,q.x+q.y*4.6);
    float north = 1.0-smoothstep(0.027,0.03,abs(q.x-0.458)+q.y*1.52);
    vec3 surf = vec3(0.008,0.049,0.083) + rose*vec3(0.005,0.021,0.028);
    surf += vec3(0.055,0.36,0.433)*compass + vec3(1.0,0.577,0.143)*north;
    surf *= 1.0-0.65*exp(-19.0*r*r);
    ALBEDO = surf;
    ALPHA = 1.0-smoothstep(0.475,0.66,r);
}
