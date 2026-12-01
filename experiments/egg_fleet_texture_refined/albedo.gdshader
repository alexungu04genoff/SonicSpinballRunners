shader_type canvas_item;
render_mode unshaded;
uniform int item = 1;
uniform bool red_structure = false;

// Selected Phase 2 artwork rebuilt in final-resolution design coordinates.
// Shapes describe paint, joints and material regions, never directional lighting.
// Consistent native-pixel edge softness replaces the rough sketches' UV-wide edges.
const vec3 BLUE = vec3(.185,.345,.775);
const vec3 BLUE_FACE = vec3(.225,.405,.815);
const vec3 BLUE_JOINT = vec3(.16,.285,.58);
const vec3 RED = vec3(.79,.215,.19);
const vec3 RED_INSET = vec3(.59,.18,.17);
const vec3 ORANGE = vec3(.91,.49,.17);
const vec3 GOLD = vec3(.94,.745,.265);
const vec3 GRAY = vec3(.635,.70,.735);
const vec3 STEEL = vec3(.44,.525,.585);
const vec3 PALE = vec3(.805,.845,.835);
const vec3 DARK = vec3(.115,.18,.235);
const vec3 GLASS = vec3(.165,.295,.39);

float fill(float d) {return 1.-smoothstep(-.6,.6,d);}
float stroke(float d,float w) {return fill(abs(d)-w);}
float box(vec2 p,vec2 c,vec2 h) {vec2 q=abs(p-c)-h;return fill(max(q.x,q.y));}
float cutbox(vec2 p,vec2 c,vec2 h,float cut) {
 vec2 q=abs(p-c);return fill(max(max(q.x-h.x,q.y-h.y),(q.x+q.y-h.x-h.y+cut)*.7071068));
}
float roundbox(vec2 p,vec2 c,vec2 h,float r) {
 vec2 q=abs(p-c)-h+r;
 return fill(length(max(q,vec2(0)))+min(max(q.x,q.y),0.)-r);
}
float segment(vec2 p,vec2 a,vec2 b,float w) {
 vec2 v=b-a;return fill(length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.))-w);
}
float periodic_distance(float x,float period) {return abs(mod(x+period*.5,period)-period*.5);}
float octagon(vec2 p) {p=abs(p);return max(max(p.x,p.y),(p.x+p.y)*.7071068);}
float cross2(vec2 a,vec2 b) {return a.x*b.y-a.y*b.x;}
float triangle(vec2 p,vec2 a,vec2 b,vec2 c) {
 float s=sign(cross2(b-a,c-a));
 return fill(-min(cross2(b-a,p-a)*s/length(b-a),
  min(cross2(c-b,p-b)*s/length(c-b),cross2(a-c,p-c)*s/length(a-c))));
}

vec3 deck_1B(vec2 uv) {
 vec2 p=uv*512.;float column=floor(p.x/256.);
 vec2 q=vec2(mod(p.x,256.),mod(p.y+mod(column,2.)*128.,256.));
 float tongue=step(82.,q.x)*(1.-step(174.,q.x));
 float wrapped_y=p.y+mod(column,2.)*128.+tongue*48.;
 float alternate=mod(column+floor(wrapped_y/256.),2.);
 vec3 c=mix(vec3(.495,.605,.685),vec3(.515,.625,.702),alternate);
 float seam=stroke(periodic_distance(wrapped_y,256.),1.6);
 seam=max(seam,stroke(periodic_distance(p.x,256.),1.6));
 seam=max(seam,segment(q,vec2(82,208),vec2(82,256),1.6));
 seam=max(seam,segment(q,vec2(174,208),vec2(174,256),1.6));
 c=mix(c,vec3(.365,.475,.555),seam);
 vec2 f=vec2(q.x,mod(wrapped_y,256.));
 float catches=max(roundbox(f,vec2(30,38),vec2(12,4),1.5),roundbox(f,vec2(226,218),vec2(12,4),1.5));
 return mix(c,vec3(.615,.695,.74),catches);
}

vec3 trim_2E(vec2 uv) {
 vec2 p=vec2(mod(uv.x*512.,512./3.),uv.y*128.);float mid=256./3.;
 vec3 c=STEEL;
 c=mix(c,GRAY,box(p,vec2(mid,64),vec2(100,30)));
 c=mix(c,RED,cutbox(p,vec2(mid,64),vec2(25,56),4.));
 c=mix(c,RED_INSET,cutbox(p,vec2(mid,64),vec2(18,27),3.));
 c=mix(c,PALE,cutbox(p,vec2(mid,64),vec2(10,10),2.));
 return mix(c,STEEL,box(p,vec2(mid,64),vec2(5,1)));
}

vec3 hull_3D(vec2 uv) {
 vec2 p=uv*vec2(512,256);float span=512./3.;vec2 q=vec2(mod(p.x,span),p.y);
 vec3 c=red_structure?RED:BLUE_FACE;
 c=mix(c,red_structure?RED_INSET:BLUE_JOINT,stroke(periodic_distance(p.x,span),1.65));
 c=mix(c,red_structure?RED_INSET:BLUE,cutbox(q,vec2(span*.5,211),vec2(span*.45,28),4.));
 c=mix(c,GOLD,box(q,vec2(span*.5,136),vec2(span,16)));
 c=mix(c,ORANGE,box(q,vec2(span*.5,136),vec2(10,16)));
 c=mix(c,GRAY,box(q,vec2(span*.5,26),vec2(span,18)));
 c=mix(c,STEEL,stroke(periodic_distance(p.x,span),2.)*box(q,vec2(span*.5,26),vec2(span,18)));
 return c;
}

vec3 cap_4A(vec2 uv) {
 // This is the voted original 3A armor construction, not the new 3D hull belt.
 vec2 p=vec2(mod(uv.x*512.,256.),uv.y*128.);
 vec3 c=red_structure?RED_INSET:BLUE_JOINT;
 c=mix(c,red_structure?RED:BLUE_FACE,cutbox(p,vec2(128,61),vec2(125,54),5.));
 c=mix(c,red_structure?RED_INSET:BLUE,box(p,vec2(128,90),vec2(116,1.2)));
 c=mix(c,STEEL,roundbox(p,vec2(128,10),vec2(12,3.5),1.));
 return mix(c,RED,box(p,vec2(128,121),vec2(256,5)));
}

vec3 hatches_5D(vec2 uv) {
 vec2 p=uv*512.,q=mod(p,256.)-128.;
 vec3 c=red_structure?RED:GRAY;
 float d=octagon(q);
 c=mix(c,STEEL,fill(d-110.));
 float alternate=mod(floor(p.x/256.)+floor(p.y/256.),2.);
 vec3 face=mix(vec3(.555,.645,.705),vec3(.570,.655,.713),alternate);
 c=mix(c,face,fill(d-106.));
 c=mix(c,STEEL,stroke(q.y,1.3)*fill(d-106.));
 float hinges=max(cutbox(q,vec2(-92,0),vec2(11,17),2.),cutbox(q,vec2(92,0),vec2(11,17),2.));
 c=mix(c,GRAY,hinges);
 float pins=max(box(q,vec2(-92,0),vec2(1,12)),box(q,vec2(92,0),vec2(1,12)));
 return mix(c,STEEL,pins*.65);
}

vec3 channel_6E(vec2 uv) {
 vec2 p=uv*vec2(512,128);vec3 c=RED;
 c=mix(c,RED_INSET,box(p,vec2(256,66),vec2(512,12)));
 c=mix(c,GRAY,box(p,vec2(256,14),vec2(512,4.5)));
 return mix(c,STEEL,stroke(periodic_distance(p.x,128.),1.2));
}

vec3 ramp_7D(vec2 uv) {
 vec2 p=uv*vec2(256,512);
 float travel=p.y+abs(p.x-128.)*.72;
 float alternate=mod(floor(travel/256.),2.);
 vec3 c=mix(GRAY,vec3(.605,.675,.72),alternate);
 // A periodic V-joint crosses the width, with no baked tilt or illumination.
 c=mix(c,STEEL,stroke(periodic_distance(travel,256.),1.5));
 return mix(c,vec3(.49,.59,.675),fill(114.-abs(p.x-128.)));
}

vec3 guard_8E(vec2 uv) {
 vec2 p=vec2(mod(uv.x*512.,512./3.),uv.y*128.);float mid=256./3.;
 vec3 c=RED;
 c=mix(c,RED_INSET,box(p,vec2(mid,90),vec2(200,16)));
 c=mix(c,GRAY,cutbox(p,vec2(mid,61),vec2(9,50),2.));
 c=mix(c,STEEL,roundbox(p,vec2(mid,61),vec2(3.5,20),1.5));
 return mix(c,PALE,box(p,vec2(mid,15),vec2(200,2.5)));
}

vec3 cabin_9A(vec2 uv) {
 vec2 p=vec2(mod(uv.x*512.,256.),uv.y*256.);vec3 c=GRAY;
 c=mix(c,RED,box(p,vec2(128,46),vec2(256,32)));
 c=mix(c,STEEL,stroke(periodic_distance(p.x,256.),1.3));
 c=mix(c,DARK,cutbox(p,vec2(128,106),vec2(110,51),9.));
 c=mix(c,GLASS,cutbox(p,vec2(128,106),vec2(101,43),7.));
 c=mix(c,GRAY,box(p,vec2(128,106),vec2(4.5,47)));
 c=mix(c,STEEL,cutbox(p,vec2(128,205),vec2(76,19),3.));
 return mix(c,GRAY,cutbox(p,vec2(128,205),vec2(72,15),2.));
}

vec3 bridge_10A(vec2 uv) {
 vec2 p=vec2(uv.x*256.,mod(uv.y*512.,512./3.));float mid=256./3.;
 vec3 c=STEEL;
 c=mix(c,GRAY,cutbox(p,vec2(128,mid),vec2(98,mid-3.),6.));
 c=mix(c,RED,fill(107.-abs(p.x-128.)));
 return mix(c,PALE,roundbox(p,vec2(128,mid),vec2(55,3),1.));
}

vec3 machinery_11E(vec2 uv) {
 vec2 p=uv*vec2(512,256),q=p-vec2(184,128);float r=length(q);
 vec3 c=DARK;
 c=mix(c,STEEL,fill(r-105.));
 c=mix(c,BLUE_JOINT,fill(r-88.));
 float angle=atan(q.y,q.x);
 float blade=1.-smoothstep(.52,.60,cos(angle*6.));
 // Six broad spokes, with the same orientation as the chosen sketch.
 blade=1.-blade;
 c=mix(c,STEEL,blade*fill(r-82.));
 c=mix(c,GRAY,fill(r-25.));
 c=mix(c,RED,cutbox(p,vec2(420,128),vec2(51,84),5.));
 c=mix(c,RED_INSET,cutbox(p,vec2(420,128),vec2(34,53),3.));
 return mix(c,STEEL,cutbox(p,vec2(420,128),vec2(30,49),2.));
}

vec3 nozzle_12B(vec2 uv) {
 vec2 p=vec2(mod(uv.x*512.,128.),uv.y*512.);vec3 c=BLUE_JOINT;
 c=mix(c,STEEL,box(p,vec2(64,256),vec2(46,512)));
 c=mix(c,GRAY,box(p,vec2(64,256),vec2(24,512)));
 float collars=max(box(p,vec2(64,67),vec2(128,40)),box(p,vec2(64,445),vec2(128,40)));
 c=mix(c,RED,collars);
 return mix(c,ORANGE,box(p,vec2(64,144),vec2(128,11)));
}

vec3 warning_13A(vec2 uv) {
 vec2 p=uv*vec2(512,128);
 float phase=mod(p.x+p.y*.5,128.);
 // Distance to the stripe center keeps both periodic edges equally soft.
 float yellow=fill(abs(phase-96.)-32.);
 vec3 c=mix(DARK,GOLD,yellow);
 return mix(c,RED,fill(55.-abs(p.y-64.)));
}

vec3 roundel_14E(vec2 uv) {
 vec2 p=(uv-.5)*512.;vec3 c=BLUE_FACE;
 float ring=stroke(length(p)-164.,28.);
 ring*=1.-box(p,vec2(0),vec2(28,256));
 c=mix(c,PALE,ring);
 float fins=triangle(p,vec2(-92,72),vec2(15,-102),vec2(15,72));
 fins=max(fins,triangle(p,vec2(21,72),vec2(107,-61),vec2(107,72)));
 c=mix(c,RED,fins);
 return mix(c,GOLD,box(p,vec2(0,174),vec2(20,12)));
}

vec3 lamps_15A(vec2 uv) {
 vec2 p=uv*vec2(512,128);vec3 c=GRAY;
 c=mix(c,RED,cutbox(p,vec2(256,64),vec2(239,53),10.));
 c=mix(c,DARK,cutbox(p,vec2(256,64),vec2(211,37),8.));
 float lenses=0.;
 for(int i=0;i<3;i++) {
  float x=94.+float(i)*162.;
  lenses=max(lenses,cutbox(p,vec2(x,64),vec2(36,22),5.));
 }
 return mix(c,GOLD,lenses);
}

void fragment() {
 vec3 c=GRAY;
 if(item==1)c=deck_1B(UV);
 else if(item==2)c=trim_2E(UV);
 else if(item==3)c=hull_3D(UV);
 else if(item==4)c=cap_4A(UV);
 else if(item==5)c=hatches_5D(UV);
 else if(item==6)c=channel_6E(UV);
 else if(item==7)c=ramp_7D(UV);
 else if(item==8)c=guard_8E(UV);
 else if(item==9)c=cabin_9A(UV);
 else if(item==10)c=bridge_10A(UV);
 else if(item==11)c=machinery_11E(UV);
 else if(item==12)c=nozzle_12B(UV);
 else if(item==13)c=warning_13A(UV);
 else if(item==14)c=roundel_14E(UV);
 else if(item==15)c=lamps_15A(UV);
 COLOR=vec4(c,1.);
}
