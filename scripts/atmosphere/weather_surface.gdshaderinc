#include "res://scripts/rendering/compatibility_color.gdshaderinc"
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
   vec3 color = textureLod(wet_scene,uv,0.).rgb;
   #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
   if (compatibility_color_response) color = compatibility_to_linear(color);
   #endif
   return vec4(color,smoothstep(.002,.045,min(edge.x,edge.y)));
  }
 }
 return vec4(0.);
}
#endif
uniform float clouds;
uniform float underwater;
uniform float caustic_width = 1.0;
uniform float birds;
uniform float ship;
uniform float ripples;
uniform float still_time = -1.0;
#include "res://scripts/atmosphere/weather_shapes.gdshaderinc"
#include "res://scripts/atmosphere/searchlights.gdshaderinc"
uniform vec2 clouds_motion = vec2(1.,0.);
uniform vec4 clouds_settings = vec4(1.,1.,0.,0.);
uniform float clouds_falloff = 1.0;
uniform float clouds_sparseness;
uniform vec2 ripples_motion = vec2(1.,0.);
uniform vec4 ripples_settings = vec4(1.,1.,0.,0.);
uniform float ripples_falloff = 1.0;
uniform float ripples_sparseness;
uniform vec2 underwater_motion = vec2(1.,0.);
uniform vec4 underwater_settings = vec4(1.,1.,0.,0.);
uniform float underwater_falloff = 1.0;
uniform float underwater_sparseness;
uniform vec2 birds_motion = vec2(1.,0.);
uniform vec4 birds_settings = vec4(1.,1.,0.,0.);
uniform float birds_falloff = 1.0;
uniform float birds_sparseness;
uniform vec2 ship_motion = vec2(1.,0.);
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
// Moving wave troughs focus thin ribbons of light between adjacent cells.
float water_filaments(vec2 p, float t, float variation) {
 vec2 swell = sin(p.yx*vec2(1.37,1.61)+t*vec2(.31,-.23));
 vec2 warped = p+.38*sin(p.yx*vec2(2.32,2.07)+swell.yx*.77+t*vec2(.48,-.37));
 warped += .075*sin(warped.yx*4.1+t*.23);
 vec2 cell = floor(warped), f = fract(warped);
 float first = 9., second = 9.;
 for (int y=-1; y<=1; y++) {
  for (int x=-1; x<=1; x++) {
   vec2 neighbor = vec2(float(x),float(y));
   vec2 id = cell+neighbor;
   vec2 seed = vec2(hash(id),hash(id+vec2(29.1,13.4)));
   vec2 center = .5+(.29+.11*variation)*sin(TAU*seed+t*vec2(.43,.37));
   vec2 delta = neighbor+center-f;
   float distance_sq = dot(delta,delta);
   second = min(second,max(first,distance_sq));
   first = min(first,distance_sq);
  }
 }
 float edge = sqrt(second)-sqrt(first);
 float pixel = max(fwidth(edge),.004);
 float focus = smoothstep(.24,.78,soft_noise(p*.89+vec2(t*.14,-t*.11)));
 float width = mix(.019,.042,focus)*caustic_width;
 float core = 1.-smoothstep(max(0.,width-pixel),width+pixel,edge);
 float skirt = 1.-smoothstep(0.,width*3.8+pixel,edge);
 return (.62*core+.38*skirt)*mix(.22,1.,focus)*(1.-smoothstep(.12,.5,max(fwidth(p.x),fwidth(p.y))));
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
 float clock = still_time < 0.0 ? weather_clock : still_time;
 float shadow = 0.0;
 vec3 shadow_color = vec3(.024,.038,.072);
 vec3 shadow_paint = shadow_color;
 if (clouds > 0.0) {
  float t = weather_phase(clock,clouds_motion);
  float patches = weather_patches(p*.54,t);
  vec2 drift = (p*.65+vec2(t*.12,-t*.046)*clouds_settings.x)/weather_size(clouds_settings,patches);
  float banks = soft_noise(drift)*.69+soft_noise(drift*2.16+8.1)*.31;
  shadow = clouds*weather_alpha(.53*smoothstep(.24,.66,banks)*weather_coverage(clouds_sparseness,patches),clouds_falloff);
  shadow_paint = weather_hue(shadow_color,clouds_settings.w);
 }
 if (birds > 0.0) {
  float t = weather_phase(clock,birds_motion);
  float patches = weather_patches(p*.54,t);
  float mask = birds*weather_alpha(.62*flock(p,t)*weather_coverage(birds_sparseness,patches),birds_falloff);
  if (mask > shadow) {shadow = mask; shadow_paint = weather_hue(shadow_color,birds_settings.w);}
 }
 if (ship > 0.0) {
  float t = weather_phase(clock,ship_motion);
  float patches = weather_patches(p*.54,t);
  float mask = ship*weather_alpha(.65*airship(p,t)*weather_coverage(ship_sparseness,patches),ship_falloff);
  if (mask > shadow) {shadow = mask; shadow_paint = weather_hue(shadow_color,ship_settings.w);}
 }
 float light = 0.0;
 vec3 light_color = vec3(.88,.97,.91);
 if (underwater > 0.0) {
  float t = weather_phase(clock,underwater_motion);
  float patches = weather_patches(p*.54,t);
  // Project through the moving water surface along an oblique light ray.
  vec2 projected = (p-world.y*vec2(.29,.18))*3.1/underwater_settings.y;
  float phase = t*underwater_settings.x;
  float pattern = water_filaments(projected,phase,underwater_settings.z);
  vec3 normal = cross(dFdx(world),dFdy(world));
  float exposure = abs(dot(normal,normalize(vec3(.29,1.,.18))))/max(length(normal),1.e-8);
  light = underwater*weather_alpha(pattern*(.015+.46*exposure*exposure)*weather_coverage(underwater_sparseness,patches),underwater_falloff);
  light_color = weather_hue(light_color,underwater_settings.w);
 }
 if (searchlights > 0.0) {
  // Reuse the depth sample and reconstructed normal. Pools brighten real
  // visible surfaces, leaving the sky and near-vertical walls untouched.
  vec3 n = cross(dFdx(world),dFdy(world));
  float facing = smoothstep(.3,.85,abs(n.y)/max(length(n),1.e-8));
  float aspect = VIEWPORT_SIZE.x/VIEWPORT_SIZE.y;
  vec2 screen = SCREEN_UV*vec2(aspect,1.);
  float t = weather_phase(clock,searchlights_motion);
  float pools = 0.;
  for (int i=0;i<6;i++) {
   float presence = clamp(searchlights_count-float(i),0.,1.);
   if (presence<=0.) break;
   vec2 origin, direction, center;
   searchlight_layout(float(i),aspect,t,origin,direction,center);
   vec2 q = screen-center;
   float width = max(.035,searchlights_beam_length*.60*tan(searchlights_beam_width));
   float radius = length(vec2(dot(q,vec2(-direction.y,direction.x))/width,dot(q,direction)/(width*1.55)));
   pools = max(pools,presence*(1.-smoothstep(.20,1.,radius)));
  }
  float pool = .18*searchlights*facing*weather_alpha(pools,searchlights_falloff);
  vec3 beam_color = clamp(mix(vec3(1.),weather_hue(vec3(.88,.94,1.),searchlights_hue),searchlights_saturation),0.,1.);
  light_color = mix(light_color,beam_color,pool/max(pool+light,.0001));
  light = clamp(light+pool,0.,.85);
 }
 float opacity = shadow*(1.-light)+light;
 vec3 paint = shadow_paint*shadow*(1.-light)+light_color*light;
 #ifdef REFLECT_PUDDLES
 if (ripples > 0.0) {
  float t = weather_phase(clock,ripples_motion);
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
   vec3 sky_color = wet_sky.rgb;
   #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
   if (compatibility_color_response) sky_color = compatibility_to_linear(sky_color);
   #endif
   vec3 reflected = mix(sky_color,hit.rgb,hit.a);
   float fresnel = .08+.43*pow(1.-clamp(dot(-eye_ray,normal),0.,1.),2.);
   vec3 terrain = textureLod(wet_scene,SCREEN_UV,0.).rgb;
   #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
   if (compatibility_color_response) terrain = compatibility_to_linear(terrain);
   #endif
   vec3 water = mix(terrain*mix(.66,.51,depth),reflected,min(.68,fresnel+hit.a*.29)*depth);
   water += sky_color*(.065*rim+.10*ring)*depth;
   float cover = ripples*weather_alpha(upward*wet,ripples_falloff);
   paint = mix(paint,weather_hue(water,ripples_settings.w),cover);
   opacity = mix(opacity,1.,cover);
  }
 }
 #endif
 ALBEDO = paint/max(opacity,.0001);
 ALPHA = opacity;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 if (compatibility_color_response) {
  ALPHA = compatibility_overlay_alpha(ALBEDO, opacity);
  ALBEDO = compatibility_to_srgb(ALBEDO);
 }
 #endif
}
