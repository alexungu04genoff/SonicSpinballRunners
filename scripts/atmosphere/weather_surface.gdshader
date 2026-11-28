shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform float clouds;
uniform float underwater;
uniform float birds;
uniform float ship;
uniform float ripples;
uniform float still_time = -1.0;

float hash(vec2 p) {
 vec3 h = fract(p.xyx * vec3(.1031,.1030,.0973));
 h += dot(h,h.yzx + 33.33);
 return fract((h.x + h.y) * h.z);
}
float soft_noise(vec2 p) {
 vec2 i = floor(p), f = fract(p);
 f = f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+1.0),f.x), f.y);
}
float oval(vec2 p, vec2 radius, float edge) {
 return 1.0 - smoothstep(1.0-edge,1.0+edge,length(p/radius));
}
float flock(vec2 p, float t) {
 vec2 tile = mod(p + vec2(-t*.44,t*.19),vec2(4.3,3.1)) - vec2(2.15,1.55);
 float mask = 0.0;
 for (int i=0;i<5;i++) {
  float n = float(i);
  vec2 q = tile - vec2(n*.22-.46, abs(n-2.0)*.20);
  float spread = .5+.5*sin(t*4.1+n*2.4);
  q.y -= abs(q.x)*(.50+spread*.56) - .025;
  mask = max(mask,oval(q,vec2(.145,.030),.30));
 }
 return mask;
}
float airship(vec2 p, float t) {
 vec2 q = mod(p + vec2(-t*.55,.75),vec2(8.0,3.8))-vec2(4.0,1.9);
 q.y += .19*q.x;
 float hull = oval(q,vec2(1.04,.21),.10);
 float keel = oval(vec2(q.x+.30+abs(q.y)*.75,q.y),vec2(.18,.72),.10);
 float engines = oval(vec2(q.x+.48,abs(q.y)-.44),vec2(.38,.085),.15);
 float tail = oval(vec2(q.x+.80+abs(q.y)*.4,q.y),vec2(.15,.34),.14);
 return max(max(hull,keel),max(engines,tail));
}
void vertex() {
 POSITION = vec4(VERTEX.xy,1.0,1.0);
}
void fragment() {
 float d = textureLod(depth_map,SCREEN_UV,0.0).r;
 if (d < .000001) { discard; }
 vec3 ndc = vec3(SCREEN_UV*2.0-1.0,d);
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ndc.z = d*2.0-1.0;
 #endif
 vec4 v = INV_PROJECTION_MATRIX*vec4(ndc,1.0);
 vec3 world = (INV_VIEW_MATRIX*vec4(v.xyz/v.w,1.0)).xyz;
 vec2 p = world.xz;
 float t = still_time < 0.0 ? TIME : still_time;
 float shadow = 0.0;
 if (clouds > 0.0) {
  vec2 drift = p*.65+vec2(t*.12,-t*.046);
  float banks = soft_noise(drift)*.69+soft_noise(drift*2.16+8.1)*.31;
  shadow = clouds*.53*smoothstep(.24,.66,banks);
 }
 if (birds > 0.0) shadow = max(shadow,birds*.62*flock(p,t));
 if (ship > 0.0) shadow = max(shadow,ship*.65*airship(p,t));
 float light = 0.0;
 if (underwater > 0.0) {
  vec2 w = p*4.4;
  w += vec2(sin(w.y*.77+t*.46),sin(w.x*.63-t*.39))*.95;
  float weave = sin(w.x+t*.43)+sin(w.y-t*.33)+.48*sin(w.x+w.y+t*.26);
  light = underwater*.45*(1.0-smoothstep(.035,.28,abs(weave)));
 }
 if (ripples > 0.0) {
  vec2 grid = p*2.7;
  vec2 id = floor(grid);
  float seed = hash(id);
  float age = fract(t*.68+seed);
  vec2 center = .34+.32*vec2(seed,hash(id+9.1));
  float r = length(fract(grid)-center);
  float ring = 1.0-smoothstep(.012,.032,abs(r-.32*age));
  float echo = 1.0-smoothstep(.010,.026,abs(r-.22*age));
  vec3 n = cross(dFdx(world),dFdy(world));
  float level_surface = smoothstep(.65,.9,abs(n.y)/max(length(n),1.e-9));
  light = max(light,ripples*level_surface*max(ring,echo*.48)*(.64-.4*age)*smoothstep(.01,.12,age));
 }
 float opacity = shadow + light*(1.0-shadow);
 ALBEDO = (vec3(.024,.038,.072)*shadow*(1.0-light)+vec3(.64,.91,.99)*light)/max(opacity,.0001);
 ALPHA = opacity;
}
