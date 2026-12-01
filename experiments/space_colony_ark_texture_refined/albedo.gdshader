shader_type canvas_item;
render_mode unshaded;

// Structural pigments only. Recesses, chamfers, glass and painted markings have
// their own shapes; no light vector or photograph is baked into the surface.
uniform int role = 1;
const vec3 INK = vec3(27,29,50)/255.0;
const vec3 NAVY = vec3(36,44,66)/255.0;
const vec3 DECK = vec3(55,64,88)/255.0;
const vec3 SLATE = vec3(86,101,124)/255.0;
const vec3 STEEL = vec3(138,159,180)/255.0;
const vec3 PALE = vec3(185,206,219)/255.0;
const vec3 SEAL = vec3(71,63,93)/255.0;
const vec3 HULL = vec3(98,86,126)/255.0;
const vec3 IRIS = vec3(121,109,148)/255.0;
const vec3 MAUVE = vec3(155,119,151)/255.0;
const vec3 LILAC = vec3(166,173,204)/255.0;
const vec3 CERAMIC = vec3(196,201,221)/255.0;
const vec3 TEAL = vec3(67,114,117)/255.0;
const vec3 CYAN = vec3(91,213,230)/255.0;
const vec3 AMBER = vec3(233,169,65)/255.0;
const vec3 HONEY = vec3(255,211,113)/255.0;
const vec3 RED = vec3(211,72,72)/255.0;

float fill(float d) { return 1.0-smoothstep(-0.64,0.64,d); }
float cut_box(vec2 p, vec2 h, float cut) {
	vec2 q=abs(p)-h;
	return max(max(q.x,q.y),(q.x+q.y+cut)*0.707107);
}
float panel(vec2 p,vec2 c,vec2 h,float cut) { return fill(cut_box(p-c,h,cut)); }
float rim(float d,float width) { return fill(abs(d)-width); }
float band(float v,float center,float w) { return rim(v-center,w); }
float line_dist(vec2 p, vec2 a, vec2 b) {
	vec2 v=b-a;
	return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0));
}
float path4(vec2 p,vec2 a,vec2 b,vec2 c,vec2 d) {
	return min(min(line_dist(p,a,b),line_dist(p,b,c)),line_dist(p,c,d));
}
float slots(vec2 p,vec2 c,vec2 half_size,float period) {
	vec2 q=p-c;
	return fill(cut_box(q,half_size,2.0))*band(mod(q.x+0.26*q.y,period),0.5*period,period*0.17);
}
vec3 bolt(vec3 base,vec2 q,float r) {
	float d=length(q);
	base=mix(base,mix(base,SEAL,0.64),fill(d-r));
	base=mix(base,mix(base,STEEL,0.68),fill(d-0.72*r));
	return mix(base,SEAL,fill(d-0.64*r)*band(q.x+q.y,0.0,0.62));
}
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise_field(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
float layered_noise(vec2 p) {
	return noise_field(p)*0.54+noise_field(p*2.09+7.0)*0.28+noise_field(p*4.13-9.0)*0.13+noise_field(p*8.11+13.0)*0.05;
}

// Two sizes of die-cut channel terminate in contacts. A full tile carries four
// plates; their rotated dies alternate without breaking a trace at the outer edge.
vec3 floor_plate(vec2 uv) {
	vec2 cell=floor(uv*2.0);
	vec2 p=fract(uv*2.0)*256.0;
	if (mod(cell.x+cell.y,2.0)>0.5) { p=256.0-p; }
	float skin=cut_box(p-128.0,vec2(125,125),10.0);
	vec3 face=mix(LILAC,CERAMIC,(0.08+0.08*cell.x+0.03*cell.y));
	vec3 c=mix(mix(IRIS,SLATE,0.35),face,fill(skin));
	c=mix(c,mix(face,CERAMIC,0.67),rim(skin+4.8,1.25));
	c=mix(c,mix(face,IRIS,0.22),panel(p,vec2(151,137),vec2(81,62),32.0));
	float primary=min(path4(p,vec2(20,77),vec2(61,77),vec2(96,42),vec2(161,42)),
		path4(p,vec2(42,201),vec2(42,162),vec2(79,125),vec2(139,125)));
	float fork=path4(p,vec2(82,125),vec2(109,98),vec2(145,98),vec2(165,78));
	float lower=path4(p,vec2(214,94),vec2(214,141),vec2(172,183),vec2(125,183));
	float return_trace=path4(p,vec2(219,166),vec2(189,196),vec2(189,219),vec2(152,219));
	float groove=min(min(primary-5.7,fork-3.9),min(lower-4.5,return_trace-2.7));
	c=mix(c,mix(IRIS,LILAC,0.38),fill(groove-1.2));
	c=mix(c,mix(CERAMIC,LILAC,0.18),fill(groove+1.75));
	float tab=panel(p,vec2(131,183),vec2(13,5.5),2.0);
	c=mix(c,mix(face,IRIS,0.35),tab);
	c=mix(c,IRIS,0.65*slots(p,vec2(84,214),vec2(14,4),7.0));
	c=bolt(c,p-vec2(220,31),4.4);
	return bolt(c,p-vec2(23,226),3.2);
}

vec3 rose_curb(vec2 uv) {
	vec2 p=vec2(fract(uv.x*2.0)*256.0,uv.y*96.0);
	float seam=cut_box(p-vec2(128,40),vec2(126,34),5.0);
	vec3 c=mix(SEAL,MAUVE,fill(seam));
	c=mix(c,mix(IRIS,MAUVE,0.42),rim(seam+4.5,1.1));
	vec2 q=p-vec2(125,40);
	float arrow=line_dist(vec2(q.x,abs(q.y)),vec2(-11,16),vec2(7,0));
	c=mix(c,INK,fill(arrow-5.4));
	c=mix(c,RED,fill(arrow-2.5));
	c=mix(c,HULL,slots(p,vec2(42,41),vec2(19,7),8.0));
	c=bolt(c,p-vec2(228,23),3.8);
	c=mix(c,INK,band(p.y,79.5,4.0));
	c=mix(c,AMBER,band(p.y,88.0,2.6));
	return mix(c,IRIS,band(p.y,94.0,1.0));
}

vec3 iris_port(vec2 p) {
	float radius=length(p);
	float angle=atan(p.y,p.x+0.0001);
	vec3 c=mix(SEAL,IRIS,fill(radius-76.0));
	c=mix(c,SEAL,rim(radius-66.5,3.2));
	c=mix(c,NAVY,fill(radius-58.0));
	float wedge=mod(angle+PI,TAU/6.0)-PI/6.0;
	vec2 q=radius*vec2(cos(wedge),sin(wedge));
	float blade=smoothstep(-0.7,0.7,q.y+0.41*q.x-4.6);
	c=mix(c,mix(HULL,IRIS,0.65*step(0.0,q.y)),fill(radius-53.0)*blade);
	c=mix(c,SEAL,rim(radius-52.0,1.5));
	c=mix(c,INK,fill(radius-21.0));
	c=mix(c,TEAL,rim(radius-16.2,3.0));
	c=mix(c,AMBER,fill(radius-7.4));
	c=mix(c,HONEY,fill(radius-4.7));
	vec2 local=radius*vec2(cos(mod(angle+PI/8.0,PI/4.0)-PI/8.0),sin(mod(angle+PI/8.0,PI/4.0)-PI/8.0));
	return bolt(c,local-vec2(72,0),3.3);
}
vec3 hull(vec2 p) {
	vec3 c=mix(SEAL,HULL,panel(p,vec2(256,111),vec2(254,108),10.0));
	float bay=cut_box(p-vec2(342,105),vec2(151,70),22.0);
	c=mix(c,SEAL,fill(bay));
	c=mix(c,IRIS,fill(bay+4.0));
	c=mix(c,mix(IRIS,HULL,0.55),rim(bay+12.0,1.6));
	float run=path4(p,vec2(211,127),vec2(272,127),vec2(319,80),vec2(426,80));
	c=mix(c,HULL,fill(run-5.0));
	c=mix(c,mix(IRIS,LILAC,0.28),fill(run-2.1));
	c=mix(c,SEAL,panel(p,vec2(420,137),vec2(35,10),5.0));
	c=mix(c,SLATE,slots(p,vec2(420,137),vec2(28,6),8.0));
	c=bolt(c,p-vec2(456,52),4.1);
	c=mix(c,iris_port(p-vec2(103,100)),fill(length(p-vec2(103,100))-78.0));
	c=mix(c,INK,band(p.y,192.0,12.0));
	c=mix(c,TEAL,band(p.y,192.0,7.5));
	return mix(c,SLATE,0.65*panel(vec2(mod(p.x,256.0),p.y),vec2(105,192),vec2(9,10),3.0));
}
vec3 ledge(vec2 p) {
	p.x=mod(p.x,256.0);
	float d=cut_box(p-vec2(128,24),vec2(126,23),7.0);
	vec3 c=mix(SEAL,mix(IRIS,HULL,0.25),fill(d));
	c=mix(c,IRIS,band(p.y,12.0,5.0)*fill(d));
	c=mix(c,HULL,rim(d+5.0,1.0));
	c=mix(c,SEAL,panel(p,vec2(127,29),vec2(29,2.6),2.0));
	c=mix(c,INK,band(p.y,59.0,11.0));
	c=mix(c,TEAL,panel(p,vec2(128,59),vec2(104,7.7),5.0));
	c=mix(c,mix(TEAL,STEEL,0.37),band(p.y,59.0,1.0)*panel(p,vec2(128,59),vec2(90,7),2.0));
	return bolt(c,p-vec2(225,23),3.3);
}

vec3 service_hatch(vec2 uv) {
	vec2 p=uv*256.0-128.0;
	vec2 q=abs(p);
	float skin=cut_box(p,vec2(125),15.0);
	float cover_seam=cut_box(p,vec2(77),42.0);
	vec3 c=mix(SEAL,mix(IRIS,HULL,0.5),fill(skin));
	c=mix(c,MAUVE,0.56*rim(cut_box(p,vec2(108),31.0),1.8));
	c=mix(c,SEAL,fill(cover_seam));
	c=mix(c,IRIS,fill(cover_seam+4.2));
	c=mix(c,mix(IRIS,LILAC,0.25),rim(cover_seam+8.0,0.9));
	c=mix(c,HULL,panel(p,vec2(0,-32),vec2(24,8),3.0));
	c=mix(c,SEAL,slots(p,vec2(0,-32),vec2(18,5),6.0));
	float latch=cut_box(p-vec2(0,38),vec2(26,5.5),3.0);
	c=mix(c,HULL,fill(latch));
	c=mix(c,mix(IRIS,SLATE,0.47),fill(latch+1.9));
	c=mix(c,MAUVE,0.62*panel(q,vec2(64,15),vec2(2,6),1.0));
	return bolt(c,q-vec2(92),3.5);
}
vec3 amber_lip(vec2 p) {
	p.x=mod(p.x,256.0);
	float d=cut_box(p-vec2(128,33),vec2(125,28),5.0);
	vec3 c=mix(SEAL,HULL,fill(d));
	c=mix(c,IRIS,0.65*rim(d+4.0,1.1));
	c=mix(c,INK,panel(p,vec2(128,31),vec2(41,13),6.0));
	c=mix(c,SEAL,panel(p,vec2(128,31),vec2(36,9),3.0));
	vec2 pane=p-vec2(128,31);
	pane.x-=clamp(round(pane.x/21.0),-1.0,1.0)*21.0;
	c=mix(c,AMBER,panel(pane,vec2(0),vec2(8.6,6.0),1.5));
	c=mix(c,HONEY,panel(pane,vec2(0),vec2(5.5,4.1),1.2));
	c=mix(c,TEAL,band(p.y,66.0,4.0));
	return bolt(c,p-vec2(23,28),2.8);
}

vec3 treads(vec2 uv) {
	vec2 p=vec2(uv.x*256.0,fract(uv.y*4.0)*64.0);
	float d=cut_box(p-vec2(128,32),vec2(126,30),6.0);
	vec3 c=mix(NAVY,DECK,fill(d));
	c=mix(c,mix(DECK,SLATE,0.35),rim(d+3.7,0.85));
	vec2 mirrored=vec2(abs(p.x-128.0),p.y);
	float bar=line_dist(mirrored,vec2(0,23),vec2(87,36));
	c=mix(c,NAVY,fill(bar-4.0));
	c=mix(c,mix(DECK,SLATE,0.8),fill(bar-2.35));
	c=mix(c,SLATE,0.44*fill(line_dist(mirrored,vec2(11,35),vec2(65,43))-1.2));
	c=mix(c,INK,panel(p,vec2(14,32),vec2(5,13),2.0));
	c=mix(c,CYAN,panel(p,vec2(14,32),vec2(2.3,9),1.5));
	return bolt(c,p-vec2(236,34),2.9);
}
vec3 guard(vec2 p) {
	p.x=mod(p.x,256.0);
	float d=cut_box(p-vec2(128,48),vec2(122,42),16.0);
	vec3 c=mix(INK,DECK,fill(d));
	c=mix(c,SLATE,0.86*rim(d+4.8,1.7));
	c=mix(c,NAVY,panel(p,vec2(133,31),vec2(83,9),7.0));
	c=mix(c,PALE,panel(p,vec2(133,31),vec2(76,5.9),5.5));
	c=mix(c,INK,panel(p,vec2(133,56),vec2(68,7),5.0));
	c=mix(c,CYAN,panel(p,vec2(133,56),vec2(62,3.6),3.5));
	c=mix(c,SLATE,slots(p,vec2(205,70),vec2(13,3),6.0));
	return bolt(c,p-vec2(27,48),4.3);
}
vec3 cabins(vec2 p) {
	float module=floor(p.x/256.0);
	p.x=mod(p.x,256.0);
	vec3 c=mix(SEAL,HULL,panel(p,vec2(128,113),vec2(125,109),9.0));
	float bay=cut_box(p-vec2(128,94),vec2(108,66),12.0);
	c=mix(c,IRIS,rim(bay-4.0,3.0));
	c=mix(c,INK,fill(bay));
	c=mix(c,NAVY,fill(bay+8.0));
	vec2 grid=(p-vec2(35,44))/vec2(21,20);
	vec2 id=floor(grid);
	if (id.x>=0.0 && id.x<9.0 && id.y>=0.0 && id.y<5.0) {
		vec2 pane=fract(grid)*vec2(21,20)-vec2(10.5,10.0);
		float seed=hash(id+vec2(module*33.0,7.0));
		vec3 light=mix(AMBER,HONEY,smoothstep(0.25,0.95,seed));
		vec3 glass=seed<0.27 ? mix(DECK,SLATE,0.4) : light;
		c=mix(c,mix(INK,SLATE,0.42),fill(cut_box(pane,vec2(8.7,6.2),1.4)));
		c=mix(c,glass,fill(cut_box(pane,vec2(7.0,4.5),1.1)));
	}
	c=mix(c,TEAL,band(p.y,183.0,5.3));
	c=mix(c,SEAL,slots(p,vec2(127,202),vec2(47,5),8.0));
	return bolt(c,p-vec2(227,166),3.1);
}

float wrapped_noise(vec2 uv,vec2 count) {
	vec2 grid=uv*count;
	vec2 i=floor(grid),f=fract(grid);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(mod(i,count)),hash(mod(i+vec2(1,0),count)),f.x),
		mix(hash(mod(i+vec2(0,1),count)),hash(mod(i+1.0,count)),f.x),f.y);
}
vec3 impact_field(vec3 base,vec2 uv,float count,bool small) {
	vec2 grid=uv*count;
	vec2 cell=floor(grid);
	vec3 c=base;
	for(int j=-1;j<=1;j++) {
		for(int i=-1;i<=1;i++) {
			vec2 candidate=cell+vec2(float(i),float(j));
			vec2 id=mod(candidate,count);
			float seed=hash(id+vec2(19,7));
			if(seed<(small ? 0.69 : 0.32)) { continue; }
			vec2 center=0.20+0.60*vec2(hash(id+4.0),hash(id+49.0));
			vec2 q=grid-candidate-center;
			float spin=TAU*hash(id+81.0);
			q=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*q;
			q.y*=0.82+0.52*hash(id+83.0);
			float angle=atan(q.y,q.x+0.0001);
			float radius=(small ? 0.12 : 0.28)*mix(0.48,1.16,hash(id+55.0));
			float contour=length(q)/(radius*(1.0+0.074*cos(4.0*angle+seed*12.0)+0.073*sin(3.0*angle)));
			float apron=1.0-smoothstep(0.92,1.30,contour);
			float broken=0.35+0.65*smoothstep(-0.3,0.8,cos(3.0*angle+seed*9.0)+0.38*sin(5.0*angle));
			c=mix(c,vec3(0.64,0.58,0.51),0.39*apron*broken);
			float basin=1.0-smoothstep(0.80,0.99,contour);
			c=mix(c,base*vec3(0.82,0.83,0.85),basin);
			float breccia=1.0-smoothstep(0.40,0.72,contour+0.12*sin(2.0*angle));
			c=mix(c,base*0.94,breccia);
		}
	}
	return c;
}
vec3 asteroid(vec2 uv) {
	float lithology=wrapped_noise(uv+vec2(0.02,0.33),vec2(6,7));
	float bend=0.57*wrapped_noise(uv,vec2(5,3))+0.22*sin(TAU*(uv.x+0.09*sin(uv.y*TAU)));
	float bed=fract(uv.y*3.0+uv.x+bend);
	float layers=0.18*smoothstep(0.02,0.12,bed)+0.47*smoothstep(0.23,0.31,bed)+0.18*smoothstep(0.66,0.70,bed);
	float mineral=wrapped_noise(uv+0.17,vec2(15,11));
	vec3 c=mix(vec3(0.325,0.306,0.296),vec3(0.56,0.507,0.447),0.43*layers+0.42*lithology+0.15*mineral);
	float lamina=1.0-smoothstep(0.003,0.028,abs(bed-0.21));
	c=mix(c,vec3(0.34,0.306,0.291),lamina*smoothstep(0.30,0.68,lithology)*0.76);
	float vein=abs(wrapped_noise(uv+0.13,vec2(7,6))-0.46);
	float fracture=(1.0-smoothstep(0.002,0.021,vein))*smoothstep(0.47,0.68,mineral);
	c=mix(c,vec3(0.32,0.30,0.30),fracture*0.52);
	c=impact_field(c,uv,4.0,false);
	return impact_field(c,uv+vec2(0.31,0.27),9.0,true);
}
vec3 earth_limb(vec2 uv) {
	vec2 p=uv*vec2(960,352);
	vec2 cell=floor(p/13.0);
	vec2 point=2.0+9.0*vec2(hash(cell+5.0),hash(cell+27.0));
	float star=fill(length(mod(p,13.0)-point)-(0.43+0.85*hash(cell+13.0)));
	float dust=layered_noise(p*0.012)*exp(-abs(p.y-194.0+0.19*p.x)*0.016);
	vec3 space=mix(vec3(0.019,0.026,0.064),vec3(0.098,0.111,0.186),dust);
	space=mix(space,mix(STEEL,CERAMIC,hash(cell+9.0)),star*step(0.80,hash(cell)));
	vec2 sphere=(p-vec2(405,1235))/1060.0;
	float distance_to_limb=(length(sphere)-1.0)*1060.0;
	float z=sqrt(max(0.0,1.0-dot(sphere,sphere)));
	// Rotate the visible cap off the pole so the coastlines and cloud banks
	// read as broad structures rather than lines converging at the rim.
	vec3 n=vec3(sphere.x,0.48*sphere.y-0.8773*z,0.8773*sphere.y+0.48*z);
	vec2 map=vec2(atan(n.x,-n.z+0.001),asin(clamp(n.y,-1.0,1.0)))*8.4+vec2(8.2,5.0);
	vec2 coast=map+0.89*vec2(layered_noise(map*1.3+4.0),layered_noise(map*1.7+19.0));
	float land=0.94*layered_noise(coast)+0.06*noise_field(coast*16.0);
	vec3 ocean=mix(vec3(0.045,0.20,0.405),vec3(0.12,0.42,0.65),smoothstep(0.27,0.53,land));
	vec3 ground=mix(vec3(0.16,0.38,0.355),vec3(0.54,0.60,0.48),smoothstep(0.50,0.68,land));
	vec3 earth=mix(ocean,ground,smoothstep(0.508,0.520,land));
	earth=mix(earth,vec3(0.35,0.64,0.66),0.38*(1.0-smoothstep(0.001,0.014,abs(land-0.509))));
	vec2 storm=map-vec2(8.0,0.6);
	float turn=1.35*exp(-dot(storm,storm)*0.6);
	storm=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*storm;
	vec2 front=vec2(storm.x*1.62,storm.y*3.14+0.69*sin(storm.x*1.8));
	front+=0.49*vec2(noise_field(front*1.8),noise_field(front*2.2+11.0));
	float cloud=layered_noise(front+29.0)*0.88+0.12*layered_noise(front*5.0);
	float cover=smoothstep(0.485,0.592,cloud)*smoothstep(0.27,0.54,layered_noise(front*0.39+8.0));
	float wisps=(1.0-smoothstep(0.014,0.048,abs(cloud-0.475)))*smoothstep(0.57,0.74,noise_field(front*1.9));
	earth=mix(earth,vec3(0.67,0.79,0.86),0.42*wisps);
	earth=mix(earth,mix(vec3(0.73,0.81,0.84),vec3(0.94,0.95,0.94),smoothstep(0.52,0.66,cloud)),cover);
	vec3 air=vec3(0.39,0.70,0.90);
	earth=mix(earth,air,0.72*pow(1.0-z,4.0));
	space=mix(space,air,0.60*exp(-abs(distance_to_limb)*0.32));
	earth=mix(earth,vec3(0.73,0.88,0.96),0.54*exp(-abs(distance_to_limb)*0.32));
	return mix(space,earth,fill(distance_to_limb));
}

void fragment() {
	vec3 c;
	switch(role) {
		case 1: c=floor_plate(UV); break;
		case 2: c=rose_curb(UV); break;
		case 3: c=hull(UV*vec2(512,224)); break;
		case 4: c=ledge(UV*vec2(512,80)); break;
		case 5: c=service_hatch(UV); break;
		case 6: c=amber_lip(UV*vec2(512,80)); break;
		case 7: c=treads(UV); break;
		case 8: c=guard(UV*vec2(512,96)); break;
		case 9: c=cabins(UV*vec2(512,224)); break;
		case 10: c=asteroid(UV); break;
		default: c=earth_limb(UV); break;
	}
	COLOR=vec4(c,1.0);
}
