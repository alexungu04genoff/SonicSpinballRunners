uniform float weather_clock = 0.0;
float weather_phase(float clock, vec2 motion) {
 return clock*motion.x+motion.y;
}
// Settings components are frequency, base size, size variation and hue turns.
float weather_size(vec4 settings, float seed) {
 return settings.y * mix(1.0, mix(.55, 1.45, seed), settings.z);
}
float weather_alpha(float mask, float falloff) {
 return falloff == 1.0 ? mask : pow(clamp(mask,0.,1.),falloff);
}
vec3 weather_hue(vec3 rgb, float turns) {
 if (turns == 0.0) return rgb;
 vec4 k = vec4(0., -1./3., 2./3., -1.);
 vec4 p = mix(vec4(rgb.bg,k.wz),vec4(rgb.gb,k.xy),step(rgb.b,rgb.g));
 vec4 q = mix(vec4(p.xyw,rgb.r),vec4(rgb.r,p.yzx),step(p.x,rgb.r));
 float chroma = q.x-min(q.w,q.y);
 float h = abs(q.z+(q.w-q.y)/(6.*chroma+1.e-8)) + turns;
 float s = max(chroma/(q.x+1.e-8), .38*abs(sin(turns*3.14159)));
 return q.x*mix(vec3(1.),clamp(abs(fract(h+vec3(0.,2./3.,1./3.))*6.-3.)-1.,0.,1.),s);
}
// Broad clearings leave groups intact when coverage is reduced.
float weather_coverage(float sparse, float patch_value) {
 return smoothstep(sparse*.83-.22, sparse*.83, patch_value);
}
float weather_patches(vec2 p, float t) {
 vec2 w = p + vec2(-.075,.025)*t;
 return .5 + .26*sin(4.7*w.x+3.1*w.y) + .15*sin(8.1*w.y-2.4*w.x) + .09*cos(10.5*w.x+5.6*w.y);
}
