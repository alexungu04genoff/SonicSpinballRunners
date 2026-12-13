shader_type canvas_item;
render_mode unshaded;
uniform vec2 focus = vec2(0.5);

void fragment() {
    vec2 p = (UV - focus) * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
    float depth = smoothstep(0.06,0.93,length(p * vec2(0.94,1.19)));
    vec3 sea = mix(vec3(0.114,0.397,0.487),vec3(0.012,0.075,0.168),depth);
    vec2 q = p+vec2(0.042*sin(16.0*p.y+8.0*p.x),0.047*sin(12.0*p.x));
    float shelf = length(q*vec2(0.86,1.31))+0.057*sin(10.0*q.y+9.0*q.x);
    float line = 1.0-smoothstep(0.0,0.017,abs(fract(shelf*9.5)-0.5));
    vec2 g = abs(fract(p*8.0+0.5)-0.5);
    float chart = 1.0-smoothstep(0.002,0.011,min(g.x,g.y));
    float cross_mark = (1.0-smoothstep(0.03,0.055,max(g.x,g.y))) * chart;
    sea += vec3(0.23,0.88,0.98)*(0.037*line+0.021*chart+0.096*cross_mark)*smoothstep(0.21,0.53,length(p));
    COLOR = vec4(sea,1.0);
}
