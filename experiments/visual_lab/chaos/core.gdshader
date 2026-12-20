shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform int kind = 0;
uniform bool studio_floor = false;
varying vec3 local;
varying float elevation;

void vertex() {
    elevation = (MODEL_MATRIX*vec4(VERTEX,1.0)).y;
    local = VERTEX * 2.0;
    if (kind == 1) {
        VERTEX.y *= 1.0 - 0.44*abs(local.x);
    }
}

void fragment() {
    if (studio_floor && elevation < 0.042) {
        discard;
    }
    vec3 n = normalize(NORMAL);
    float facing = max(dot(n,VIEW),0.0);
    float shine = dot(n,normalize(vec3(-0.35,0.56,0.76)));
    if (kind == 0) {
        vec3 p = local*vec3(5.2,8.0,6.7);
        float groove = sin(p.y+2.2*sin(p.x*0.85+p.z)) + cos(p.z*1.4+sin(p.y*1.1));
        vec3 tissue = mix(vec3(0.42,0.025,0.26),vec3(1.6,0.30,0.67),smoothstep(0.02,0.40,abs(groove)));
        ALBEDO = tissue * (0.72 + 0.56*shine) + vec3(0.78,0.49,0.64)*pow(max(0.0,shine),18.0);
    } else if (kind == 1) {
        float edge = length(local.xy);
        vec3 glow = mix(vec3(0.64,3.8,0.31),vec3(0.018,1.03,0.09),smoothstep(0.22,0.92,edge));
        glow += vec3(1.15,1.35,0.94)*(1.0-smoothstep(0.12,0.32,length(local.xy-vec2(-0.1,0.20))));
        ALBEDO = mix(glow,vec3(0.001,0.015,0.044),max(smoothstep(0.76,0.87,edge), 1.0-step(0.0,local.z)));
    } else {
        float ring = 1.0-smoothstep(0.03,0.17,abs(facing-0.36));
        ALBEDO = vec3(0.002,0.14,0.38) + vec3(0.47,1.38,1.66)*ring
            + vec3(2.0)*smoothstep(0.89,0.96,shine) + vec3(0.10,0.65,0.78)*max(0.0,-n.y);
    }
}
