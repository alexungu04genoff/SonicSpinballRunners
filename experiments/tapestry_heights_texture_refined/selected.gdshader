shader_type canvas_item;
render_mode unshaded;

uniform int role = 1;
uniform bool inlay = false;

const vec3 FLAX = vec3(.92,.83,.68);
const vec3 LINEN = vec3(.98,.91,.75);
const vec3 MADDER = vec3(.67,.16,.29);
const vec3 ROSE = vec3(.82,.29,.41);
const vec3 GOLD = vec3(.93,.65,.23);
const vec3 TEAL = vec3(.12,.51,.51);
const vec3 JADE = vec3(.35,.68,.62);
const vec3 INDIGO = vec3(.30,.25,.46);
const vec3 HEATHER = vec3(.51,.39,.61);
const vec3 CEDAR = vec3(.62,.39,.24);
const vec3 CUT = vec3(.76,.52,.33);
const vec3 JOINT = vec3(.40,.27,.22);
const vec3 SLATE = vec3(.43,.47,.54);
const vec3 MOSS = vec3(.36,.45,.34);

float ink(float d) { return 1.-smoothstep(-.48,.48,d); }
float wrap(float t,float span) { return mod(t+span*.5,span)-span*.5; }
float band(float x,float at,float half_width) { return ink(abs(x-at)-half_width); }
float rect(vec2 p,vec2 half_size) {
	vec2 d=abs(p)-half_size;
	return ink(max(d.x,d.y));
}
float oval(vec2 p,vec2 radius) {
	return ink((length(p/radius)-1.)*min(radius.x,radius.y));
}
float lozenge(vec2 p,vec2 radius) {
	return ink((dot(abs(p),1./radius)-1.)*min(radius.x,radius.y));
}
float segment(vec2 p,vec2 a,vec2 b,float radius) {
	vec2 span=b-a;
	return ink(length(p-a-span*clamp(dot(p-a,span)/dot(span,span),0.,1.))-radius);
}
// The figure advances by a few warp ends at a time; the individual yarn lies underneath.
vec2 counted(vec2 p,float step_size) {
	return mix(p,(floor(p/step_size)+.5)*step_size,.82);
}
vec3 cloth(vec3 dye,vec2 p) {
	vec2 cell=floor(p/4.);
	vec2 f=fract(p/4.);
	float over=mod(cell.x+cell.y,2.);
	float crown=mix(sin(PI*f.x),sin(PI*f.y),over);
	float end=mix(sin(PI*f.y),sin(PI*f.x),over);
	float slub=sin(TAU*(p.y+p.x*.25)/32.)*.006;
	return dye*(.956+.057*crown+.014*end+slub);
}
// Striations stay inside the cut of the board and return to their starting phase.
vec3 timber(vec2 p, float width, float lengthwise_repeat, vec3 base) {
	float course=floor(p.y/width);
	float y=mod(p.y,width);
	float phase=TAU*(p.x/lengthwise_repeat+.25*mod(course,4.));
	float bend=sin(phase)+.35*sin(phase*3.+.4);
	float grain=y+2.6*bend;
	float growth=band(wrap(grain,width*.25),0.,.78);
	float fade=.31+.23*cos(phase*2.+y*.08);
	vec3 c=base*(1.+.021*cos(phase)+.018*cos(TAU*grain/width));
	c=mix(c,base*.79,growth*fade);
	return mix(c,mix(JOINT,base,.25),band(wrap(y,width),0.,1.1));
}
vec3 dowel(vec3 base,vec2 p,float size) {
	vec3 c=mix(base,JOINT,oval(p,vec2(size,size*.87)));
	c=mix(c,CUT,oval(p,vec2(size*.66,size*.63)));
	return mix(c,CEDAR,segment(p,vec2(-size*.28,size*.25),vec2(size*.24,-size*.30),.65));
}
vec3 flower(vec2 p,float radius,vec3 background,vec3 petal_color,vec3 inner_color) {
	vec2 q=counted(p,4.)/radius;
	vec2 a=abs(q);
	vec2 b=abs(vec2(q.x+q.y,q.y-q.x))*.707107;
	float spear=abs(max(a.x,a.y)-.49)/.51+min(a.x,a.y)/.26;
	float petal=abs(max(b.x,b.y)-.47)/.43+min(b.x,b.y)/.24;
	vec3 c=mix(background,petal_color,ink((petal-1.)*radius));
	c=mix(c,inner_color,ink((petal-.49)*radius));
	c=mix(c,GOLD,ink((spear-1.)*radius));
	c=mix(c,petal_color,ink((spear-.67)*radius));
	c=mix(c,LINEN,ink((spear-.30)*radius));
	float heart=a.x+a.y;
	c=mix(c,MADDER,ink((heart-.33)*radius));
	c=mix(c,TEAL,ink((heart-.22)*radius));
	return mix(c,JADE,ink((heart-.09)*radius));
}
vec3 floor_panel(vec2 uv) {
	vec2 p=uv*512.;
	vec2 cell=floor(p/16.);
	float over=mod(cell.x+cell.y,2.);
	vec2 run=mix(p.xy,p.yx,over);
	float pair=cos(TAU*run.x/8.);
	float pickup=sin(PI*fract(run.y/16.));
	vec3 c=mix(FLAX,LINEN,.27)*(.988+.017*pair+.015*pickup+.010*(over-.5));
	if (inlay) {
		vec2 q=p-256.;
		c=flower(q,233.,c,MADDER,ROSE);
		vec2 ends=counted(abs(q)-124.,4.);
		c=mix(c,TEAL,lozenge(ends,vec2(20.)));
		c=mix(c,JADE,lozenge(ends,vec2(8.)));
	}
	return cloth(c,p);
}
vec3 diamond_binding(vec2 uv) {
	vec2 p=uv*vec2(512.,96.);
	vec2 q=counted(vec2(wrap(p.x-64.,128.),p.y-48.),4.);
	vec3 c=mix(MADDER,LINEN,lozenge(q,vec2(51.,29.)));
	c=mix(c,GOLD,lozenge(q,vec2(36.,20.)));
	c=mix(c,MADDER,lozenge(q,vec2(20.,12.)));
	c=mix(c,ROSE,lozenge(q,vec2(8.,4.)));
	c=mix(c,GOLD,lozenge(vec2(abs(q.x)-62.,q.y),vec2(8.,5.)));
	float edge=min(p.y,96.-p.y);
	c=mix(c,ROSE,band(edge,5.,2.8));
	c=mix(c,FLAX,band(edge,12.,1.8));
	return cloth(c,p);
}
vec3 hanging_bay(vec2 uv) {
	vec2 p=uv*vec2(512.,256.);
	float x=wrap(p.x-128.,256.);
	vec3 c=timber(p,64.,256.,CEDAR*.81);
	float drop=202.+11.*(1.-abs(x)/87.);
	float post=128.-abs(x);
	c=mix(c,timber(p.yx,32.,256.,CUT),ink(post-12.));
	// Pegged header, sill and cloth hanging on visible loops.
	c=mix(c,timber(p,28.,256.,CEDAR),max(band(p.y,25.,13.),band(p.y,233.,11.)));
	float hem=ink(max(abs(x)-88.,max(51.-p.y,p.y-drop)));
	vec2 q=vec2(x,p.y-130.);
	vec3 panel=flower(q,55.,TEAL,LINEN,GOLD);
	panel=mix(panel,JADE,band(abs(x),78.,2.4));
	panel=mix(panel,GOLD,band(p.y,drop-10.,3.));
	panel=mix(panel,LINEN,band(p.y,drop-16.,1.25));
	c=mix(c,cloth(panel,p),hem);
	c=mix(c,CUT,rect(vec2(x,p.y-44.),vec2(103.,4.5)));
	float loop=band(abs(wrap(x,32.)),0.,2.3)*step(abs(x),80.)*band(p.y,47.,7.);
	c=mix(c,FLAX,loop);
	return dowel(c,vec2(post,p.y-25.),4.);
}
vec3 cross_hitch(vec2 uv) {
	vec2 p=uv*vec2(512.,96.);
	float x=wrap(p.x-64.,128.);
	vec3 c=timber(p,48.,256.,CUT);
	for(int i=0;i<2;i++) {
		float direction=i==0 ? -1. : 1.;
		float knot=x-direction*(p.y-48.)*.49;
		float cord=band(knot,0.,6.0);
		float ply=cos(TAU*(p.y/12.+direction*knot/15.));
		vec3 yarn=mix(MADDER,ROSE,.25+.18*ply);
		c=mix(c,mix(MADDER,JOINT,.5),band(knot,0.,7.5));
		c=mix(c,yarn,cord);
	}
	c=mix(c,MADDER,rect(vec2(x,p.y-48.),vec2(10.,4.)));
	return mix(c,ROSE,rect(vec2(x,p.y-47.),vec2(8.5,1.1)));
}
vec3 terrace(vec2 uv) {
	vec2 p=uv*512.;
	vec2 q=counted(p-256.,4.);
	float d=abs(q.x)+abs(q.y);
	// A full diamond and four quarter diamonds interlock across the selvages.
	vec3 c=mix(INDIGO,HEATHER,.47);
	c=mix(c,TEAL,ink(d-205.));
	c=mix(c,LINEN,band(d,199.,5.));
	c=mix(c,INDIGO,ink(d-157.));
	c=mix(c,MADDER,ink(d-144.));
	c=mix(c,GOLD,band(d,131.,6.));
	c=mix(c,HEATHER,ink(d-98.));
	c=flower(q,69.,c,LINEN,GOLD);
	float corner=512.-d;
	c=mix(c,MADDER,ink(corner-174.));
	c=mix(c,ROSE,band(corner,160.,7.));
	c=mix(c,TEAL,ink(corner-113.));
	c=mix(c,LINEN,band(corner,87.,5.));
	c=mix(c,GOLD,ink(corner-49.));
	vec2 shuttle=vec2(min(abs(q.x),abs(q.y)),256.-max(abs(q.x),abs(q.y)));
	c=mix(c,GOLD,lozenge(shuttle,vec2(30.,22.)));
	return cloth(c,p);
}
vec3 shuttle(vec3 bg,vec2 q,vec3 dye) {
	q=counted(q,2.);
	vec3 c=mix(bg,dye,lozenge(q,vec2(34.,12.)));
	c=mix(c,INDIGO,oval(q,vec2(14.,5.3)));
	c=mix(c,FLAX,rect(q,vec2(5.,3.6)));
	return mix(c,dye,band(q.x,0.,1.2)*band(q.y,0.,3.6));
}
vec3 shuttle_band(vec2 uv) {
	vec2 p=uv*vec2(512.,96.);
	vec2 q=vec2(wrap(p.x-64.,128.),p.y-48.);
	vec3 c=shuttle(INDIGO,q-vec2(-27.,-8.),GOLD);
	c=shuttle(c,q-vec2(27.,8.),JADE);
	float edge=min(p.y,96.-p.y);
	c=mix(c,TEAL,band(edge,8.,3.));
	c=mix(c,FLAX,band(edge,14.,1.3));
	return cloth(c,p);
}
vec3 runner(vec2 uv) {
	vec2 p=uv*vec2(384.,512.);
	vec2 q=counted(vec2(p.x-192.,wrap(p.y-128.,256.)),4.);
	vec3 c=mix(INDIGO,HEATHER,.85);
	c=mix(c,LINEN,lozenge(q,vec2(106.,110.)));
	c=mix(c,INDIGO,lozenge(q,vec2(78.,82.)));
	c=mix(c,GOLD,lozenge(q,vec2(39.,44.)));
	c=mix(c,LINEN,lozenge(q,vec2(17.,22.)));
	c=mix(c,GOLD,lozenge(vec2(abs(q.x)-137.,abs(q.y)-75.),vec2(8.,12.)));
	float edge=min(p.x,384.-p.x);
	c=mix(c,MADDER,ink(edge-16.));
	c=mix(c,ROSE,band(edge,8.,2.));
	c=mix(c,LINEN,band(edge,25.,3.));
	return cloth(c,p);
}

vec3 handrope(vec2 uv) {
	vec2 p=uv*vec2(512.,128.);
	float x=wrap(p.x-64.,128.);
	vec3 c=timber(p,64.,256.,CEDAR);
	c=mix(c,timber(p.yx,32.,128.,CUT),ink(abs(x)-13.));
	c=dowel(c,vec2(x,p.y-98.),5.);
	// Painter's order at every crossing follows the depth of the three plies.
	for(int pass=0;pass<2;pass++) {
		for(int i=0;i<3;i++) {
			float phase=TAU*(p.x/128.+float(i)/3.);
			float front=cos(phase);
			float v=p.y-47.-11.*sin(phase);
			float coverage=band(v,0.,10.5);
			float gate=smoothstep(-.05,.05,front);
			vec3 dye=i==0 ? FLAX : (i==1 ? MADDER : GOLD);
			float twist=cos(TAU*(p.x/16.+v/20.));
			vec3 cord=dye*(.968+.022*twist+.028*front);
			c=mix(c,cord,coverage*(pass==0 ? 1.-gate : gate));
		}
	}
	return c;
}
vec3 loom_bay(vec2 uv) {
	vec2 p=uv*vec2(512.,320.);
	float x=p.x-256.;
	float ax=abs(x);
	vec3 c=timber(p,64.,512.,JOINT);
	// Split the warp into paired ends. Keep the negative space open between them.
	float warp=band(abs(wrap(x,16.)),3.3,1.35);
	float window=rect(vec2(x,p.y-90.),vec2(132.,46.));
	c=mix(c,mix(FLAX,CUT,.19),warp*window);
	float breadth=128.+7.*clamp((p.y-136.)/112.,0.,1.);
	float face=ink(max(ax-breadth,max(132.-p.y,p.y-256.)));
	vec3 rug=flower(vec2(x,p.y-192.),51.,MADDER,LINEN,GOLD);
	rug=mix(rug,TEAL,band(ax,breadth-15.,5.));
	rug=mix(rug,FLAX,band(ax,breadth-25.,1.5));
	rug=mix(rug,GOLD,band(p.y,245.,2.));
	c=mix(c,cloth(rug,p),face);
	float roller=max(band(p.y,51.,9.),band(p.y,261.,10.));
	c=mix(c,timber(p,32.,256.,CUT),roller*ink(ax-166.));
	c=mix(c,FLAX,roller*band(ax,151.,4.));
	c=mix(c,timber(p.yx,32.,320.,CEDAR),band(ax,196.,15.));
	c=mix(c,timber(p,40.,512.,CUT),max(band(p.y,24.,10.),band(p.y,295.,12.)));
	c=dowel(c,vec2(ax-196.,p.y-295.),5.5);
	float tie=band(ax,196.,16.)*max(band(p.y,20.,2.2),band(p.y,27.,2.2));
	return mix(c,FLAX,tie);
}
vec3 scarf_joint(vec2 uv) {
	vec2 p=uv*vec2(512.,256.);
	float row=floor(p.y/64.);
	float y=wrap(p.y-32.,64.);
	float x=wrap(p.x-104.-row*129.,512.);
	vec3 c=timber(p,64.,512.,CEDAR);
	// A stopped scarf ends with a shoulder at each end of its sloping face.
	vec2 q=vec2(x,y);
	float cut=max(segment(q,vec2(-52.,-32.),vec2(-52.,-16.),1.8),
		segment(q,vec2(-52.,-16.),vec2(-31.,-16.),1.8));
	cut=max(cut,segment(q,vec2(-31.,-16.),vec2(31.,16.),1.8));
	cut=max(cut,segment(q,vec2(31.,16.),vec2(52.,16.),1.8));
	cut=max(cut,segment(q,vec2(52.,16.),vec2(52.,32.),1.8));
	c=mix(c,JOINT,cut);
	c=dowel(c,q-vec2(-25.,6.),5.);
	return dowel(c,q-vec2(25.,-6.),5.);
}
vec3 wound_yarn(vec2 uv) {
	vec2 p=uv*vec2(512.,256.);
	float course=p.y-.0625*p.x;
	float row=floor(course/8.);
	// Shallow turns form the body of the spool. The dye sequence closes every four courses.
	float bobbin=cos(TAU*(row+.5)/4.);
	float groove=band(wrap(course,8.),0.,1.05);
	float ply=cos(TAU*(p.x/12.8+course/8.));
	vec3 c=mix(MADDER,ROSE,.30+.12*bobbin+.045*ply);
	c=mix(c,mix(MADDER,INDIGO,.30),groove*.67);
	for(int layer=0;layer<2;layer++) {
		float direction=layer==0 ? -1. : 1.;
		float v=wrap(p.y+direction*p.x*.25+(layer==0 ? 0. : 16.),64.);
		float twist=cos(TAU*(p.x/8.+direction*v/11.));
		vec3 dye=mix(MADDER,ROSE,(layer==0 ? .34 : .60)+.11*twist);
		c=mix(c,dye,band(v,0.,3.7));
		c=mix(c,mix(dye,ROSE,.22),band(v,0.,1.05));
	}
	return c;
}
vec3 kite_sail(vec2 uv) {
	vec2 p=uv*384.;
	vec2 q=counted(p-192.,3.);
	float edge=min(p.x,384.-p.x);
	vec3 c=mix(FLAX,LINEN,.43);
	c=mix(c,INDIGO,lozenge(q,vec2(100.,122.)));
	c=mix(c,TEAL,lozenge(q,vec2(76.,95.)));
	c=mix(c,JADE,lozenge(q,vec2(76.,95.))*step(0.,q.x)*step(q.y,0.));
	c=mix(c,GOLD,lozenge(q,vec2(43.,54.)));
	c=mix(c,LINEN,lozenge(q,vec2(19.,25.)));
	c=mix(c,MADDER,ink(edge-10.));
	c=mix(c,MADDER,band(edge,48.,2.2));
	float stitches=band(edge,57.,1.25)*band(wrap(p.y,16.),0.,4.7);
	c=mix(c,CEDAR,stitches);
	vec2 tie=vec2(q.x,abs(q.y)-140.);
	c=mix(c,GOLD,lozenge(tie,vec2(8.,11.)));
	return cloth(c,p);
}
float tilted_bed(float u) {
	// A folded piecewise-linear bed has sharp breaks in dip along the exposure.
	float a=abs(fract(u+.12)-.5);
	float b=abs(fract(2.*u+.39)-.5);
	return 75.*(a-.25)+20.*(b-.25);
}
vec3 slate_shelves(vec2 uv) {
	vec2 p=uv*vec2(512.,256.);
	float bed=p.y+tilted_bed(uv.x);
	float layer=mod(floor(bed/64.),4.);
	float v=mod(bed,64.);
	float x=wrap(p.x-layer*104.,256.);
	float fracture=x-(v-32.)*(.46-.18*layer);
	float face=step(0.,fracture);
	vec3 c=mix(SLATE,vec3(.55,.53,.59),.28+.19*layer);
	c*=.96+.025*face+.018*step(76.,abs(x));
	float seam=wrap(bed,64.);
	c=mix(c,mix(SLATE,INDIGO,.37),band(seam,0.,2.5)*.8);
	c=mix(c,mix(c,FLAX,.15),band(seam,5.,1.8));
	c=mix(c,mix(c,INDIGO,.22),band(fracture,0.,1.15)*smoothstep(3.,11.,v)*smoothstep(3.,11.,64.-v));
	float secondary=v-32.-.075*abs(x);
	c=mix(c,mix(c,FLAX,.20),band(secondary,0.,1.45)*smoothstep(5.,30.,x)*smoothstep(0.,25.,124.-x));
	return c;
}
float leaf(vec2 p,vec2 axis,float width) {
	float h=dot(p,axis)/dot(axis,axis);
	float crosswise=abs(dot(p,normalize(vec2(-axis.y,axis.x))));
	return ink(max(crosswise-width*max(0.,1.-abs(2.*h-1.)),max(-h,h-1.)*length(axis)));
}
vec2 alpine_center(float k) {
	return vec2(77.+38.*k,105.+34.*sin(1.63*k)+32.*step(4.,k));
}
vec3 saxifrage(vec2 uv) {
	vec2 p=uv*vec2(512.,256.);
	vec3 c=mix(SLATE,MOSS,.52);
	c*=1.+.015*cos(TAU*(uv.x*2.+uv.y))+.014*cos(TAU*(uv.x-uv.y*3.));
	for(int i=0;i<9;i++) {
		float k=float(i);
		// Two irregular banks with room for exposed stone and small outlying tufts.
		vec2 d=p-alpine_center(k);
		float scale=.75+.21*cos(1.91*k);
		d/=scale;
		float edge=length(d*vec2(.77,1.23))-(34.+3.7*sin(d.x*.15+k)+2.5*cos(d.y*.21));
		float pad=cos(d.x*.17+k)+sin(d.y*.23)+cos((d.x+d.y)*.13);
		vec3 cushion=mix(MOSS,vec3(.52,.59,.39),.25+.14*sin(k)+.09*smoothstep(.15,.55,pad));
		c=mix(c,cushion,ink(edge));
	}
	for(int i=0;i<9;i++) {
		float k=float(i);
		vec2 rosette=(p-alpine_center(k))/(.81+.16*cos(1.91*k))-vec2(4.*cos(k),-4.);
		for(int j=0;j<8;j++) {
			float a=TAU*float(j)/8.+k;
			vec2 dir=vec2(cos(a),sin(a));
			vec2 joint=float(j)<4. ? vec2(-7.,6.) : vec2(7.,-4.);
			vec2 arm=dir*(21.+7.*cos(a*3.));
			float lobe=leaf(rosette-joint,arm,5.1);
			c=mix(c,mix(MOSS,JADE,.48+.17*cos(a)),lobe);
			c=mix(c,mix(MOSS,FLAX,.35),leaf(rosette-joint-arm*.53,arm*.46,2.4));
		}
		if(i==1 || i==3 || i==6 || i==8) {
			vec2 tip=vec2(6.*cos(k),-22.-5.*sin(k));
			c=mix(c,MOSS,segment(rosette,vec2(0.),tip,1.4));
			vec2 bud=tip+vec2(9.,6.);
			c=mix(c,MOSS,segment(rosette,tip*.38,bud,1.));
			c=mix(c,mix(ROSE,LINEN,.32),oval(rosette-bud,vec2(3.2,4.7)));
			vec2 hub=rosette-tip;
			for(int j=0;j<5;j++) {
				float a=TAU*float(j)/5.+k;
				vec2 dir=vec2(cos(a),sin(a));
				vec2 local=vec2(dot(hub,dir)-5.9,dot(hub,vec2(-dir.y,dir.x)));
				c=mix(c,mix(ROSE,LINEN,.57+.07*cos(a)),oval(local,vec2(6.6,4.0)));
			}
			c=mix(c,GOLD,oval(hub,vec2(3.2)));
		}
	}
	return c;
}
void fragment() {
	vec3 c;
	switch(role) {
		case 1: c=floor_panel(UV); break;
		case 2: c=diamond_binding(UV); break;
		case 3: c=hanging_bay(UV); break;
		case 4: c=cross_hitch(UV); break;
		case 5: c=terrace(UV); break;
		case 6: c=shuttle_band(UV); break;
		case 7: c=runner(UV); break;
		case 8: c=handrope(UV); break;
		case 9: c=loom_bay(UV); break;
		case 10: c=scarf_joint(UV); break;
		case 11: c=wound_yarn(UV); break;
		case 12: c=kite_sail(UV); break;
		case 13: c=slate_shelves(UV); break;
		default: c=saxifrage(UV); break;
	}
	COLOR=vec4(clamp(c,0.,1.),1.);
}
