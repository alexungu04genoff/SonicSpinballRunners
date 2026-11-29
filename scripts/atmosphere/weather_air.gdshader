shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform float aurora;
uniform float snow;
uniform float rain;
uniform float thunder;
uniform float heat;
uniform float waves;
uniform float color_pulse;
uniform vec3 wave_shape = vec3(.23,.007,0.);
uniform vec2 waves_motion = vec2(1.,0.);
uniform vec2 color_pulse_motion = vec2(.125,0.);
uniform vec2 pulse_gradient = vec2(0.);
uniform vec4 tint_a : source_color = vec4(1.,0.,0.,0.);
uniform vec4 tint_b : source_color = vec4(1.,.035,.012,.4);
uniform float shaft_saturation = 1.0;
uniform float shaft_angle = .488692;
uniform float bubbles;
uniform float mist;
uniform float shafts;
uniform float searchlights;
uniform vec2 searchlights_motion = vec2(1.,0.);
uniform float searchlights_count = 4.;
uniform float searchlights_beam_width = .139626;
uniform float searchlights_beam_length = .95;
uniform float searchlights_sweep_angle = .436332;
uniform float searchlights_aim_angle = .785398;
uniform float searchlights_source_height = .10;
uniform float searchlights_edge_inset = .10;
uniform float searchlights_source_glow = 1.;
uniform float searchlights_hue = 0.;
uniform float searchlights_saturation = 1.;
uniform float searchlights_falloff = 1.;
uniform float leaves;
uniform float petals;
uniform float scraps;
uniform float fireflies;
uniform float embers;
uniform float ash;
uniform float flash;
uniform float bolt_seed;
uniform float still_time = -1.0;
#include "res://scripts/atmosphere/weather_shapes.gdshaderinc"
uniform vec2 aurora_motion = vec2(1.,0.);
uniform vec4 aurora_settings = vec4(1.,1.,0.,0.);
uniform float aurora_falloff = 1.0;
uniform float aurora_sparseness;
uniform vec2 snow_motion = vec2(1.,0.);
uniform vec4 snow_settings = vec4(1.,1.,0.,0.);
uniform float snow_falloff = 1.0;
uniform float snow_sparseness;
uniform vec2 rain_motion = vec2(1.,0.);
uniform vec4 rain_settings = vec4(1.,1.,0.,0.);
uniform float rain_falloff = 1.0;
uniform float rain_sparseness;
uniform vec4 thunder_settings = vec4(1.,1.,0.,0.);
uniform float thunder_falloff = 1.0;
uniform vec2 heat_motion = vec2(1.,0.);
uniform vec4 heat_settings = vec4(1.,1.,0.,0.);
uniform float heat_falloff = 1.0;
uniform float heat_sparseness;
uniform vec2 bubbles_motion = vec2(1.,0.);
uniform vec4 bubbles_settings = vec4(1.,1.,0.,0.);
uniform float bubbles_falloff = 1.0;
uniform float bubbles_sparseness;
uniform vec2 mist_motion = vec2(1.,0.);
uniform vec4 mist_settings = vec4(1.,1.,0.,0.);
uniform float mist_falloff = 1.0;
uniform float mist_sparseness;
uniform vec2 shafts_motion = vec2(1.,0.);
uniform vec4 shafts_settings = vec4(1.,1.,0.,0.);
uniform float shafts_falloff = 1.0;
uniform float shafts_sparseness;
uniform vec2 leaves_motion = vec2(1.,0.);
uniform vec4 leaves_settings = vec4(1.,1.,0.,0.);
uniform float leaves_falloff = 1.0;
uniform float leaves_sparseness;
uniform vec2 petals_motion = vec2(1.,0.);
uniform vec4 petals_settings = vec4(1.,1.,0.,0.);
uniform float petals_falloff = 1.0;
uniform float petals_sparseness;
uniform vec2 scraps_motion = vec2(1.,0.);
uniform vec4 scraps_settings = vec4(1.,1.,0.,0.);
uniform float scraps_falloff = 1.0;
uniform float scraps_sparseness;
uniform vec2 fireflies_motion = vec2(1.,0.);
uniform vec4 fireflies_settings = vec4(1.,1.,0.,0.);
uniform float fireflies_falloff = 1.0;
uniform float fireflies_sparseness;
uniform vec2 embers_motion = vec2(1.,0.);
uniform vec4 embers_settings = vec4(1.,1.,0.,0.);
uniform float embers_falloff = 1.0;
uniform float embers_sparseness;
uniform vec2 ash_motion = vec2(1.,0.);
uniform vec4 ash_settings = vec4(1.,1.,0.,0.);
uniform float ash_falloff = 1.0;
uniform float ash_sparseness;
uniform vec4 heat_color_a : source_color;
uniform vec4 heat_color_b : source_color;
uniform float heat_grade;
uniform float heat_pulse_hz;
uniform vec4 leaf_opacity = vec4(1.);

float hash(vec2 p) {
 vec3 h = fract(p.xyx * vec3(.1031,.1030,.0973));
 h += dot(h,h.yzx + 33.33);
 return fract((h.x + h.y) * h.z);
}
float noise2(vec2 p) {
 vec2 i = floor(p), f = fract(p);
 f = f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
// Each moving cell owns one mark. Work per fragment is independent of the
// number of marks on screen. Coordinates are in viewport heights.
vec3 speck(vec2 grid, float t, float sway) {
 vec2 id = floor(grid);
 float seed = hash(id);
 vec2 center = .27+.46*vec2(seed,hash(id+17.9));
 center.x += sway*sin(t*1.4+seed*6.28);
 return vec3(fract(grid)-center,seed);
}
vec3 particles(vec2 grid, float t, float sway, vec4 settings) {
 float density = sqrt(settings.x);
 vec3 s = speck(grid*density,t,sway);
 s.xy /= density*weather_size(settings,s.z);
 return s;
}
// One fall speed per lane keeps drops and flakes continuous across cell boundaries.
vec3 falling(vec2 p, vec2 spacing, float t, float speed, float drift, vec4 settings) {
 vec2 grid = p*spacing*sqrt(settings.x);
 grid.x += drift;
 float lane = hash(vec2(floor(grid.x),37.8));
 grid.y -= t*speed*mix(.68,1.34,lane)*sqrt(settings.x) + 13.*lane;
 vec2 id = floor(grid);
 float seed = hash(id+7.34);
 vec2 center = vec2(.20)+.60*vec2(hash(id+2.14),seed);
 vec2 q = (fract(grid)-center)/(spacing*sqrt(settings.x)*weather_size(settings,seed));
 return vec3(q,seed);
}
float flakes(vec2 p,float t,float density,float speed,float radius) {
 float drift = (.37*t+.32*sin(t*.83+p.y*4.)+.14*sin(t*1.6+p.y*9.))*sqrt(snow_settings.x);
 vec3 s = falling(p,vec2(density),t,speed,drift,snow_settings);
 vec2 q = s.xy;
 q.x *= .85+.57*abs(sin(t*1.55+6.28*s.z));
 float edge = max(fwidth(q.y),.0006);
 float dist = length(q);
 return (1.-smoothstep(radius-edge*.5,radius+edge*.5,dist)) * (.45+.53*s.z);
}
float streaks(vec2 p,float t,float distance_scale) {
 vec3 s = falling(vec2(p.x+.13*p.y,p.y)*distance_scale,vec2(28.,6.),t,4.3,0.,rain_settings);
 float half_length = mix(.005,.011,s.z);
 float along = clamp(.5+.5*s.y/half_length,0.,1.);
 vec2 tip = vec2(s.x,s.y-clamp(s.y,-half_length,half_length));
 float line = 1.-smoothstep(.00016,.00016+max(fwidth(p.x),.0007)*distance_scale,length(tip));
 return line*(.18+.82*along)*(.4+.5*s.z);
}
vec3 gust(vec3 color,vec2 p,float t,float strength,int kind,vec4 settings,vec2 uv) {
 vec2 grid = p*9.0-vec2(t*1.8,t*.38)+float(kind)*9.7;
 grid.y += .37*sin(p.x*4.5-t*.82);
 vec3 s = particles(grid,t,.12,settings);
 float turn = t*2.2+s.z*6.28;
 vec2 q = mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*s.xy;
 q.x /= .58+.42*abs(sin(turn*.75));
 float gust_band = .14+.86*smoothstep(-.3,.7,sin(p.y*7.0-p.x*2.0+t*.77));
 float mask;
 vec3 paint;
 if (kind==0) {
  float radius = abs(q.y)/.065+pow(abs(q.x)/.15,1.5);
  mask = (1.0-smoothstep(.82,1.0,radius))*mix(leaf_opacity.x,leaf_opacity.y,smoothstep(.12,.86,radius));
  float screen_radius = length((uv-.5)*2.);
  mask *= mix(leaf_opacity.z,1.,smoothstep(.18,.91,screen_radius));
  gust_band = mix(1.,gust_band,leaf_opacity.w);
  paint = mix(vec3(.19,.37,.045),vec3(.66,.8,.16),smoothstep(-.008,.010,q.y+s.x*.06));
 } else if (kind==1) {
  q.y += .023*cos(q.x*19.0);
  mask = 1.0-smoothstep(.78,1.0,length(q/vec2(.083,.13)));
  paint = mix(vec3(.89,.33,.52),vec3(1.0,.83,.86),smoothstep(-.07,.055,q.y));
 } else {
  q.x += q.y*.40;
  mask = 1.0-smoothstep(.82,1.0,max(abs(q.x)/.14,abs(q.y)/.085));
  paint = mix(vec3(.45,.57,.64),vec3(.98,.88,.63),step(q.y,q.x*.32));
 }
 float falloff = kind==0 ? leaves_falloff : (kind==1 ? petals_falloff : scraps_falloff);
 return mix(color,weather_hue(paint,settings.w),strength*weather_alpha(mask*gust_band,falloff));
}
void fragment() {
 vec2 uv = SCREEN_UV;
 float aspect = SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
 vec2 p = vec2(uv.x*aspect,uv.y);
 float clock = still_time < 0.0 ? weather_clock : still_time;
 vec2 offset = vec2(0.0);
 float warmth = 0.0;
 if (heat>0.0) {
  float t = weather_phase(clock,heat_motion);
  float patches = weather_patches(p,t);
  warmth = heat*weather_alpha(weather_coverage(heat_sparseness,patches),heat_falloff);
  float size = weather_size(heat_settings,patches);
  float plume = weather_alpha(smoothstep(.25,.75,noise2(vec2(p.x*5.0,p.y*3.0+t*.46*heat_settings.x)/size)),heat_falloff);
  offset.x += warmth*(.0015+.0065*plume)*(sin(p.y*49.0/size+t*3.3*heat_settings.x)+.38*sin(p.y*94.0/size-t*2.1*heat_settings.x))/aspect;
 }
 if (waves>0.0) {
  float t = weather_phase(clock,waves_motion);
  vec2 along = vec2(sin(wave_shape.z),cos(wave_shape.z));
  vec2 across = vec2(along.y,-along.x);
  float phase = dot(p,along)*TAU/wave_shape.x;
  float cross_wave = dot(p,across)*TAU/(wave_shape.x*2.7);
  float crest = sin(phase-t*1.45+.48*sin(cross_wave+t*.44));
  vec2 bend = across*(crest+.24*sin(phase*1.7+t*.88)) + along*.29*cos(cross_wave-t*.67);
  // Taper displacement at the frame edge to avoid stretching the last texel.
  vec2 margin = min(uv,1.-uv)*vec2(aspect,1.);
  offset += waves*wave_shape.y*bend/vec2(aspect,1.)*smoothstep(0.,.04,min(margin.x,margin.y));
 }
 vec4 source = texture(scene,clamp(uv+offset,SCREEN_PIXEL_SIZE*.5,vec2(1)-SCREEN_PIXEL_SIZE*.5));
 vec3 c = source.rgb;
 if (searchlights>0.) {
  float t = weather_phase(clock,searchlights_motion);
  vec3 paint = weather_hue(vec3(.88,.94,1.),searchlights_hue);
  paint = clamp(mix(vec3(1.),paint,searchlights_saturation),0.,1.);
  // Screen-space cones share the weather clock; no scene lights or geometry.
  for (int i=0; i<6; i++) {
   float presence = clamp(searchlights_count-float(i),0.,1.);
   if (presence<=0.) { continue; }
   float side = mod(float(i),2.)<1. ? 1. : -1.;
   vec2 origin = vec2((side>0. ? searchlights_edge_inset : 1.-searchlights_edge_inset)*aspect,
    searchlights_source_height+(1.-searchlights_source_height)*.32*floor(float(i)/2.));
   // Keep the whole sweep inward, including its endpoints, without a clamped pause.
   float minimum_angle = max(.349066,searchlights_aim_angle-searchlights_sweep_angle);
   float maximum_angle = min(1.396263,searchlights_aim_angle+searchlights_sweep_angle);
   float angle = mix(minimum_angle,maximum_angle,.5+.5*sin(t*.48+float(i)*1.73));
   vec2 direction = vec2(side*sin(angle),cos(angle));
   vec2 delta = p-origin;
   float along = dot(delta,direction);
   float across = abs(dot(delta,vec2(direction.y,-direction.x)));
   float width = .002+max(along,0.)*tan(searchlights_beam_width);
   float cone = (1.-smoothstep(width*.65,width,across))*step(0.,along);
   cone *= pow(clamp(1.-along/searchlights_beam_length,0.,1.),.7)*smoothstep(0.,.015,along);
   float radius = length(delta);
   float lamp = (1.-smoothstep(.003,.009,radius))+.30*exp(-radius*100.);
   c += paint*searchlights*presence*(.42*weather_alpha(cone,searchlights_falloff)+lamp*searchlights_source_glow);
  }
 }
 if (heat>0.0 && heat_grade>0.0) {
  float pulse = .5-.5*cos(weather_phase(clock,heat_motion)*6.283185*heat_pulse_hz);
  vec3 tint = weather_hue(mix(heat_color_a.rgb,heat_color_b.rgb,pulse),heat_settings.w);
  float luma = dot(c,vec3(.2126,.7152,.0722));
  c = mix(c,c*(.60+.45*tint)+tint*(.065+.18*luma),warmth*heat_grade);
 }
 if (aurora>0.0) {
  float t = weather_phase(clock,aurora_motion);
  float patches = weather_patches(p,t);
  float x = p.x/weather_size(aurora_settings,patches);
  float phase = t*aurora_settings.x;
  float hem = .19+.11*sin(x*5.0+phase*.26)+.053*sin(x*10.4-phase*.32)+.038*sin(x*15.1+phase*.17);
  float above = hem-p.y;
  float curtain = smoothstep(-.018,.027,above)*exp(-max(above,0.0)*10.0);
  float pleats = .52+.48*pow(.5+.5*sin(x*72.0+4.4*sin(x*8.0+phase*.36)),2.0);
  vec3 silk = mix(vec3(.22,.94,.64),vec3(.64,.38,.98),smoothstep(.005,.16,above));
  c = mix(c,weather_hue(silk,aurora_settings.w),aurora*weather_alpha(curtain*pleats*.77*weather_coverage(aurora_sparseness,patches),aurora_falloff));
 }
 if (shafts>0.0) {
  float t = weather_phase(clock,shafts_motion);
  float patches = weather_patches(p,t);
  float stripe = (p.x+tan(shaft_angle)*p.y+.035*sin(t*.36*shafts_settings.x))/weather_size(shafts_settings,patches);
  float rays = pow(.5+.5*cos(stripe*17.0+.95*sin(stripe*5.0)),7.0);
  vec3 paint = weather_hue(vec3(1.0,.88,.64),shafts_settings.w);
  paint = clamp(mix(vec3(dot(paint,vec3(.2126,.7152,.0722))),paint,shaft_saturation),0.,1.);
  c = mix(c,paint,shafts*weather_alpha(rays*(.32-.19*p.y)*weather_coverage(shafts_sparseness,patches),shafts_falloff));
 }
 if (mist>0.0) {
  float t = weather_phase(clock,mist_motion);
  float patches = weather_patches(p,t);
  vec2 drift = vec2(p.x*.95-t*.095*mist_settings.x,p.y*6.7)/weather_size(mist_settings,patches);
  float banks = noise2(drift)*.7+noise2(drift*2.1+12.6)*.3;
  c = mix(c,weather_hue(vec3(.77,.86,.90),mist_settings.w),mist*weather_alpha(.56*smoothstep(.31,.75,banks)*weather_coverage(mist_sparseness,patches),mist_falloff));
 }
 if (rain>0.0) {
  float t = weather_phase(clock,rain_motion);
  float patches = weather_patches(p,t);
  float drops = max(streaks(p,t,1.),.40*streaks(p+3.71,t,1.64));
  c = mix(c,weather_hue(vec3(.68,.80,.89),rain_settings.w),rain*weather_alpha(drops*.88*weather_coverage(rain_sparseness,patches),rain_falloff));
 }
 if (snow>0.0) {
  float t = weather_phase(clock,snow_motion);
  float patches = weather_patches(p,t);
  float a = flakes(p,t,9.7,.98,.0027), b = flakes(p+3.2,t,17.4,.86,.00135);
  c = mix(c,weather_hue(vec3(.88,.95,1.),snow_settings.w),snow*weather_alpha(max(a,.59*b)*weather_coverage(snow_sparseness,patches),snow_falloff));
 }
 if (leaves>0.0) {
  float t = weather_phase(clock,leaves_motion);
  c = gust(c,p,t,leaves*weather_coverage(leaves_sparseness,weather_patches(p,t)),0,leaves_settings,uv);
 }
 if (petals>0.0) {
  float t = weather_phase(clock,petals_motion);
  c = gust(c,p,t,petals*weather_coverage(petals_sparseness,weather_patches(p,t)),1,petals_settings,uv);
 }
 if (scraps>0.0) {
  float t = weather_phase(clock,scraps_motion);
  c = gust(c,p,t,scraps*weather_coverage(scraps_sparseness,weather_patches(p,t)),2,scraps_settings,uv);
 }
 if (bubbles>0.0) {
  float t = weather_phase(clock,bubbles_motion);
  float patches = weather_patches(p,t);
  vec3 s = particles(p*7.0+vec2(0.0,t*.75),t,.13,bubbles_settings);
  float r = .050+.065*s.z;
  float shell = 1.0-smoothstep(.005,.024,abs(length(s.xy)-r));
  float glint = 1.0-smoothstep(.012,.028,length(s.xy-vec2(-.45,-.60)*r));
  c = mix(c,weather_hue(vec3(.73,.94,1.0),bubbles_settings.w),bubbles*weather_alpha(max(shell*.57,glint*.94)*weather_coverage(bubbles_sparseness,patches),bubbles_falloff));
 }
 if (fireflies>0.0) {
  float t = weather_phase(clock,fireflies_motion);
  float patches = weather_patches(p,t);
  vec3 s = particles(p*7.5+vec2(.15*t,.20*sin(.6*t)),t,.16,fireflies_settings);
  float beat = .08+.92*pow(.5+.5*sin(t*2.6+s.z*19.0),2.0);
  float r = length(s.xy);
  float glow = beat*(.85*exp(-r*r*750.0)+.15*exp(-r*r*90.0))*weather_coverage(fireflies_sparseness,patches);
  c = mix(c,weather_hue(vec3(.79,1.0,.25),fireflies_settings.w),fireflies*weather_alpha(glow,fireflies_falloff));
 }
 if (embers>0.0) {
  float t = weather_phase(clock,embers_motion);
  float patches = weather_patches(p,t);
  vec3 s = particles(p*11.0+vec2(-t*.36,t*1.17),t,.11,embers_settings);
  float r = abs(s.x)*1.8+abs(s.y)*.7;
  c = mix(c,weather_hue(mix(vec3(1.0,.25,.038),vec3(1.0,.86,.35),s.z),embers_settings.w),embers*weather_alpha((1.0-smoothstep(.025,.087,r))*weather_coverage(embers_sparseness,patches),embers_falloff));
 }
 if (ash>0.0) {
  float t = weather_phase(clock,ash_motion);
  float patches = weather_patches(p,t);
  vec3 s = particles(p*16.0-vec2(t*.84,t*.60),t,.13,ash_settings);
  float mask = 1.0-smoothstep(.025,.069,abs(s.x+s.y*.45)+abs(s.y)*.8);
  c = mix(c,weather_hue(mix(vec3(.24,.24,.28),vec3(.79,.77,.71),s.z),ash_settings.w),ash*weather_alpha(mask*.92*weather_coverage(ash_sparseness,patches),ash_falloff));
 }
 if (thunder>0.0) {
  float bank = .5+.5*noise2(vec2(p.x*4.0,p.y*6.0));
  c = mix(c,c*vec3(.82,.86,.95),thunder*.55);
  c = mix(c,weather_hue(vec3(.90,.93,1.0),thunder_settings.w),thunder*weather_alpha(flash*bank*(.64-.23*p.y),thunder_falloff));
  float bolt_size = weather_size(thunder_settings,hash(vec2(bolt_seed,31.)));
  float height = p.y/bolt_size;
  if (flash > .05 && height < .42) {
   float y = height*25.0;
   float seed = bolt_seed;
   float bend = mix(hash(vec2(floor(y),seed)),hash(vec2(floor(y)+1.0,seed)),fract(y));
   float spine = (.32+.36*hash(vec2(seed,7)))*aspect - p.y*.23 + .052*(bend-.5);
   float line = abs(p.x-spine)/bolt_size;
   float fork = abs(p.x-spine-max(0.0,height-.13)*.58*bolt_size)/bolt_size;
   float branch = (1.0-smoothstep(.001,.0035,fork))*smoothstep(.13,.15,height)*(1.0-smoothstep(.22,.29,height));
   float stroke = max(1.0-smoothstep(.001,.008,line),branch)*(1.0-smoothstep(.23,.42,height));
   c = mix(c,weather_hue(vec3(.96,.98,1.0),thunder_settings.w),thunder*weather_alpha(stroke*flash,thunder_falloff));
  }
 }
 if (color_pulse>0.0) {
  vec2 direction = vec2(cos(pulse_gradient.y),sin(pulse_gradient.y));
  float grad = dot(uv-.5,direction*vec2(aspect,1.))/dot(abs(direction),vec2(aspect,1.));
  float phase = weather_phase(clock,color_pulse_motion)+pulse_gradient.x*grad;
  float blend = .5-.5*cos(TAU*phase);
  float alpha = mix(tint_a.a,tint_b.a,blend);
  vec3 tint = mix(tint_a.rgb*tint_a.a,tint_b.rgb*tint_b.a,blend);
  c = c*(1.-color_pulse*alpha)+color_pulse*tint;
 }
 COLOR = vec4(c,source.a);
}
