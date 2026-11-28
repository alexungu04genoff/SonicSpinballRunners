shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform float aurora;
uniform float snow;
uniform float rain;
uniform float thunder;
uniform float heat;
uniform float underwater;
uniform float bubbles;
uniform float mist;
uniform float shafts;
uniform float leaves;
uniform float petals;
uniform float scraps;
uniform float fireflies;
uniform float embers;
uniform float ash;
uniform float flash;
uniform float bolt_seed;
uniform float still_time = -1.0;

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
float flakes(vec2 p,float density,float t,float speed) {
 vec3 dotpos = speck(p*density-vec2(t*.45,t*speed),t,.13);
 return (1.0-smoothstep(.027,.062,length(dotpos.xy)))*(.42+.55*dotpos.z);
}
float streaks(vec2 p,float t) {
 vec2 grid = vec2(p.x+.21*p.y,p.y)*vec2(43.0,5.0) - vec2(0.0,t*3.0);
 vec3 drop = speck(grid,0.0,0.0);
 return (1.0-smoothstep(.015,.089,abs(drop.x))) * (1.0-smoothstep(.035,.18,abs(drop.y))) * (.38+.57*drop.z);
}
vec3 gust(vec3 color,vec2 p,float t,float strength,int kind) {
 vec2 grid = p*9.0-vec2(t*1.8,t*.38)+float(kind)*9.7;
 grid.y += .37*sin(p.x*4.5-t*.82);
 vec3 s = speck(grid,t,.15);
 float turn = t*2.2+s.z*6.28;
 vec2 q = mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*s.xy;
 q.x /= .58+.42*abs(sin(turn*.75));
 float gust_band = .14+.86*smoothstep(-.3,.7,sin(p.y*7.0-p.x*2.0+t*.77));
 float mask;
 vec3 paint;
 if (kind==0) {
  mask = 1.0-smoothstep(.82,1.0,abs(q.y)/.065+pow(abs(q.x)/.15,1.5));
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
 return mix(color,paint,mask*strength*gust_band);
}
void fragment() {
 vec2 uv = SCREEN_UV;
 float aspect = SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
 vec2 p = vec2(uv.x*aspect,uv.y);
 float t = still_time < 0.0 ? TIME : still_time;
 vec2 offset = vec2(0.0);
 if (heat>0.0) {
  float plume = smoothstep(.25,.75,noise2(vec2(p.x*5.0,p.y*3.0+t*.46)));
  offset.x += heat*(.0015+.0065*plume)*(sin(p.y*49.0+t*3.3)+.38*sin(p.y*94.0-t*2.1))/aspect;
 }
 if (underwater>0.0) offset += underwater*.002*vec2(sin(p.y*21.0+t*1.6)/aspect,cos(p.x*14.0+t*1.2));
 vec4 source = texture(scene,clamp(uv+offset,SCREEN_PIXEL_SIZE*.5,vec2(1)-SCREEN_PIXEL_SIZE*.5));
 vec3 c = source.rgb;
 if (underwater>0.0) c = mix(c,c*vec3(.65,.92,1.0)+vec3(.0,.044,.07),underwater*.80);
 if (aurora>0.0) {
  float x = p.x;
  float hem = .19+.11*sin(x*5.0+t*.26)+.053*sin(x*10.4-t*.32)+.038*sin(x*15.1+t*.17);
  float above = hem-p.y;
  float curtain = smoothstep(-.018,.027,above)*exp(-max(above,0.0)*10.0);
  float pleats = .52+.48*pow(.5+.5*sin(x*72.0+4.4*sin(x*8.0+t*.36)),2.0);
  vec3 silk = mix(vec3(.22,.94,.64),vec3(.64,.38,.98),smoothstep(.005,.16,above));
  c = mix(c,silk,aurora*curtain*pleats*.77);
 }
 if (shafts>0.0) {
  float stripe = p.x+.53*p.y+.035*sin(t*.36);
  float rays = pow(.5+.5*cos(stripe*17.0+.95*sin(stripe*5.0)),7.0);
  c = mix(c,vec3(1.0,.88,.64),shafts*rays*(.32-.19*p.y));
 }
 if (mist>0.0) {
  vec2 drift = vec2(p.x*.95-t*.095,p.y*6.7);
  float banks = noise2(drift)*.7+noise2(drift*2.1+12.6)*.3;
  c = mix(c,vec3(.77,.86,.90),mist*.56*smoothstep(.31,.75,banks));
 }
 if (rain>0.0) c = mix(c,vec3(.73,.87,.98),rain*.80*streaks(p,t));
 if (snow>0.0) {
  float a = flakes(p,13.0,t,1.35), b = flakes(p+3.2,23.0,t,.96);
  c = mix(c,vec3(.96,.98,1.0),snow*max(a,.65*b));
 }
 if (leaves>0.0) c = gust(c,p,t,leaves,0);
 if (petals>0.0) c = gust(c,p,t,petals,1);
 if (scraps>0.0) c = gust(c,p,t,scraps,2);
 if (bubbles>0.0) {
  vec3 s = speck(p*7.0+vec2(0.0,t*.75),t,.13);
  float r = .050+.065*s.z;
  float shell = 1.0-smoothstep(.005,.024,abs(length(s.xy)-r));
  float glint = 1.0-smoothstep(.012,.028,length(s.xy-vec2(-.45,-.60)*r));
  c = mix(c,vec3(.73,.94,1.0),bubbles*max(shell*.57,glint*.94));
 }
 if (fireflies>0.0) {
  vec3 s = speck(p*7.5+vec2(.15*t,.20*sin(.6*t)),t,.16);
  float beat = .08+.92*pow(.5+.5*sin(t*2.6+s.z*19.0),2.0);
  float r = length(s.xy);
  c = mix(c,vec3(.79,1.0,.25),fireflies*beat*(.85*exp(-r*r*750.0)+.15*exp(-r*r*90.0)));
 }
 if (embers>0.0) {
  vec3 s = speck(p*11.0+vec2(-t*.36,t*1.17),t,.11);
  float r = abs(s.x)*1.8+abs(s.y)*.7;
  c = mix(c,mix(vec3(1.0,.25,.038),vec3(1.0,.86,.35),s.z),embers*(1.0-smoothstep(.025,.087,r)));
 }
 if (ash>0.0) {
  vec3 s = speck(p*16.0-vec2(t*.84,t*.60),t,.13);
  float mask = 1.0-smoothstep(.025,.069,abs(s.x+s.y*.45)+abs(s.y)*.8);
  c = mix(c,mix(vec3(.24,.24,.28),vec3(.79,.77,.71),s.z),ash*mask*.92);
 }
 if (thunder>0.0) {
  float bank = .5+.5*noise2(vec2(p.x*4.0,p.y*6.0));
  c = mix(c,c*vec3(.82,.86,.95),thunder*.55);
  c = mix(c,vec3(.90,.93,1.0),thunder*flash*bank*(.64-.23*p.y));
  if (flash > .05 && p.y < .42) {
   float y = p.y*25.0;
   float seed = bolt_seed;
   float bend = mix(hash(vec2(floor(y),seed)),hash(vec2(floor(y)+1.0,seed)),fract(y));
   float spine = (.32+.36*hash(vec2(seed,7)))*aspect - p.y*.23 + .052*(bend-.5);
   float line = abs(p.x-spine);
   float fork = abs(p.x-spine-max(0.0,p.y-.13)*.58);
   float branch = (1.0-smoothstep(.001,.0035,fork))*smoothstep(.13,.15,p.y)*(1.0-smoothstep(.22,.29,p.y));
   float stroke = max(1.0-smoothstep(.001,.008,line),branch)*(1.0-smoothstep(.23,.42,p.y));
   c = mix(c,vec3(.96,.98,1.0),stroke*flash*thunder);
  }
 }
 COLOR = vec4(c,source.a);
}
