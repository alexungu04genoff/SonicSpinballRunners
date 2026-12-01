shader_type sky;
// Broad stationary cloud banks over the ash sea. No volumetric pass.
float cloud_noise(vec2 p) {
 vec2 cell=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 vec4 h=fract(sin(dot(cell,vec2(12.9898,78.233))+vec4(0.,12.9898,78.233,91.2228))*43758.5453);
 return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
void sky() {
 float y=clamp(EYEDIR.y,0.,1.);
 vec3 horizon=vec3(.47,.52,.62);
 vec3 air=mix(horizon,vec3(.065,.15,.32),smoothstep(.0,.71,y));
 vec2 p=EYEDIR.xz/(.25+y)*vec2(2.6,4.2);
 float bank=cloud_noise(p)*.65+cloud_noise(p*2.35)*.25+cloud_noise(p*5.7)*.10;
 float veil=smoothstep(.47,.74,bank)*(.65-.27*y)*smoothstep(-.06,.08,EYEDIR.y);
 COLOR=mix(air,vec3(.72,.72,.74),veil);
}
