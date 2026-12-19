shader_type canvas_item;
render_mode unshaded;
uniform vec2 focus = vec2(0.5);
uniform int stage = 0;
uniform float phase = 0.0;

float hash(float n) {
    return fract(sin(n * 61.32)*381.71);
}

void fragment() {
    vec2 p = (UV - focus) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
    float d = length(p*vec2(1.0,0.83));
    vec3 col = mix(vec3(0.083,0.32,0.42),vec3(0.009,0.036,0.114),smoothstep(0.0,0.78,d));
    if (stage == 0) {
        float beam = (p.x + 0.39) / (p.y+1.63);
        float rays = 0.44 + 0.28*sin(beam*43.0 + 0.38*cos(phase)) + 0.24*cos(beam*86.0 + 0.37*sin(phase));
        col += vec3(0.075,0.31,0.31)*rays*pow(1.0-UV.y,3.0);
        // Drifting pinpricks of light outside the central silhouette.
        vec2 cell = vec2(p.x*19.0, p.y*14.0 + phase/6.2831853);
        float id = floor(cell.x);
        float seed = hash(id+46.0);
        cell.y += seed;
        vec2 delta = fract(cell) - vec2(0.24+seed*0.52,0.5);
        float spark = 1.0-smoothstep(0.0,0.013 + 0.043*seed,length(delta));
        col += vec3(0.15,0.47,0.46)*spark*smoothstep(0.22,0.56,d)*seed;
    } else if (stage == 1) {
        col = mix(vec3(0.99,0.91,0.80),vec3(0.55,0.68,0.80),smoothstep(0.0,0.81,d));
    } else {
        vec2 uv = floor(p*15.0);
        col = mix(vec3(0.104,0.141,0.206),vec3(0.82,0.86,0.91),mod(uv.x+uv.y,2.0));
    }
    COLOR = vec4(col,1.0);
}
