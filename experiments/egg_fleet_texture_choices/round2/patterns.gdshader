shader_type canvas_item;
render_mode unshaded;
// Additional Phase 1 D/E ideas. Original A/B artwork is not regenerated.
// All fills are flat albedo regions: no baked illumination, relief maps or noise.
uniform int item = 1;
uniform int option = 0;
const vec3 BLUE = vec3(.17,.32,.77);
const vec3 COBALT = vec3(.22,.40,.81);
const vec3 BLUE_SEAM = vec3(.14,.25,.51);
const vec3 RED = vec3(.79,.20,.18);
const vec3 RED_SEAM = vec3(.56,.16,.17);
const vec3 ORANGE = vec3(.91,.49,.17);
const vec3 GOLD = vec3(.94,.74,.25);
const vec3 GRAY = vec3(.64,.70,.73);
const vec3 STEEL = vec3(.42,.51,.57);
const vec3 PALE = vec3(.81,.85,.83);
const vec3 DARK = vec3(.11,.18,.24);
const vec3 GLASS = vec3(.18,.31,.40);
float mask(float d) { return 1.-smoothstep(-.002,.002,d); }
float line(float d,float w) { return mask(abs(d)-w); }
float box(vec2 p,vec2 c,vec2 h) { vec2 q=abs(p-c)-h;return mask(max(q.x,q.y)); }
float cutbox(vec2 p,vec2 c,vec2 h,float bevel) {
 vec2 q=abs(p-c);return mask(max(max(q.x-h.x,q.y-h.y),(q.x+q.y-h.x-h.y+bevel)*.7071));
}
float pill(vec2 p,vec2 c,vec2 h,float r) {
 vec2 q=abs(p-c)-h+r;return mask(length(max(q,vec2(0)))+min(max(q.x,q.y),0.)-r);
}
float edge(vec2 p,float w) {vec2 q=min(fract(p),1.-fract(p));return mask(min(q.x,q.y)-w);}
float circle(vec2 p,vec2 c,float r) {return mask(length(p-c)-r);}
float oct(vec2 p) {p=abs(p);return max(max(p.x,p.y),(p.x+p.y)*.7071);}
float segment(vec2 p,vec2 a,vec2 b,float w) {
 vec2 v=b-a;return mask(length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.))-w);
}
float cross2(vec2 a,vec2 b) {return a.x*b.y-a.y*b.x;}
float triangle(vec2 p,vec2 a,vec2 b,vec2 c) {
 float s=sign(cross2(b-a,c-a));
 // Normalize edge distances so small stencil details have the same sharpness.
 return mask(-min(cross2(b-a,p-a)*s/length(b-a),
  min(cross2(c-b,p-b)*s/length(c-b),cross2(a-c,p-c)*s/length(a-c))));
}

vec3 lower_deck(vec2 uv) {
 if(option==0) {
  vec2 p=vec2(uv.x,fract(uv.y*2.));vec3 c=GRAY;
  c=mix(c,vec3(.54,.63,.70),box(p,vec2(.5),vec2(.055,1.)));
  float joint=line(p.y-.5,.012)*(1.-box(p,vec2(.5),vec2(.10,1.)));
  c=mix(c,STEEL,joint);
  float splice=box(p,vec2(.5,.08),vec2(.055,.08));
  c=mix(c,STEEL,splice);
  return mix(c,GRAY,box(p,vec2(.5,.08),vec2(.027,.05)));
 }
 vec2 p=uv*2.,f=fract(p);vec3 c=STEEL;
 float alt=mod(floor(p.x)+floor(p.y),2.);
 vec3 face=mix(vec3(.65,.71,.74),vec3(.54,.63,.69),alt);
 c=mix(c,face,cutbox(f,vec2(.5),vec2(.465),.045));
 float inset=max(box(f,vec2(.16,.14),vec2(.065,.014)),box(f,vec2(.84,.86),vec2(.065,.014)));
 return mix(c,STEEL,inset*.55);
}

vec3 lower_border(vec2 uv) {
 vec2 p=vec2(fract(uv.x*3.),uv.y);
 if(option==0) {
  vec3 c=GRAY;
  float teeth=box(p,vec2(.5,.56),vec2(.35,.23));
  c=mix(c,ORANGE,max(box(p,vec2(.5,.27),vec2(1.,.22)),teeth));
  c=mix(c,RED_SEAM,box(p,vec2(.5,.18),vec2(.22,.035)));
  return mix(c,STEEL,box(p,vec2(.5,.91),vec2(1.,.045)));
 }
 vec3 c=STEEL;
 c=mix(c,GRAY,box(p,vec2(.5),vec2(1.,.23)));
 c=mix(c,RED,box(p,vec2(.5),vec2(.15,.45)));
 c=mix(c,RED_SEAM,box(p,vec2(.5),vec2(.11,.22)));
 return mix(c,PALE,box(p,vec2(.5),vec2(.065,.08)));
}

vec3 hull(vec2 uv) {
 if(option==0) {
  vec2 p=fract(uv*vec2(3.,1.));vec3 c=COBALT;
  c=mix(c,BLUE_SEAM,edge(p,.012));
  c=mix(c,BLUE,box(p,vec2(.5,.82),vec2(.45,.12)));
  c=mix(c,GOLD,box(p,vec2(.5,.53),vec2(1.,.065)));
  c=mix(c,ORANGE,box(p,vec2(.5,.53),vec2(.07,.065)));
  c=mix(c,GRAY,box(p,vec2(.5,.10),vec2(1.,.07)));
  return mix(c,STEEL,box(p,vec2(.5,.10),vec2(.025,.07)));
 }
 vec2 p=fract(uv*vec2(2.,1.));vec3 c=RED;
 float panel_joint=line(p.x-(.33+.28*p.y),.014);
 c=mix(c,RED_SEAM,max(panel_joint,line(p.y-.78,.013)));
 vec2 g=vec2(fract(p.x*3.),p.y);
 float gill=box(g,vec2(.5,.48),vec2(.23,.11));
 c=mix(c,RED_SEAM,gill);
 c=mix(c,DARK,box(g,vec2(.5,.48),vec2(.18,.055)));
 c=mix(c,GRAY,box(p,vec2(.5,.08),vec2(1.,.06)));
 return mix(c,BLUE_SEAM,box(p,vec2(.5,.94),vec2(1.,.045)));
}

vec3 cap(vec2 uv) {
 vec2 p=vec2(fract(uv.x*3.),uv.y);
 if(option==0) {
  vec3 c=GRAY;
  c=mix(c,STEEL,max(line(p.y-.20,.018),line(p.y-.78,.018)));
  c=mix(c,STEEL,line(p.x,.014)+line(p.x-1.,.014));
  c=mix(c,BLUE,box(p,vec2(.5,.49),vec2(.055,.22)));
  return c;
 }
 vec3 c=BLUE_SEAM;
 c=mix(c,COBALT,pill(p,vec2(.5),vec2(.475,.44),.15));
 c=mix(c,BLUE,box(p,vec2(.5,.72),vec2(.39,.018)));
 return mix(c,GRAY,box(p,vec2(.5,.12),vec2(.09,.045)));
}

vec3 upper_deck(vec2 uv) {
 if(option==0) {
  vec2 p=fract(uv*2.);vec3 c=GRAY;
  c=mix(c,STEEL,mask(oct(p-.5)-.43));
  c=mix(c,vec3(.55,.64,.70),mask(oct(p-.5)-.395));
  c=mix(c,STEEL,line(p.y-.5,.012)*box(p,vec2(.5),vec2(.38)));
  float hinge=max(box(p,vec2(.14,.5),vec2(.045,.08)),box(p,vec2(.86,.5),vec2(.045,.08)));
  return mix(c,GRAY,hinge);
 }
 vec3 c=GRAY;
 c=mix(c,STEEL,cutbox(uv,vec2(.5),vec2(.44),.07));
 c=mix(c,vec3(.52,.61,.67),cutbox(uv,vec2(.5),vec2(.39),.05));
 vec2 p=vec2(uv.x,fract(uv.y*5.));
 float slots=box(p,vec2(.5),vec2(.30,.20))*box(uv,vec2(.5),vec2(.36));
 c=mix(c,vec3(.37,.46,.52),slots);
 return mix(c,GRAY,box(uv,vec2(.5),vec2(.055,.39)));
}

vec3 upper_border(vec2 uv) {
 vec2 p=vec2(fract(uv.x*4.),uv.y);
 if(option==0) {
  vec3 c=BLUE;
  c=mix(c,GRAY,box(p,vec2(.5,.23),vec2(1.,.18)));
  c=mix(c,GRAY,box(p,vec2(.5,.56),vec2(.24,.18)));
  return mix(c,STEEL,box(p,vec2(.5,.23),vec2(.025,.18)));
 }
 vec3 c=RED;
 c=mix(c,RED_SEAM,box(p,vec2(.5,.52),vec2(1.,.11)));
 c=mix(c,GRAY,box(p,vec2(.5,.11),vec2(1.,.045)));
 c=mix(c,STEEL,line(p.x,.017)+line(p.x-1.,.017));
 return c;
}

vec3 ramp(vec2 uv) {
 if(option==0) {
  float y=uv.y*2.+abs(uv.x-.5)*.72;
  vec3 c=mix(GRAY,vec3(.59,.67,.72),mod(floor(y),2.));
  c=mix(c,STEEL,line(min(fract(y),1.-fract(y)),.016));
  c=mix(c,vec3(.48,.58,.68),step(.445,abs(uv.x-.5)));
  return c;
 }
 vec2 p=vec2(uv.x,fract(uv.y*4.));vec3 c=STEEL;
 c=mix(c,GRAY,cutbox(p,vec2(.5),vec2(.48,.445),.065));
 c=mix(c,vec3(.56,.64,.69),box(p,vec2(.5,.50),vec2(.35,.035)));
 float links=max(box(p,vec2(.09,.0),vec2(.045,.17)),box(p,vec2(.91,1.),vec2(.045,.17)));
 return mix(c,vec3(.48,.58,.67),links);
}

vec3 guard(vec2 uv) {
 vec2 p=vec2(fract(uv.x*3.),uv.y);
 if(option==0) {
  vec3 c=ORANGE;
  c=mix(c,GRAY,box(p,vec2(.5,.10),vec2(1.,.06)));
  c=mix(c,DARK,box(p,vec2(.5,.50),vec2(.31,.16)));
  c=mix(c,ORANGE,box(p,vec2(.5,.48),vec2(.31,.035)));
  return mix(c,STEEL,box(p,vec2(.5,.91),vec2(1.,.05)));
 }
 vec3 c=RED;
 c=mix(c,RED_SEAM,box(p,vec2(.5,.70),vec2(1.,.13)));
 c=mix(c,GRAY,box(p,vec2(.5,.48),vec2(.055,.40)));
 c=mix(c,STEEL,box(p,vec2(.5,.48),vec2(.027,.16)));
 return mix(c,PALE,box(p,vec2(.5,.12),vec2(1.,.027)));
}

vec3 cabin(vec2 uv) {
 if(option==0) {
  vec3 c=GRAY;
  c=mix(c,BLUE,box(uv,vec2(.5,.91),vec2(1.,.075)));
  c=mix(c,RED,box(uv,vec2(.5,.12),vec2(1.,.075)));
  c=mix(c,DARK,box(uv,vec2(.5,.37),vec2(1.,.18)));
  c=mix(c,GLASS,box(uv,vec2(.5,.37),vec2(1.,.145)));
  vec2 p=vec2(fract(uv.x*3.),uv.y);
  c=mix(c,GRAY,box(p,vec2(.0,.37),vec2(.035,.18))+box(p,vec2(1.,.37),vec2(.035,.18)));
  c=mix(c,STEEL,line(p.x-.5,.010)*box(p,vec2(.5,.70),vec2(1.,.13)));
  return c;
 }
 vec2 p=vec2(fract(uv.x*2.),uv.y);vec3 c=RED;
 c=mix(c,RED_SEAM,edge(p,.018));
 c=mix(c,DARK,box(p,vec2(.5,.42),vec2(.37,.30)));
 float shutters=max(box(p,vec2(.5,.25),vec2(.32,.055)),
  max(box(p,vec2(.5,.42),vec2(.32,.055)),box(p,vec2(.5,.59),vec2(.32,.055))));
 c=mix(c,GRAY,shutters);
 c=mix(c,STEEL,box(p,vec2(.5,.88),vec2(.33,.045)));
 return c;
}

vec3 catwalk(vec2 uv) {
 vec2 p=vec2(uv.x,fract(uv.y*3.));
 if(option==0) {
  vec3 c=DARK;
  c=mix(c,STEEL,box(p,vec2(.5,.5),vec2(.48,.105)));
  c=mix(c,GRAY,box(p,vec2(.5,.5),vec2(.28,.48)));
  c=mix(c,BLUE,step(.445,abs(p.x-.5)));
  c=mix(c,STEEL,box(p,vec2(.5,0.),vec2(.28,.018))+box(p,vec2(.5,1.),vec2(.28,.018)));
  return c;
 }
 vec3 c=vec3(.48,.58,.64);
 c=mix(c,GRAY,box(p,vec2(.5),vec2(.42,.45)));
 float brace=max(segment(p,vec2(.17,.16),vec2(.83,.84),.022),segment(p,vec2(.83,.16),vec2(.17,.84),.022));
 c=mix(c,STEEL,brace);
 c=mix(c,RED,step(.45,abs(p.x-.5)));
 return c;
}

vec3 machinery(vec2 uv) {
 if(option==0) {
  vec2 p=vec2(fract(uv.x*3.),uv.y);vec3 c=DARK;
  float pipes=max(box(p,vec2(.5,.31),vec2(1.,.075)),box(p,vec2(.5,.69),vec2(1.,.075)));
  c=mix(c,STEEL,pipes);
  float saddle=box(p,vec2(.5,.5),vec2(.105,.38));
  c=mix(c,RED,saddle);
  c=mix(c,GRAY,max(box(p,vec2(.5,.31),vec2(.13,.11)),box(p,vec2(.5,.69),vec2(.13,.11))));
  return c;
 }
 vec2 p=vec2((uv.x-.36)*2.,uv.y-.5);float r=length(p);
 vec3 c=DARK;
 c=mix(c,STEEL,mask(r-.41));
 c=mix(c,BLUE_SEAM,mask(r-.34));
 float spoke=step(.56,cos(atan(p.y,p.x)*6.))*mask(r-.32);
 c=mix(c,STEEL,spoke);
 c=mix(c,GRAY,mask(r-.10));
 c=mix(c,RED,box(uv,vec2(.82,.5),vec2(.10,.33)));
 return mix(c,STEEL,box(uv,vec2(.82,.5),vec2(.06,.19)));
}

vec3 propulsion(vec2 uv) {
 if(option==0) {
  vec2 p=vec2(fract(uv.x*4.),uv.y);vec3 c=COBALT;
  c=mix(c,BLUE_SEAM,edge(p,.018));
  float gap=box(p,vec2(.5,.67),vec2(.075,.20));
  c=mix(c,DARK,gap);
  c=mix(c,RED,box(p,vec2(.5,.12),vec2(1.,.09)));
  c=mix(c,GRAY,box(p,vec2(.5,.89),vec2(1.,.05)));
  return c;
 }
 vec2 p=vec2(uv.x,fract(uv.y*4.));vec3 c=GRAY;
 c=mix(c,STEEL,box(p,vec2(.5,.12),vec2(1.,.085)));
 c=mix(c,vec3(.55,.63,.68),box(p,vec2(.5,.28),vec2(1.,.04)));
 float seam=line(uv.x-.25,.009)+line(uv.x-.75,.009);
 c=mix(c,STEEL,seam);
 return mix(c,RED,step(.46,abs(uv.y-.5)));
}

vec3 warning(vec2 uv) {
 vec2 p=vec2(fract(uv.x*3.),uv.y);
 if(option==0) {
  vec3 c=ORANGE;
  c=mix(c,DARK,triangle(p,vec2(.5,.15),vec2(.14,.83),vec2(.86,.83)));
  c=mix(c,GOLD,box(p,vec2(.5,.47),vec2(.025,.13)));
  return mix(c,GOLD,box(p,vec2(.5,.70),vec2(.025,.025)));
 }
 vec3 c=DARK;
 float lanes=max(box(p,vec2(.5,.19),vec2(.38,.095)),box(p,vec2(.5,.81),vec2(.38,.095)));
 c=mix(c,GOLD,lanes);
 return mix(c,ORANGE,box(p,vec2(.08,.5),vec2(.04,.31)));
}

vec3 insignia(vec2 uv) {
 vec2 p=uv-.5;vec3 c=BLUE;
 if(option==0) {
  float wings=triangle(p,vec2(-.40,-.22),vec2(-.06,-.06),vec2(-.10,.15));
  wings=max(wings,triangle(p,vec2(.40,-.22),vec2(.06,-.06),vec2(.10,.15)));
  wings=max(wings,triangle(p,vec2(-.28,.24),vec2(-.06,.02),vec2(-.03,.18)));
  wings=max(wings,triangle(p,vec2(.28,.24),vec2(.06,.02),vec2(.03,.18)));
  c=mix(c,PALE,wings);
  c=mix(c,RED,cutbox(p,vec2(0),vec2(.095,.27),.055));
  return mix(c,GOLD,triangle(p,vec2(0,-.15),vec2(-.04,-.03),vec2(.04,-.03)));
 }
 float ring=line(length(p)-.32,.055);
 ring*=1.-box(p,vec2(.0),vec2(.055,.5));
 c=mix(c,PALE,ring);
 float blade=triangle(p,vec2(-.18,.14),vec2(.03,-.20),vec2(.03,.14));
 blade=max(blade,triangle(p,vec2(.04,.14),vec2(.21,-.12),vec2(.21,.14)));
 c=mix(c,RED,blade);
 return mix(c,GOLD,box(p,vec2(0,.34),vec2(.04,.025)));
}

vec3 lamps(vec2 uv) {
 if(option==0) {
  vec3 c=BLUE;
  c=mix(c,GRAY,pill(uv,vec2(.5),vec2(.45,.39),.23));
  c=mix(c,DARK,pill(uv,vec2(.5),vec2(.38,.26),.18));
  c=mix(c,GOLD,pill(uv,vec2(.5),vec2(.32,.17),.13));
  return mix(c,RED,box(uv,vec2(.5,.12),vec2(.09,.035)));
 }
 vec2 p=vec2(uv.x,fract(uv.y*3.));vec3 c=GRAY;
 c=mix(c,DARK,pill(p,vec2(.5),vec2(.37,.43),.15));
 vec3 lens=uv.y<.333?RED:(uv.y<.667?GOLD:PALE);
 c=mix(c,lens,circle(p,vec2(.5),.23));
 return mix(c,BLUE,step(.46,abs(uv.x-.5)));
}

void fragment() {
 vec3 c=GRAY;
 if(item==1)c=lower_deck(UV);
 else if(item==2)c=lower_border(UV);
 else if(item==3)c=hull(UV);
 else if(item==4)c=cap(UV);
 else if(item==5)c=upper_deck(UV);
 else if(item==6)c=upper_border(UV);
 else if(item==7)c=ramp(UV);
 else if(item==8)c=guard(UV);
 else if(item==9)c=cabin(UV);
 else if(item==10)c=catwalk(UV);
 else if(item==11)c=machinery(UV);
 else if(item==12)c=propulsion(UV);
 else if(item==13)c=warning(UV);
 else if(item==14)c=insignia(UV);
 else if(item==15)c=lamps(UV);
 COLOR=vec4(c,1.);
}
