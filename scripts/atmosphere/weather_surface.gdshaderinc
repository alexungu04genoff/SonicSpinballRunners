uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
#ifdef REFLECT_PUDDLES
uniform sampler2D wet_scene : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 wet_sky : source_color;

// Probe the opaque scene only inside pools. A raised surface must intersect
// the reflected ray; empty sky and off-screen probes fall back to the theme sky.
vec4 wet_reflection(vec3 origin,vec3 ray,vec3 up,mat4 projection,mat4 inverse_projection) {
 float distance_along = .055;
 for (int i=0;i<9;i++) {
  distance_along = distance_along*1.48+.043;
  vec3 probe = origin+ray*distance_along;
  vec4 clip = projection*vec4(probe,1.);
  if (clip.w<=0.) break;
  vec2 uv = clip.xy/clip.w*.5+.5;
  if (any(lessThan(uv,vec2(.002))) || any(greaterThan(uv,vec2(.998)))) break;
  float d = textureLod(depth_map,uv,0.).r;
  if (d<.000001) continue;
  #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
  d = d*2.-1.;
  #endif
  vec4 sample_pos = inverse_projection*vec4(uv*2.-1.,d,1.);
  vec3 hit = sample_pos.xyz/sample_pos.w;
  float crossing = hit.z-probe.z;
  if (crossing>=0. && crossing<.11+.19*distance_along && dot(hit-origin,up)>.04) {
   vec2 edge = min(uv,1.-uv);
   return vec4(textureLod(wet_scene,uv,0.).rgb,smoothstep(.002,.045,min(edge.x,edge.y)));
  }
 }
 return vec4(0.);
}
#endif
uniform float clouds;
uniform float underwater;
uniform float birds;
uniform float ship;
uniform float ripples;
uniform float still_time = -1.0;
#include "res://scripts/atmosphere/weather_shapes.gdshaderinc"
uniform vec4 clouds_settings = vec4(1.,1.,0.,0.);
uniform float clouds_falloff = 1.0;
uniform float clouds_sparseness;
uniform vec4 ripples_settings = vec4(1.,1.,0.,0.);
uniform float ripples_falloff = 1.0;
uniform float ripples_sparseness;
uniform vec4 underwater_settings = vec4(1.,1.,0.,0.);
uniform float underwater_falloff = 1.0;
uniform float underwater_sparseness;
uniform vec4 birds_settings = vec4(1.,1.,0.,0.);
uniform float birds_falloff = 1.0;
uniform float birds_sparseness;
uniform vec4 ship_settings = vec4(1.,1.,0.,0.);
uniform float ship_falloff = 1.0;
uniform float ship_sparseness;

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
 vec2 path = p + vec2(-t*.44*birds_settings.x,t*.19*birds_settings.x);
 vec2 tile = mod(path,vec2(4.3,3.1)) - vec2(2.15,1.55);
 tile /= weather_size(birds_settings,hash(floor(path/vec2(4.3,3.1))));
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
 vec2 path = p + vec2(-t*.55*ship_settings.x,.75);
 vec2 q = mod(path,vec2(8.0,3.8))-vec2(4.0,1.9);
 q /= weather_size(ship_settings,hash(floor(path/vec2(8.0,3.8))));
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
 float patches = weather_patches(p*.54,t);
 float shadow = 0.0;
 vec3 shadow_color = vec3(.024,.038,.072);
 vec3 shadow_paint = shadow_color;
 if (clouds > 0.0) {
  vec2 drift = (p*.65+vec2(t*.12,-t*.046)*clouds_settings.x)/weather_size(clouds_settings,patches);
  float banks = soft_noise(drift)*.69+soft_noise(drift*2.16+8.1)*.31;
  shadow = clouds*weather_alpha(.53*smoothstep(.24,.66,banks)*weather_coverage(clouds_sparseness,patches),clouds_falloff);
  shadow_paint = weather_hue(shadow_color,clouds_settings.w);
 }
 if (birds > 0.0) {
  float mask = birds*weather_alpha(.62*flock(p,t)*weather_coverage(birds_sparseness,patches),birds_falloff);
  if (mask > shadow) {shadow = mask; shadow_paint = weather_hue(shadow_color,birds_settings.w);}
 }
 if (ship > 0.0) {
  float mask = ship*weather_alpha(.65*airship(p,t)*weather_coverage(ship_sparseness,patches),ship_falloff);
  if (mask > shadow) {shadow = mask; shadow_paint = weather_hue(shadow_color,ship_settings.w);}
 }
 float light = 0.0;
 vec3 light_color = vec3(.64,.91,.99);
 if (underwater > 0.0) {
  vec2 w = p*4.4/weather_size(underwater_settings,patches);
  float phase = t*underwater_settings.x;
  w += vec2(sin(w.y*.77+phase*.46),sin(w.x*.63-phase*.39))*.95;
  float weave = sin(w.x+phase*.43)+sin(w.y-phase*.33)+.48*sin(w.x+w.y+phase*.26);
  light = underwater*weather_alpha(.45*(1.0-smoothstep(.035,.28,abs(weave)))*weather_coverage(underwater_sparseness,patches),underwater_falloff);
  light_color = weather_hue(light_color,underwater_settings.w);
 }
 float opacity = shadow*(1.-light)+light;
 vec3 paint = shadow_paint*shadow*(1.-light)+light_color*light;
 #ifdef REFLECT_PUDDLES
 if (ripples > 0.0) {
  float basin_size = weather_size(ripples_settings,soft_noise(p*.45+8.3));
  vec2 basin = p*vec2(1.1,1.65)/basin_size;
  basin.x += .24*sin(basin.y*2.5)+.16*sin(basin.y*4.3);
  float shore = .57*soft_noise(basin+4.81)+.29*soft_noise(basin*2.13+12.3)+.14*soft_noise(basin*4.6);
  float threshold = .55+.15*ripples_sparseness;
  float wet = smoothstep(threshold,threshold+.018,shore);
  vec3 n = cross(dFdx(world),dFdy(world));
  float upward = smoothstep(.79,.96,abs(n.y)/max(length(n),1.e-9));
  float depth = smoothstep(threshold,threshold+.14,shore);
  float rim = (1.-depth)*smoothstep(.0001,.014,-dFdy(shore));
  if (wet*upward > .001) {
   vec2 grid = p*1.85;
   vec2 id = floor(grid);
   float seed = hash(id);
   float cycle = t*.48*ripples_settings.x+seed;
   float age = fract(cycle)*2.1;
   vec2 center = .25+.5*vec2(hash(id+floor(cycle)),hash(id+floor(cycle)+9.1));
   float r = length(fract(grid)-center);
   float ring = (1.-smoothstep(.007,.027,abs(r-.21*age)))*max(0.,1.-age)*smoothstep(.04,.23,age);
   float curl = sin(39.*p.y+2.8*sin(p.x*6.1)+1.5*t*ripples_settings.x);
   vec3 up = mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
   vec3 origin = v.xyz/v.w;
   vec3 eye_ray = normalize(origin);
   if (PROJECTION_MATRIX[3][3] > .5) eye_ray = vec3(0.,0.,-1.);
   vec3 normal = normalize(up+mat3(VIEW_MATRIX)*vec3(.013*curl,0.,.009*curl+ring*.08));
   vec4 hit = wet_reflection(origin+up*.012,reflect(eye_ray,normal),up,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
   vec3 reflected = mix(wet_sky.rgb,hit.rgb,hit.a);
   float fresnel = .08+.43*pow(1.-clamp(dot(-eye_ray,normal),0.,1.),2.);
   vec3 terrain = textureLod(wet_scene,SCREEN_UV,0.).rgb;
   vec3 water = mix(terrain*mix(.66,.51,depth),reflected,min(.68,fresnel+hit.a*.29)*depth);
   water += wet_sky.rgb*(.065*rim+.10*ring)*depth;
   float cover = ripples*weather_alpha(upward*wet,ripples_falloff);
   paint = mix(paint,weather_hue(water,ripples_settings.w),cover);
   opacity = mix(opacity,1.,cover);
  }
 }
 #endif
 ALBEDO = paint/max(opacity,.0001);
 ALPHA = opacity;
}
