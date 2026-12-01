shader_type canvas_item;
render_mode unshaded;

uniform int role = 1;
uniform bool second = false;
uniform vec2 extent = vec2(320.0);

const vec3 SAND = vec3(.79,.62,.44);
const vec3 CHALK = vec3(.90,.80,.62);
const vec3 SAGE = vec3(.48,.50,.30);
const vec3 OXIDE = vec3(.58,.28,.20);
const vec3 UMBER = vec3(.30,.18,.16);
const vec3 SHALE = vec3(.41,.21,.23);
const vec3 OAK = vec3(.50,.32,.23);
const vec3 BONE = vec3(.88,.77,.58);
const vec3 INK = vec3(.36,.18,.09);
const vec3 HONEY = vec3(.96,.62,.14);
const vec3 LAPIS = vec3(.15,.31,.64);
const vec3 BLUE = vec3(.35,.52,.86);
const vec3 TIP = vec3(.64,.77,.99);

float paint(float d) { return 1.0-smoothstep(-.45,.45,d); }
float band(float x, float center, float radius) { return paint(abs(x-center)-radius); }
float wrap(float x, float pitch) { return mod(x+pitch*.5,pitch)-pitch*.5; }
float bar(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 v=b-a;
	return paint(length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.))-radius);
}
float hash_id(vec2 id) { return fract(sin(dot(id,vec2(12.9898,78.233)))*4375.55); }
float wash(vec2 uv) {
	return .013*sin(TAU*(uv.x+uv.y))+.007*cos(TAU*(3.*uv.x-2.*uv.y))+.004*sin(TAU*(7.*uv.x+4.*uv.y));
}
vec3 blocks(vec2 uv, vec2 count, vec3 base, vec3 grout, float stagger) {
	vec2 cell=uv*count;
	cell.x+=mod(floor(cell.y),2.)*stagger;
	vec2 lip=min(fract(cell),1.-fract(cell))*extent/count;
	float gap=min(lip.x,lip.y);
	float value=hash_id(mod(floor(cell),count))-.5;
	vec3 pigment=base+.072*value+wash(uv);
	return mix(grout,pigment,smoothstep(.35,2.1,gap));
}
float shell(vec2 p, float radius) {
	vec2 q=p/radius;
	float r=length(q);
	float angle=mod(atan(q.y,q.x)+TAU,TAU)/TAU;
	// Archimedean whorl with septa confined to the open outer chamber.
	float spiral=abs(wrap(r-.39*angle,.39));
	float whorl=paint(spiral*radius-1.6);
	float outer_r=.66+.32*angle;
	float rib=wrap(angle+.055*(outer_r-r),1./15.)*TAU*max(1.,r*radius);
	float chambers=band(rib,0.,1.35)*smoothstep(outer_r-.30,outer_r-.24,r);
	float rim=band(r*radius,outer_r*radius,2.);
	return max(rim,max(whorl,chambers)*paint((r-outer_r)*radius));
}
float leaf(vec2 p, vec2 start, vec2 end, float breadth) {
	vec2 axis=end-start;
	vec2 dir=normalize(axis);
	vec2 d=p-start;
	float t=dot(d,dir)/length(axis);
	float width=breadth*max(0.,1.-abs(2.*clamp(t,0.,1.)-1.));
	return paint(max(abs(dot(d,vec2(-dir.y,dir.x)))-width,max(-t,t-1.)*length(axis)));
}
float fern(vec2 p) {
	float ink=bar(p,vec2(-18,34),vec2(13,-35),1.8);
	for(int i=0;i<6;i++) {
		float f=float(i)/6.;
		vec2 node=mix(vec2(-17,31),vec2(12,-30),f);
		float reach=1.-f*.67;
		ink=max(ink,leaf(p,node,node+vec2(-22,-21)*reach,5.6*reach));
		ink=max(ink,leaf(p,node,node+vec2(32,-10)*reach,6.1*reach));
	}
	return ink;
}
float insect(vec2 p) {
	vec2 q=vec2(abs(p.x),p.y);
	vec2 wing=q-vec2(25,-17);
	vec2 hind=q-vec2(21,3);
	float front=length(vec2(dot(wing,vec2(.93,-.37))/24.,dot(wing,vec2(.37,.93))/6.));
	float back=length(vec2(dot(hind,vec2(.98,.20))/20.,dot(hind,vec2(-.20,.98))/6.));
	float wings=max(paint((front-1.)*6.)*(.46+.54*band(front*6.,5.6,.9)),
		paint((back-1.)*6.)*(.46+.54*band(back*6.,5.6,.9)));
	float body=bar(p,vec2(0,-12),vec2(0,35),2.7);
	body=max(body,paint(length(p-vec2(0,-6))-5.5));
	return max(wings,max(body,paint(length(p-vec2(0,-16))-4.2)));
}
vec3 strata(vec2 uv, bool tilted) {
	float slope=tilted ? .18*sin(TAU*uv.x)+.025*sin(TAU*(uv.x*3.+uv.y)) : .031*sin(TAU*uv.x)+.017*cos(TAU*(2.*uv.x+uv.y));
	float h=fract(uv.y+slope);
	vec3 color=mix(OXIDE,SHALE,smoothstep(.06,.12,h));
	color=mix(color,vec3(.70,.40,.27),smoothstep(.23,.25,h));
	color=mix(color,vec3(.78,.49,.30),smoothstep(.43,.45,h));
	color=mix(color,vec3(.51,.28,.24),smoothstep(.49,.50,h));
	color=mix(color,vec3(.65,.34,.23),smoothstep(.66,.68,h));
	color=mix(color,OXIDE,smoothstep(.89,.92,h));
	return color+wash(uv);
}
vec3 timber(vec2 uv, vec2 count, vec3 color) {
	vec2 cell=uv*count;
	cell.x+=.5*mod(floor(cell.y),2.);
	float bow=sin(TAU*cell.x)*.075;
	float grain=fract(cell.y*3.+bow+.15*sin(TAU*(uv.x-uv.y)));
	vec3 body=blocks(uv,count,color,UMBER,.5);
	return mix(body,body*.85,1.-smoothstep(.018,.075,abs(grain-.50)));
}
vec3 petrified_wood(vec2 uv,vec2 p) {
	float drift=4.*sin(TAU*uv.x)+2.5*sin(TAU*(uv.x*2.+uv.y));
	float vein=wrap(p.y+drift,40.);
	vec3 wood=mix(vec3(.41,.25,.21),vec3(.62,.39,.27),.5+.5*cos(TAU*vein/40.));
	wood=mix(wood,UMBER,band(vein,-10.,1.7));
	wood=mix(wood,SAND,band(vein,-7.,1.0)*.62);
	vec2 knot=vec2(wrap(p.x-100.,320.)*.38,wrap(p.y-78.,160.)-drift);
	float eye=length(knot);
	wood=mix(wood,mix(OAK,SAND,.16),paint(eye-15.));
	wood=mix(wood,UMBER,max(band(eye,13.,1.4),band(eye,8.,1.2)));
	return mix(wood,OXIDE,paint(eye-4.))+wash(uv);
}
vec3 lower_floor(vec2 uv) {
	if (!second) {
		vec2 courses=uv+vec2(.014*sin(TAU*uv.y),.009*sin(TAU*uv.x));
		return blocks(courses,vec2(2,4),SAND,mix(OAK,SAND,.57),.48);
	}
	// Move halves of a diagonal flag repeat around a broad, quiet center.
	vec2 diagonal=vec2(uv.x+uv.y,uv.y-uv.x);
	vec3 stone=blocks(diagonal,vec2(2,2),mix(SAND,CHALK,.28),mix(SAND,OAK,.40),0.);
	vec2 corner=abs(fract(diagonal*2.)-.5);
	float chip=paint((.127-corner.x-corner.y)*-220.);
	return mix(stone,mix(SAND,OXIDE,.15),chip);
}
vec3 border(vec2 uv, vec2 p) {
	vec3 stone=blocks(uv,vec2(4,1),mix(SAND,CHALK,.62),OAK,0.);
	float edge=min(p.y,extent.y-p.y);
	stone=mix(stone,OXIDE,paint(edge-7.));
	if (!second) {
		float seam=abs(wrap(p.x,96.));
		float cuts=max(band(seam,10.,1.5),band(seam,18.,1.3))*paint(edge-20.);
		return mix(stone,UMBER,cuts);
	}
	vec2 q=vec2(wrap(p.x,96.),p.y-36.);
	float lozenge=abs(q.x)*.59+abs(q.y);
	return mix(mix(stone,OAK,paint(lozenge-15.)),OXIDE,paint(lozenge-11.));
}
vec3 ledge(vec2 uv, vec2 p) {
	vec3 face=blocks(uv,vec2(second ? 3. : 4.,1),second ? OXIDE : CHALK,OAK,0.);
	if (!second) {
		face=mix(face,SAND,step(42.,p.y));
		return mix(face,OAK,band(p.y,59.,2.2));
	}
	face=mix(face,SHALE,step(45.,p.y));
	float key=abs(wrap(p.x,128.))-(12.+6.*step(26.,p.y));
	return mix(face,CHALK,paint(max(key,max(10.-p.y,p.y-48.))));
}
vec3 upper_floor(vec2 uv, vec2 p) {
	if (!second) {
		vec3 face=blocks(uv,vec2(2,2),CHALK,mix(SAND,CHALK,.33),.5);
		return mix(face,mix(SAND,CHALK,.24),shell((p-extent*.50)*1.15,32.)*.8);
	}
	vec2 cell=fract(uv*2.);
	vec2 e=min(cell,1.-cell)*160.;
	float corner=e.x+e.y;
	vec3 face=blocks(uv,vec2(2),mix(BONE,SAND,.15),SAND,0.);
	face=mix(face,mix(SAND,OXIDE,.24),paint(corner-27.));
	return mix(face,mix(OXIDE,SAND,.42),band(corner,27.,1.2));
}
vec3 upper_edge(vec2 uv, vec2 p) {
	float edge=min(p.y,extent.y-p.y);
	vec3 c=blocks(uv,vec2(4,1),second ? OXIDE : SAND,OAK,0.);
	if (!second) {
		float chevron=abs(p.y-36.)+abs(wrap(p.x,48.))*.83;
		c=mix(c,CHALK,band(chevron,23.,3.));
	} else {
		c=mix(c,BONE,band(edge,14.,2.5));
		c=mix(c,BONE,band(wrap(p.x,96.),0.,11.)*paint(edge-13.));
	}
	return c;
}
vec3 ramp(vec2 uv, vec2 p) {
	if (!second) {
		vec3 c=timber(uv.yx,vec2(2,6),mix(OAK,SAND,.60));
		return mix(c,UMBER,band(abs(p.x-extent.x*.5),133.,2.2));
	}
	vec3 c=blocks(uv,vec2(3,4),mix(SAND,CHALK,.26),SAND,.5);
	float runner=band(abs(p.x-extent.x*.5),115.,7.);
	return mix(c,mix(OXIDE,SAND,.32),runner);
}
vec3 rail(vec2 uv, vec2 p) {
	float edge=min(p.y,extent.y-p.y);
	vec3 wood=timber(uv,vec2(2,2),OAK);
	if (!second) {
		float joint=abs(wrap(p.x-48.,96.));
		wood=mix(wood,UMBER,paint(joint-10.));
		wood=mix(wood,SAND,band(joint,4.,1.9));
		return mix(wood,CHALK,paint(length(vec2(joint,p.y-44.))-3.2));
	}
	vec3 stone=blocks(uv,vec2(3,1),CHALK,OAK,0.);
	stone=mix(stone,SAND,band(edge,16.,2.));
	return mix(stone,OXIDE,paint(edge-8.));
}
vec3 facade(vec2 uv, vec2 p) {
	vec3 stone=blocks(uv,vec2(4,6),mix(SAND,CHALK,.7),SAND,.5);
	if (!second) {
		vec2 q=vec2(wrap(p.x,192.),p.y-94.);
		float arch=length(vec2(q.x,min(q.y,0.)));
		stone=mix(stone,SAND,paint(arch-70.));
		float voussoir=band(wrap(atan(q.y,q.x),PI/7.)*arch,0.,1.5)*step(q.y,0.);
		stone=mix(stone,OAK,voussoir*band(arch,60.,10.));
		stone=mix(stone,mix(UMBER,OXIDE,.15),paint(arch-49.));
		return mix(stone,BONE,band(p.y,194.,8.));
	}
	vec2 q=vec2(wrap(p.x-96.,192.),p.y-109.);
	vec2 d=abs(q)-vec2(66,58);
	float frame=max(d.x,d.y);
	stone=mix(stone,OAK,paint(frame));
	stone=mix(stone,CHALK,paint(frame+4.));
	stone=mix(stone,mix(SAND,CHALK,.35),paint(frame+12.));
	return mix(stone,OXIDE,shell(q,37.));
}
vec3 amber(vec2 uv,vec2 p) {
	float layer=fract(uv.y+.18*sin(TAU*uv.x)+.11*sin(TAU*(uv.x-uv.y)));
	vec3 resin=mix(vec3(.84,.40,.095),HONEY,smoothstep(.06,.53,layer));
	resin=mix(resin,vec3(.99,.74,.27),.43*smoothstep(.69,.90,layer));
	vec2 q=p-extent*.50;
	float mark=second ? fern(q*.83) : insect(q*.78);
	return mix(resin+wash(uv),INK,mark*.91);
}
vec3 ivory(vec2 uv,vec2 p) {
	if (!second) {
		float line=abs(wrap(p.x+8.*sin(TAU*uv.y)+3.*cos(TAU*(uv.y+uv.x)),80.));
		vec3 c=mix(BONE,CHALK,smoothstep(8.,35.,line));
		return mix(c,mix(SAND,BONE,.28),band(line,4.,1.2));
	}
	vec2 q=p-extent*.5;
	float rings=length(q*vec2(.55,1.))+2.6*sin(TAU*(uv.x*2.+uv.y));
	vec3 c=mix(BONE,SAND,.12)+wash(uv);
	float growth=band(wrap(rings,15.),0.,1.05)*(1.-smoothstep(62.,79.,rings));
	c=mix(c,mix(OAK,BONE,.54),growth);
	vec2 cell=vec2(p.x+6.*mod(floor(p.y/11.),2.),p.y);
	vec2 pore=vec2(wrap(cell.x,13.),wrap(cell.y,11.))*vec2(.8,1.35);
	float core=(1.-smoothstep(26.,44.,rings))*paint(length(pore)-2.5);
	return mix(c,mix(OAK,SAND,.42),core);
}
vec3 banner(vec2 uv, vec2 p) {
	float edge=min(p.x,extent.x-p.x);
	vec3 cloth=second ? vec3(.64,.55,.37) : vec3(.57,.24,.18);
	vec3 thread=second ? UMBER : CHALK;
	vec2 q=p-extent*.5;
	float emblem=second ? fern(q*.68) : shell(q,52.);
	vec3 c=cloth+wash(uv);
	c=mix(c,thread,max(band(edge,13.,2.),band(edge,19.,1.)));
	return mix(c,thread,emblem);
}
vec3 scrub(vec2 p) {
	vec3 bed=mix(OXIDE,SAND,.52);
	vec2 q=vec2(wrap(p.x-80.,160.),wrap(p.y-92.,192.));
	for(int i=-3;i<=3;i++) {
		float t=float(i)/3.;
		vec2 tip=vec2(t*62.,-59.+t*t*42.);
		if (!second) {
			// A low pinwheel of stiff cycad blades on an earth-colored bed.
			vec2 stem=vec2(0,18);
			bed=mix(bed,SAGE*.82,bar(q,stem,tip,1.3));
			for(int j=1;j<=4;j++) {
				float along=float(j)/5.;
				vec2 node=mix(stem,tip,along);
				vec2 dir=normalize(tip-stem);
				vec2 blade=vec2(-dir.y,dir.x)*(10.-along*5.);
				vec2 reach=dir*(14.-along*4.);
				float blades=max(leaf(q,node,node+reach+blade,2.7),leaf(q,node,node+reach-blade,2.7));
				bed=mix(bed,mix(SAGE,CHALK,.15+.12*t),blades);
			}
		} else {
			vec2 joint=tip*.70;
			bed=mix(bed,OAK,bar(q,vec2(0,18),joint,1.7));
			bed=mix(bed,mix(SAND,HONEY,.32),leaf(q,joint,tip,4.5));
			bed=mix(bed,SAGE,leaf(q,joint*.58,joint+vec2(10.,0.),3.));
		}
	}
	return bed;
}
vec3 crystal_blade(vec3 base, vec2 p, vec2 root, vec2 tip, float breadth, float tint) {
	vec2 axis=tip-root;
	vec2 dir=normalize(axis);
	vec2 q=vec2(dot(p-root,vec2(-dir.y,dir.x)),dot(p-root,dir));
	float t=q.y/length(axis);
	float w=breadth*max(0.,min(1.,(1.-t)/.23));
	float mask=paint(max(abs(q.x)-w,max(-q.y,q.y-length(axis))));
	vec3 facet=mix(LAPIS,BLUE,smoothstep(-1.,1.,q.x+w*.18));
	facet=mix(facet,TIP,step(.79,t+.11*q.x/max(1.,w))*.86);
	return mix(base,facet*tint,mask);
}
vec3 minerals(vec2 uv,vec2 p) {
	vec3 rock=mix(strata(uv,false),SHALE,.63);
	vec2 q=vec2(wrap(p.x-extent.x*.5,extent.x),p.y);
	if (!second) {
		rock=crystal_blade(rock,q,vec2(-40,202),vec2(-83,82),24.,.82);
		rock=crystal_blade(rock,q,vec2(22,201),vec2(49,27),31.,1.0);
		rock=crystal_blade(rock,q,vec2(4,204),vec2(-20,75),25.,.91);
		rock=crystal_blade(rock,q,vec2(51,205),vec2(90,119),18.,.88);
	} else {
		for(int i=-3;i<=3;i++) {
			float t=float(i)/3.;
			vec2 root=vec2(t*34.,188.+5.*abs(t));
			vec2 tip=vec2(t*116.,66.+t*t*75.);
			rock=crystal_blade(rock,q,root,tip,17.+5.*(1.-abs(t)),.93-.10*abs(t));
		}
	}
	float seam=184.+7.*cos(TAU*uv.x*2.)+5.*sin(TAU*uv.x*4.);
	vec3 bank=mix(strata(uv,false),OXIDE,.55);
	return mix(rock,bank,paint(seam-p.y));
}
void fragment() {
	vec2 p=UV*extent;
	vec3 c;
	switch(role) {
		case 1: c=lower_floor(UV); break;
		case 2: c=border(UV,p); break;
		case 3: c=strata(UV,second); break;
		case 4: c=ledge(UV,p); break;
		case 5: c=upper_floor(UV,p); break;
		case 6: c=upper_edge(UV,p); break;
		case 7: c=ramp(UV,p); break;
		case 8: c=rail(UV,p); break;
		case 9: c=facade(UV,p); break;
		case 10: c=amber(UV,p); break;
		case 11: c=ivory(UV,p); break;
		case 12: c=second ? petrified_wood(UV,p) : timber(UV,vec2(1,4),OAK); break;
		case 13: c=banner(UV,p); break;
		case 14: c=scrub(p); break;
		default: c=minerals(UV,p); break;
	}
	COLOR=vec4(clamp(c,0.,1.),1.);
}
