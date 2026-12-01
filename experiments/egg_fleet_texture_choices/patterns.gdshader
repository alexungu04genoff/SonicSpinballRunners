shader_type canvas_item;
render_mode unshaded;

// Phase 1 shape studies. All colors are flat paint or material regions.
// These recipes do not sample commercial art or bake directional illumination.
uniform int item = 1;
uniform int option = 0;
const vec3 BLUE = vec3(0.17, 0.32, 0.77);
const vec3 BLUE_FACE = vec3(0.21, 0.39, 0.83);
const vec3 BLUE_JOINT = vec3(0.12, 0.23, 0.49);
const vec3 RED = vec3(0.80, 0.20, 0.18);
const vec3 ORANGE = vec3(0.91, 0.48, 0.16);
const vec3 YELLOW = vec3(0.94, 0.74, 0.24);
const vec3 GRAY = vec3(0.61, 0.68, 0.72);
const vec3 STEEL = vec3(0.40, 0.49, 0.56);
const vec3 PALE = vec3(0.80, 0.84, 0.82);
const vec3 DARK = vec3(0.10, 0.16, 0.21);
const vec3 RECESS = vec3(0.065, 0.105, 0.15);

float mask(float d) { return 1.0 - smoothstep(-0.0015, 0.0015, d); }
float box(vec2 p, vec2 center, vec2 halfsize) {
 vec2 q = abs(p - center) - halfsize;
 return mask(max(q.x, q.y));
}
float cut_box(vec2 p, vec2 center, vec2 halfsize, float cut) {
 vec2 q = abs(p - center);
 return mask(max(max(q.x - halfsize.x, q.y - halfsize.y),
  (q.x + q.y - halfsize.x - halfsize.y + cut) * 0.7071));
}
float line(float x, float width) { return mask(abs(x) - width); }
float cell_edge(vec2 p, float width) {
 vec2 f = min(fract(p), 1.0 - fract(p));
 return mask(min(f.x, f.y) - width);
}
float octagon(vec2 p) { p = abs(p); return max(max(p.x, p.y), (p.x + p.y) * 0.7071); }
float segment(vec2 p, vec2 a, vec2 b, float width) {
 vec2 v = b-a;
 return mask(length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0))-width);
}

vec3 deck(vec2 uv) {
 vec2 p = uv * vec2(2.0, 3.0);
 if (option == 0) {
  p.y += mod(floor(p.x), 2.0) * 0.5;
  vec2 f = fract(p);
  vec3 c = mix(GRAY, GRAY * 0.96, mod(floor(p.y) + floor(p.x), 2.0));
  c = mix(c, STEEL, cell_edge(p, 0.018));
  float locks = box(f, vec2(0.14,0.10), vec2(0.07,0.018));
  locks = max(locks, box(f,vec2(0.86,0.90),vec2(0.07,0.018)));
  return mix(c, STEEL, locks * 0.65);
 }
 // An offset seam with a square tongue makes broad interlocking deck modules.
 p = uv * vec2(2.0, 2.0);
 float tongue = box(vec2(fract(p.x),0.5),vec2(0.5),vec2(0.18,1.0));
 p.y += mod(floor(p.x),2.0) * 0.5;
 float tongue_side = max(line(fract(p.x)-0.32,0.018),line(fract(p.x)-0.68,0.018));
 tongue_side *= step(0.81,fract(p.y));
 p.y += tongue * 0.19;
 vec2 f = fract(p);
 vec3 c = mix(vec3(0.48,0.60,0.69),vec3(0.52,0.64,0.73),mod(floor(p.x)+floor(p.y),2.0));
 c = mix(c,vec3(0.32,0.45,0.55),max(cell_edge(p,0.018),tongue_side));
 float sockets = max(box(f,vec2(0.12,0.15),vec2(0.05,0.025)),box(f,vec2(0.88,0.85),vec2(0.05,0.025)));
 return mix(c,GRAY,sockets);
}

vec3 trim(vec2 uv) {
 vec2 p = vec2(fract(uv.x * 2.0), uv.y);
 if (option == 0) {
  vec3 c = RED;
  c = mix(c, BLUE_JOINT, max(box(p,vec2(0.5,0.05),vec2(1.0,0.05)),box(p,vec2(0.5,0.95),vec2(1.0,0.05))));
  c = mix(c, STEEL, box(p,vec2(0.0,0.5),vec2(0.035,0.40)) + box(p,vec2(1.0,0.5),vec2(0.035,0.40)));
  return mix(c,YELLOW,box(p,vec2(0.5,0.24),vec2(0.09,0.085)));
 }
 vec3 c = ORANGE;
 c = mix(c, BLUE_JOINT, cut_box(p,vec2(0.5),vec2(0.35,0.30),0.10));
 c = mix(c, DARK, cut_box(p,vec2(0.5),vec2(0.27,0.19),0.07));
 return mix(c, PALE, max(box(p,vec2(0.05,0.5),vec2(0.025,0.23)),box(p,vec2(0.95,0.5),vec2(0.025,0.23))));
}

vec3 hull(vec2 uv) {
 if (option == 0) {
  vec2 p = fract(uv * vec2(2.0,1.0));
  vec3 c = BLUE_JOINT;
  c = mix(c, BLUE_FACE, cut_box(p,vec2(0.5,0.49),vec2(0.485,0.43),0.055));
  c = mix(c, BLUE, box(p,vec2(0.5,0.70),vec2(0.46,0.012)));
  c = mix(c, RED, box(uv,vec2(0.5,0.94),vec2(1.0,0.045)));
  return mix(c, STEEL, box(p,vec2(0.5,0.075),vec2(0.05,0.026)));
 }
 vec2 p = fract(uv * vec2(3.0,1.0));
 vec3 c = BLUE;
 c = mix(c, BLUE_FACE, box(p,vec2(0.50,0.50),vec2(0.13,0.42)));
 float gill = cut_box(p,vec2(0.19,0.54),vec2(0.10,0.27),0.075);
 gill = max(gill,cut_box(p,vec2(0.81,0.54),vec2(0.10,0.27),0.075));
 c = mix(c, DARK, gill);
 return mix(c, RED, max(box(p,vec2(0.5,0.06),vec2(1.0,0.045)),box(p,vec2(0.5,0.94),vec2(1.0,0.045))));
}

vec3 guard(vec2 uv) {
 vec2 p = vec2(fract(uv.x*2.0),uv.y);
 if (option == 0) {
  vec3 c = RED;
  c = mix(c,DARK,box(p,vec2(0.5,0.51),vec2(0.42,0.20)));
  c = mix(c,RED,box(p,vec2(0.5,0.5),vec2(0.06,0.5)));
  c = mix(c,PALE,box(p,vec2(0.5,0.10),vec2(1.0,0.035)));
  return mix(c,YELLOW,box(p,vec2(0.5,0.50),vec2(0.035,0.20)));
 }
 vec3 c = BLUE_JOINT;
 c = mix(c,BLUE_FACE,cut_box(p,vec2(0.5),vec2(0.47,0.44),0.11));
 c = mix(c,DARK,cut_box(p,vec2(0.5,0.55),vec2(0.29,0.20),0.08));
 c = mix(c,STEEL,box(p,vec2(0.5,0.54),vec2(0.16,0.03)));
 return mix(c,ORANGE,box(p,vec2(0.5,0.13),vec2(0.30,0.045)));
}

vec3 cabin(vec2 uv) {
 vec2 p = vec2(fract(uv.x * 2.0),uv.y);
 if (option == 0) {
  vec3 c = GRAY;
  c = mix(c,RED,box(p,vec2(0.5,0.18),vec2(0.5,0.13)));
  c = mix(c,DARK,cut_box(p,vec2(0.5,0.40),vec2(0.43,0.20),0.05));
  c = mix(c,vec3(0.16,0.29,0.39),cut_box(p,vec2(0.5,0.40),vec2(0.37,0.15),0.04));
  c = mix(c,GRAY,box(p,vec2(0.5,0.40),vec2(0.025,0.18)));
  c = mix(c,STEEL,line(p.x-0.015,0.012));
  c = mix(c,STEEL,box(p,vec2(0.5,0.80),vec2(0.30,0.075)));
  return mix(c,GRAY,box(p,vec2(0.5,0.80),vec2(0.27,0.05)));
 }
 vec3 c = BLUE;
 c = mix(c,BLUE_JOINT,cell_edge(p,0.02));
 float o = octagon((p-vec2(0.46,0.44))*vec2(1.0,0.85));
 c = mix(c,GRAY,mask(o-0.29));
 c = mix(c,DARK,mask(o-0.23));
 c = mix(c,vec3(0.18,0.32,0.43),mask(o-0.19));
 c = mix(c,ORANGE,box(p,vec2(0.88,0.47),vec2(0.035,0.28)));
 return mix(c,RED,box(p,vec2(0.5,0.87),vec2(0.48,0.055)));
}

vec3 catwalk(vec2 uv) {
 vec2 p = vec2(uv.x,fract(uv.y*3.0));
 if (option == 0) {
  vec3 c = STEEL;
  c = mix(c,GRAY,cut_box(p,vec2(0.5),vec2(0.38,0.47),0.055));
  c = mix(c,RED,step(0.42,abs(p.x-0.5)));
  c = mix(c,PALE,box(p,vec2(0.5,0.50),vec2(0.22,0.025)));
  return c;
 }
 vec3 c = DARK;
 c = mix(c,STEEL,box(p,vec2(0.5,0.5),vec2(0.43,0.12)));
 c = mix(c,GRAY,box(p,vec2(0.5,0.5),vec2(0.33,0.075)));
 c = mix(c,BLUE_FACE,step(0.39,abs(p.x-0.5)));
 return mix(c,STEEL,box(p,vec2(0.5),vec2(0.045,1.0)));
}

vec3 machinery(vec2 uv) {
 vec2 p = vec2(fract(uv.x*2.0),uv.y);
 if (option == 0) {
  vec3 c = RECESS;
  c = mix(c,STEEL*0.70,cut_box(p,vec2(0.5),vec2(0.46,0.43),0.08));
  c = mix(c,DARK,cut_box(p,vec2(0.5),vec2(0.38,0.34),0.06));
  c = mix(c,STEEL,box(p,vec2(0.39,0.50),vec2(0.035,0.25)));
  c = mix(c,STEEL*0.85,box(p,vec2(0.61,0.50),vec2(0.035,0.25)));
  return mix(c,ORANGE,box(p,vec2(0.78,0.28),vec2(0.025,0.07)));
 }
 p = vec2(fract(uv.x*4.0),uv.y);
 vec3 c = RECESS;
 c = mix(c,STEEL*0.80,cut_box(p,vec2(0.5),vec2(0.20,0.42),0.08));
 c = mix(c,DARK,box(p,vec2(0.5,0.5),vec2(0.08,0.25)));
 c = mix(c,BLUE_JOINT,max(box(p,vec2(0.5,0.08),vec2(1.0,0.045)),box(p,vec2(0.5,0.92),vec2(1.0,0.045))));
 return c;
}

vec3 propulsion(vec2 uv) {
 if (option == 0) {
  vec2 p = uv-0.5; float o = octagon(p);
  vec3 c = BLUE;
  c = mix(c,RED,mask(o-0.46));
  c = mix(c,STEEL,mask(o-0.38));
  float a = atan(p.y,p.x);
  float slots = step(0.40,cos(a*12.0)) * mask(o-0.35) * (1.0-mask(o-0.25));
  c = mix(c,DARK,slots);
  c = mix(c,PALE,mask(o-0.23));
  c = mix(c,BLUE_JOINT,mask(o-0.19));
  return mix(c,DARK,mask(o-0.12));
 }
 vec2 p=vec2(fract(uv.x*4.0),uv.y);
 vec3 c=BLUE_JOINT;
 c=mix(c,STEEL,box(p,vec2(0.5),vec2(0.36,0.5)));
 c=mix(c,GRAY,box(p,vec2(0.5),vec2(0.17,0.5)));
 c=mix(c,RED,max(box(p,vec2(0.5,0.13),vec2(1.0,0.08)),box(p,vec2(0.5,0.87),vec2(1.0,0.08))));
 return mix(c,ORANGE,box(p,vec2(0.5,0.28),vec2(1.0,0.025)));
}

vec3 warning(vec2 uv) {
 if (option == 0) {
  float stripe=step(0.5,fract(uv.x*4.0+uv.y*0.5));
  vec3 c=mix(DARK,YELLOW,stripe);
  return mix(c,RED,step(0.43,abs(uv.y-0.5)));
 }
 vec2 p=vec2(fract(uv.x*3.0),uv.y);
 vec3 c=DARK;
 float chevron=line(p.x-0.25-abs(p.y-0.5)*0.65,0.09);
 c=mix(c,ORANGE,chevron);
 return mix(c,PALE,box(p,vec2(0.5,0.08),vec2(0.35,0.023)));
}

vec3 insignia(vec2 uv) {
 vec2 p=uv-0.5;
 vec3 c=BLUE;
 if (option == 0) {
  // An original twin-fin reactor badge, not the source game's faction bitmap.
  float shield=mask(octagon(p*vec2(0.90,1.0))-0.35);
  c=mix(c,RED,shield);
  float core=cut_box(p,vec2(0.0),vec2(0.065,0.23),0.035);
  float fins=segment(p,vec2(-0.24,-0.13),vec2(-0.09,0.03),0.055);
  fins=max(fins,segment(p,vec2(0.24,-0.13),vec2(0.09,0.03),0.055));
  fins=max(fins,segment(p,vec2(-0.20,0.15),vec2(-0.09,0.07),0.04));
  fins=max(fins,segment(p,vec2(0.20,0.15),vec2(0.09,0.07),0.04));
  c=mix(c,PALE,max(core,fins));
  return mix(c,BLUE_JOINT,box(p,vec2(0.0),vec2(0.025,0.10)));
 }
 c=mix(c,RED,cut_box(p,vec2(0.0),vec2(0.44,0.27),0.10));
 float mark=max(segment(p,vec2(-0.30,-0.15),vec2(-0.16,0.0),0.035),segment(p,vec2(-0.16,0.0),vec2(-0.30,0.15),0.035));
 mark=max(mark,box(p,vec2(0.05,0.0),vec2(0.035,0.16)));
 mark=max(mark,box(p,vec2(0.20,0.0),vec2(0.035,0.16)));
 c=mix(c,PALE,mark);
 return mix(c,YELLOW,box(p,vec2(0.29,0.0),vec2(0.018,0.10)));
}

vec3 lamps(vec2 uv) {
 if (option == 0) {
  vec3 c=GRAY;
  c=mix(c,RED,cut_box(uv,vec2(0.5),vec2(0.47,0.40),0.07));
  c=mix(c,DARK,cut_box(uv,vec2(0.5),vec2(0.40,0.28),0.05));
  vec2 p=vec2(fract(uv.x*3.0),uv.y);
  return mix(c,YELLOW,cut_box(p,vec2(0.5),vec2(0.22,0.17),0.035));
 }
 vec3 c=BLUE;
 c=mix(c,DARK,cut_box(uv,vec2(0.5),vec2(0.45,0.26),0.055));
 c=mix(c,PALE,cut_box(uv,vec2(0.5),vec2(0.37,0.14),0.035));
 c=mix(c,BLUE_JOINT,box(uv,vec2(0.5),vec2(0.012,0.15)));
 return mix(c,ORANGE,max(box(uv,vec2(0.055,0.5),vec2(0.025,0.20)),box(uv,vec2(0.945,0.5),vec2(0.025,0.20))));
}

void fragment() {
 vec3 c=GRAY;
 if(item==1) c=deck(UV);
 else if(item==2) c=trim(UV);
 else if(item==3) c=hull(UV);
 else if(item==8) c=guard(UV);
 else if(item==9) c=cabin(UV);
 else if(item==10) c=catwalk(UV);
 else if(item==11) c=machinery(UV);
 else if(item==12) c=propulsion(UV);
 else if(item==13) c=warning(UV);
 else if(item==14) c=insignia(UV);
 else if(item==15) c=lamps(UV);
 COLOR=vec4(c,1.0);
}
