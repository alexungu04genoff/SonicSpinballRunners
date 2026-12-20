shader_type spatial;
render_mode unshaded, cull_back, depth_draw_always, shadows_disabled;

// Resolve the nearest surface against the opaque studio, including the suspended
// brain and air pockets. The Alpha study deliberately shows ordinary blending.
uniform sampler2D studio : hint_screen_texture, filter_linear, repeat_disable;
uniform int finish = 0;
uniform float phase = 0.0;
uniform float density = 0.68;
uniform float waves = 1.0;
uniform bool orb = false;
uniform bool studio_floor = false;
uniform float impact = 0.0;
uniform vec3 tap_axis = vec3(0.0,1.0,0.0);
uniform float tap_age = 1.0;
varying vec3 point;
varying float elevation;

void vertex() {
    point = VERTEX;
    float swell = sin(point.y*17.0 - phase*3.0 + point.z*4.0);
    float curl = cos(point.x*13.0 + point.z*11.0 + phase*2.0);
    float amplitude = orb ? 0.009 + 0.021*impact : 0.0035;
    VERTEX += NORMAL * amplitude * waves * (swell + 0.6*curl);
    if (orb && tap_age < 1.0) {
        float squeeze = 1.0 - 0.35*sin(tap_age*26.0)*exp(-6.3*tap_age);
        float expand = inversesqrt(squeeze);
        VERTEX = expand*VERTEX + (squeeze-expand)*dot(VERTEX,tap_axis)*tap_axis;
        NORMAL = normalize(NORMAL/expand + (1.0/squeeze-1.0/expand)*dot(NORMAL,tap_axis)*tap_axis);
    }
    elevation = (MODEL_MATRIX*vec4(VERTEX,1.0)).y;
}

float glint(vec3 n, vec3 lamp, float size) {
    return smoothstep(1.0-size, 1.0-size*0.34, dot(n,normalize(lamp)));
}

void fragment() {
    if (studio_floor && elevation < -0.006) {
        discard;
    }
    vec3 n = normalize(NORMAL);
    vec3 p = point * (orb ? 6.0 : 11.0);
    vec3 flow = sin(p.yzx + phase*2.0 + 1.5*cos(p.zxy*0.7 - phase));
    vec3 cross_flow = cos(p.zxy*1.22 - phase*3.0 + 1.1*flow.yzx);
    float filaments = abs(flow.x + cross_flow.y + 0.54*flow.z);
    float caustic = 1.0 - smoothstep(0.018,0.13,filaments);
    float current = flow.y*0.4 + cross_flow.z*0.27 + flow.x*0.33;
    bool classic = finish == 1;
    if (classic) {
        vec3 facet = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
        n = normalize(mix(n,faceforward(facet, -n, facet),0.52));
    }
    vec3 bent = normalize(n + (flow + cross_flow) * (classic ? 0.024 : 0.079) * waves);
    float edge = 1.0-clamp(dot(n,VIEW),0.0,1.0);
    float rim = pow(edge,2.1);
    float light = clamp(dot(bent, normalize(vec3(-0.49,0.70,0.52)))*0.55+0.45,0.0,1.0);
    if (classic) {
        light = floor(light*4.99)*0.25;
    }
    vec3 color = mix(vec3(0.001,0.014,0.104), vec3(0.013,0.29,0.85),light*light*light);
    float undertow = smoothstep(-0.3,1.0,current);
    color *= 0.72 + 0.43*undertow;
    color += vec3(0.001,0.125,0.18)*undertow*waves;
    if (!classic) {
        float lacing = abs(flow.z + cross_flow.x + 0.30*sin(p.y*1.65 + phase*2.0));
        float lace = 1.0-smoothstep(0.02,0.11,lacing);
        color += (caustic + lace*0.49)*vec3(0.032,0.35,0.52)*(0.63+0.37*flow.y)*waves;
    }
    if (orb) {
        // Current winds around an oblique axis. The mesh itself never rolls.
        vec3 q = normalize(point);
        vec3 axis = normalize(vec3(-0.34,0.42,0.86));
        if (tap_age < 1.0) {
            float wave = length(q-tap_axis)-tap_age*4.5;
            float peak = cos(wave*22.0)*exp(-wave*wave*10.0);
            color += vec3(0.32,0.91,0.98)*max(peak,0.0)*(1.0-tap_age);
        }
        float latitude = dot(q,axis);
        vec3 u = normalize(cross(axis,vec3(1.0,0.0,0.0)));
        float a = atan(dot(q,cross(axis,u)),dot(q,u));
        float turn = a*3.0 + latitude*12.7 - 5.0*phase + current*0.88*waves;
        float band = sin(turn);
        float spiral = smoothstep(0.73,1.0,band) * (0.66+0.34*cos(a+phase*2.0));
        float inner = sin(a*2.0 + latitude*17.0 - 4.0*phase - flow.y*0.49);
        color *= 0.53 + 0.38*band;
        color += vec3(0.035,0.83,0.81)*spiral + vec3(0.48,0.75,0.81)*smoothstep(0.983,1.0,band);
        color += vec3(0.04,0.32,0.82)*smoothstep(0.7,1.0,inner);
        color += vec3(0.22,1.2,0.52) * pow(abs(latitude),22.0);
        color += impact * vec3(0.32,0.88,1.0)*smoothstep(0.6,1.0,cos(q.y*21.0-phase*12.0));
    }
    float opacity = mix(density,1.0,rim);
    float gleam = glint(bent,vec3(-0.54,0.72,0.48),0.033)
        + 0.77*glint(bent,vec3(0.71,0.28,0.61),0.011);
    float stripe = smoothstep(0.91,0.98,dot(bent,normalize(vec3(0.71,-0.73,0.24))));
    vec3 reflection = mix(vec3(0.014,0.46,0.9),vec3(0.37,0.94,1.18),edge) * rim*1.22;
    reflection += vec3(0.20,0.68,0.82)*stripe + vec3(1.26,1.55,1.63)*gleam;
    reflection += vec3(0.035,0.40,0.53)*pow(1.0-abs(edge-0.51),20.0)*light;
    if (finish == 2) {
        ALBEDO = color + reflection;
        ALPHA = opacity;
    } else {
        vec2 shift = (bent.xy*0.004 + flow.xy*0.002*waves)*(1.0-rim);
        vec3 behind = textureLod(studio,SCREEN_UV - (classic ? vec2(0.0) : shift),0.0).rgb;
        // Keep the eye light and pink lobes legible through the crest.
        float core = smoothstep(0.06,0.31,max(behind.r-behind.g,behind.g-behind.b));
        float transmit = (1.0-opacity)*(1.0+0.71*core);
        vec3 tint = mix(vec3(0.28,0.69,1.0),vec3(0.92,1.0,1.07),core);
        if (classic) {
            color *= vec3(0.76,1.07,1.42);
            tint *= mix(vec3(0.31,0.49,0.75),vec3(1.0),core);
        }
        ALBEDO = color*opacity + behind*transmit*tint + reflection;
        ALPHA = 1.0;
    }
}
