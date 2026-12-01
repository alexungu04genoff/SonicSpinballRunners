shader_type canvas_item;
render_mode unshaded;

uniform int role = 1;
uniform bool second = false;
uniform vec2 extent = vec2(512.);

const vec3 SAND = vec3(.81, .64, .47);
const vec3 LIMESTONE = vec3(.89, .78, .62);
const vec3 IVORY = vec3(.93, .83, .67);
const vec3 OXIDE = vec3(.63, .30, .21);
const vec3 SHALE = vec3(.41, .23, .25);
const vec3 EARTH = vec3(.36, .22, .17);
const vec3 WOOD = vec3(.49, .31, .22);
const vec3 GOLD = vec3(.99, .70, .225);
const vec3 INCLUSION = vec3(.33, .16, .075);
const vec3 SAGE = vec3(.41, .44, .25);

float mask(float distance_to_edge) { return 1. - smoothstep(-.55, .55, distance_to_edge); }
float stroke(float value, float center, float width) { return mask(abs(value - center) - width); }
float wrap(float t, float pitch) { return mod(t + pitch * .5, pitch) - pitch * .5; }
float seed(vec2 id) { return fract(sin(dot(id, vec2(12.9898, 78.233))) * 4375.55); }
float wash(vec2 uv) {
	return .011 * cos(TAU * (uv.x + uv.y)) + .007 * sin(TAU * (3. * uv.x - 2. * uv.y));
}
float line(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 v = b - a;
	return mask(length(p - a - v * clamp(dot(p - a, v) / dot(v, v), 0., 1.)) - radius);
}
float blade(vec2 p, vec2 a, vec2 b, float breadth) {
	vec2 axis = b - a;
	vec2 dir = normalize(axis);
	float along = dot(p - a, dir) / length(axis);
	float taper = max(0., min(along / .34, (1. - along) / .66));
	float across = abs(dot(p - a, vec2(-dir.y, dir.x)));
	return mask(max(across - breadth * taper, max(-along, along - 1.) * length(axis)));
}
float chamfer(vec2 p, vec2 half_size, float cut) {
	vec2 d = abs(p) - half_size;
	return max(max(d.x, d.y), (d.x + d.y + cut) * .7071);
}
vec3 flags(vec2 uv, vec2 count, float stagger, vec3 base, vec3 joint) {
	vec2 grid = uv * count;
	grid.x += mod(floor(grid.y), 2.) * stagger;
	vec2 id = mod(floor(grid), count);
	vec2 half_size = .5 * extent / count;
	vec2 local = (fract(grid) - .5) * 2. * half_size;
	float variation = seed(id);
	float edge = chamfer(local, half_size - 1.15, 2. + variation * 3.);
	vec3 stone = base + (variation - .5) * .066 + wash(uv);
	// Sparse mineral traces break up the stone faces without roughening the lane.
	float vein = (local.y - 11. * sin(local.x * .022 + 6. * variation)) * .8 - 7.;
	float fleck = stroke(vein, 0., .9) * mask(abs(local.x + half_size.x * .23) - half_size.x * .23);
	stone = mix(stone, LIMESTONE, .16 * fleck * variation);
	return mix(joint, stone, mask(edge));
}
vec3 lower_floor(vec2 uv) {
	vec2 coursing = uv + vec2(.011 * sin(TAU * uv.y), .009 * sin(TAU * (uv.x + uv.y)));
	return flags(coursing, vec2(2, 4), .48, SAND, mix(SAND, WOOD, .44));
}
vec3 curb(vec2 uv, vec2 p) {
	float rim = min(p.y, extent.y - p.y);
	vec3 c = flags(uv, vec2(4, 1), 0., LIMESTONE, SAND);
	c = mix(c, OXIDE, mask(rim - 9.));
	c = mix(c, EARTH, stroke(rim, 10.5, 1.));
	vec2 q = vec2(wrap(p.x - 64., 128.), p.y - 48.);
	float diamond = abs(q.x) * .64 + abs(q.y);
	c = mix(c, mix(OXIDE, EARTH, .25), mask(diamond - 20.));
	c = mix(c, OXIDE + wash(uv), mask(diamond - 15.));
	return mix(c, mix(OXIDE, SAND, .5), mask(diamond - 5.2));
}
vec3 folded_rock(vec2 uv) {
	float fold = .15 * sin(TAU * uv.x) + .043 * sin(TAU * (2. * uv.x + uv.y)) + .022 * cos(TAU * (3. * uv.x - uv.y));
	float h = fract(uv.y + fold);
	vec3 c = mix(OXIDE, SHALE, smoothstep(.042, .068, h));
	c = mix(c, vec3(.64,.36,.28), smoothstep(.21,.23,h));
	c = mix(c, vec3(.76,.46,.30), smoothstep(.34,.36,h));
	c = mix(c, vec3(.58,.30,.23), smoothstep(.49,.50,h));
	c = mix(c, vec3(.67,.37,.27), smoothstep(.69,.71,h));
	c = mix(c, OXIDE, smoothstep(.90,.96,h));
	float ochre = stroke(h * 256., 111. + 2. * sin(TAU * uv.x), 1.7);
	float lenses = smoothstep(-.45, .45, cos(TAU * (uv.x * 2. + .17)));
	return mix(c, mix(SAND, OXIDE, .35), ochre * lenses) + wash(uv);
}
vec3 keyed_cap(vec2 uv, vec2 p) {
	vec3 c = flags(uv, vec2(4,1), 0., OXIDE, mix(OXIDE, EARTH, .6));
	c = mix(c, SHALE + wash(uv), mask(63. - p.y));
	c = mix(c, mix(SHALE, OXIDE, .5), stroke(p.y, 81., 3.));
	vec2 q = vec2(wrap(p.x, 128.), p.y - 38.);
	float key = min(chamfer(q + vec2(0,8), vec2(15,20), 3.), chamfer(q - vec2(0,13), vec2(22,11), 4.));
	c = mix(c, EARTH, mask(key - 1.8));
	return mix(c, LIMESTONE + wash(uv), mask(key));
}
vec3 upper_floor(vec2 uv) {
	vec2 cell = fract(uv * 2.);
	vec2 edge = min(cell, 1. - cell) * extent * .5;
	float corner = edge.x + edge.y;
	vec3 c = flags(uv, vec2(2.), 0., mix(LIMESTONE, IVORY, .3), SAND);
	c = mix(c, mix(SAND, WOOD, .4), mask(corner - 39.));
	c = mix(c, mix(SAND, OXIDE, .40) + wash(uv), mask(corner - 36.5));
	return mix(c, mix(SAND, OXIDE, .28), stroke(corner, 31., 1.));
}
vec3 upper_border(vec2 uv, vec2 p) {
	vec3 c = flags(uv, vec2(4,1), 0., OXIDE, mix(OXIDE, EARTH, .58));
	float rim = min(p.y, extent.y - p.y);
	c = mix(c, EARTH, stroke(rim, 20., 4.));
	c = mix(c, IVORY, stroke(rim, 19., 2.3));
	vec2 q = vec2(wrap(p.x, 128.), rim - 7.);
	c = mix(c, LIMESTONE, mask(chamfer(q, vec2(12.,13.),3.)));
	return mix(c, mix(OXIDE, SAND, .4), stroke(rim, 5., 1.3));
}
vec3 ramp(vec2 uv, vec2 p) {
	vec3 c = flags(uv, vec2(3,4), .5, mix(SAND, LIMESTONE, .37), SAND * .94);
	float lane = abs(p.x - extent.x * .5);
	float runner = abs(lane - 182.);
	c = mix(c, mix(SAND, EARTH, .50), mask(runner - 12.));
	c = mix(c, mix(OXIDE, SAND, .25) + wash(uv), mask(runner - 10.));
	float splice = stroke(wrap(p.y - 50., 256.), 0., 1.6) * mask(runner - 10.);
	return mix(c, mix(OXIDE, EARTH, .18), splice);
}
vec3 cut_wood(vec2 uv, vec2 count) {
	vec3 base = flags(uv, count, .5, WOOD, mix(EARTH, WOOD, .27));
	vec2 grid = uv * count;
	grid.x += mod(floor(grid.y), 2.) * .5;
	float k = seed(mod(floor(grid), count));
	vec2 face = fract(grid);
	float knot = length((face - vec2(.33 + .25*k,.45)) * vec2(3.2,1.));
	float bend = .035*sin(TAU*face.x) + .10*exp(-knot*knot*17.);
	float grain = abs(wrap(face.y + bend + k*.12, .23));
	float linework = (1.-smoothstep(.006,.026,grain)) * smoothstep(.06,.22,face.x) * (1.-smoothstep(.76,.98,face.x));
	base = mix(base, mix(EARTH,WOOD,.2), linework*.54);
	float eye = (1.-smoothstep(.009,.028,abs(knot-.08))) * step(.56,k);
	return mix(base, EARTH, eye*.66);
}
vec3 rail(vec2 uv, vec2 p) {
	vec3 c = cut_wood(uv,vec2(2,2));
	vec2 q = vec2(wrap(p.x-64.,128.),p.y-56.);
	c = mix(c, EARTH, mask(abs(q.x)-13.5));
	for(int i=-1;i<=1;i++) {
		float binding = q.x - float(i)*6. - q.y*.055;
		c = mix(c, mix(WOOD,SAND,.39), stroke(binding,0.,1.4)*mask(abs(q.x)-12.));
	}
	c = mix(c, EARTH, mask(length(q)-7.));
	c = mix(c, LIMESTONE, mask(length(q)-4.9));
	return mix(c, SAND, line(q,vec2(-1,1.5),vec2(1,-1.5),.65));
}
vec3 arcade(vec2 uv, vec2 p) {
	vec3 c = flags(uv,vec2(6,8),.5,LIMESTONE,SAND*.91);
	// A tile ends in the middle of a pier. Both arched openings are complete.
	vec2 q = vec2(wrap(p.x-128.,256.),p.y-122.);
	float arch = length(vec2(q.x,min(q.y,0.)));
	float bay = max(arch-66.,p.y-242.);
	c = mix(c, mix(SAND,WOOD,.33), mask(arch-97.));
	c = mix(c, SAND + wash(uv), mask(arch-92.));
	float wedge = wrap(atan(q.y,q.x)+PI*.5,PI/9.) * arch;
	c = mix(c, WOOD, stroke(wedge,0.,1.5)*stroke(arch,80.,12.)*step(q.y,0.));
	c = mix(c, mix(LIMESTONE,IVORY,.45), stroke(arch,70.,3.));
	c = mix(c, mix(EARTH,SHALE,.41), mask(bay));
	float back = mask(max(arch-49.,p.y-230.));
	c = mix(c, mix(OXIDE,EARTH,.58)+wash(uv), back);
	c = mix(c, SAND, mask(chamfer(vec2(abs(q.x)-83.,q.y-3.),vec2(18,5),2.)));
	c = mix(c, IVORY, stroke(p.y,246.,4.5));
	return mix(c, mix(SAND,WOOD,.20), stroke(p.y,254.,2.));
}

float fern(vec2 p) {
	float ink = line(p,vec2(-34,66),vec2(28,-73),3.);
	for(int i=0;i<8;i++) {
		float t=float(i)/8.;
		vec2 node=mix(vec2(-32,62),vec2(28,-69),t);
		float scale=(1.-.7*t)*(.86+.14*sin(PI*t));
		ink=max(ink,blade(p,node,node+vec2(-40,-39)*scale,8.*scale));
		ink=max(ink,blade(p,node,node+vec2(51,-19)*scale,9.*scale));
	}
	return max(ink,blade(p,vec2(22,-60),vec2(31,-86),4.));
}
float dragonfly(vec2 p) {
	vec2 q=vec2(abs(p.x),p.y);
	vec2 d=q-vec2(48,-23);
	vec2 e=q-vec2(42,8);
	vec2 front=vec2(dot(d,vec2(.94,-.34)),dot(d,vec2(.34,.94)));
	vec2 rear=vec2(dot(e,vec2(.98,.20)),dot(e,vec2(-.20,.98)));
	float f=length(front/vec2(47.,11.3));
	float r=length(rear/vec2(40.,12.));
	float wings=max(mask((f-1.)*11.)*(.25+.75*stroke(f*11.,10.4,1.2)),
		mask((r-1.)*12.)*(.28+.72*stroke(r*12.,11.3,1.2)));
	float veins=max(mask((f-.91)*11.)*stroke(front.y,.07*front.x,1.1),
		mask((r-.91)*12.)*stroke(rear.y,-.06*rear.x,1.1));
	float abdomen=blade(p,vec2(0,-8),vec2(0,76),5.);
	abdomen *= 1.-.31*stroke(wrap(p.y,10.),0.,1.)*step(14.,p.y);
	float thorax=mask(length((p-vec2(0,-8))*vec2(1.,.72))-8.);
	float eye=mask(length(q-vec2(3.8,-25.))-4.9);
	return max(max(wings,veins*.74),max(max(thorax,eye),abdomen));
}
vec3 amber(vec2 uv, vec2 p) {
	float flow=uv.y+.14*sin(TAU*uv.x)+.055*sin(TAU*(uv.x-uv.y));
	float resin=.5+.5*cos(TAU*flow);
	vec3 c=mix(vec3(.86,.43,.09),GOLD,smoothstep(.03,.93,resin));
	float ribbon=abs(wrap(flow+.018*sin(TAU*uv.x*2.),1.));
	c=mix(c,vec3(1.,.80,.36),.37*(1.-smoothstep(.009,.034,abs(ribbon-.28))));
	vec2 q=(p-extent*.5)*.81;
	q=vec2(.98*q.x+.20*q.y,-.20*q.x+.98*q.y);
	float mark=second ? fern(q*.89) : dragonfly(q);
	return mix(c+wash(uv),INCLUSION,mark*.94);
}
vec3 bone(vec2 uv) {
	vec2 q=(uv-.5)*vec2(256.,290.);
	float rings=length(q*vec2(.85,1.17))+2.7*sin(TAU*(uv.x+2.*uv.y));
	float ring=stroke(wrap(rings,12.),0.,.75)*(1.-smoothstep(80.,101.,rings));
	vec3 c=mix(IVORY,SAND,.23)+wash(uv);
	c=mix(c,mix(SAND,WOOD,.19),ring*.76);
	// Variable pore size and spacing describe the cancellous core in cross section.
	vec2 grid=q/14.;
	grid.x+=.5*mod(floor(grid.y),2.);
	vec2 cell=floor(grid);
	vec2 local=(fract(grid)-.5)*14.;
	local-=(vec2(seed(cell),seed(cell+vec2(7,3)))-.5)*4.;
	float pore=length(local*vec2(.83,1.23))-(2.4+seed(cell+vec2(1,9))*2.5);
	float core=1.-smoothstep(30.,54.,rings);
	c=mix(c,mix(SAND,WOOD,.29),mask(pore-.75)*core);
	return mix(c,mix(SAND,EARTH,.35),mask(pore+1.15)*core);
}
float ammonite(vec2 p) {
	float r=length(p);
	float a=mod(atan(p.y,p.x)+TAU,TAU)/TAU;
	float outer=46.+21.*a;
	float edge=stroke(r,outer,2.4);
	float spiral=stroke(wrap(r-21.*a,21.),0.,1.8);
	float septa=stroke(wrap(a+.0009*(outer-r),1./18.)*TAU*max(1.,r),0.,1.55);
	float ribs=septa*smoothstep(outer-22.,outer-14.,r);
	return max(edge,max(spiral,ribs)*mask(r-outer));
}
vec3 banner(vec2 uv,vec2 p) {
	float edge=min(p.x,extent.x-p.x);
	vec3 cloth=vec3(.57,.245,.19)+wash(uv);
	cloth=mix(cloth,mix(IVORY,SAND,.36),max(stroke(edge,14.,2.),stroke(edge,21.,.95)));
	vec2 q=p-vec2(128,147);
	cloth=mix(cloth,IVORY,ammonite(q));
	float hem=max(stroke(p.y,279.,1.6),stroke(p.y,286.,1.));
	return mix(cloth,mix(SAND,OXIDE,.28),hem*smoothstep(24.,38.,edge));
}
vec3 cycad(vec2 uv,vec2 p) {
	vec3 c=mix(OXIDE,SAND,.57)+wash(uv);
	vec2 root=vec2(256,209);
	for(int i=-3;i<=3;i++) {
		float t=float(i)/3.;
		vec2 tip=root+vec2(t*166.,-154.+t*t*88.);
		vec2 dir=normalize(tip-root);
		vec2 across=vec2(-dir.y,dir.x);
		c=mix(c,SAGE*.72,line(p,root,tip,2.3));
		for(int j=1;j<=7;j++) {
			float f=float(j)/8.;
			vec2 node=mix(root,tip,f);
			float spread=24.*sin(PI*(f*.90+.06));
			vec2 reach=dir*(27.-8.*f);
			float left=blade(p,node,node+reach+across*spread,5.6-2.*f);
			float right=blade(p,node,node+reach-across*spread,5.6-2.*f);
			c=mix(c,SAGE+vec3(.023*t),left);
			c=mix(c,mix(SAGE,LIMESTONE,.28+.06*t),right);
		}
	}
	return mix(c,WOOD,mask(length((p-root)*vec2(.70,1.45))-8.));
}
vec3 prism(vec3 c,vec2 p,vec2 base,vec2 tip,float breadth,float tint) {
	vec2 axis=tip-base;
	vec2 dir=normalize(axis);
	vec2 q=vec2(dot(p-base,vec2(-dir.y,dir.x)),dot(p-base,dir));
	float t=q.y/length(axis);
	float width=breadth*clamp((1.-t)/.23,0.,1.);
	float silhouette=mask(max(abs(q.x)-width,max(-q.y,q.y-length(axis))));
	vec3 face=mix(vec3(.13,.27,.54),vec3(.27,.44,.77),smoothstep(-.8,.8,q.x+width*.29));
	face=mix(face,vec3(.36,.53,.86),smoothstep(-.8,.8,q.x-width*.60));
	float apex=t+.095*q.x/max(1.,width);
	face=mix(face,vec3(.62,.75,.98),.82*smoothstep(.821,.829,apex));
	float cleave=stroke(q.x+width*.29,2.8,1.1)*smoothstep(.30,.44,t)*(1.-smoothstep(.63,.78,t));
	face=mix(face,vec3(.57,.68,.94),.44*cleave);
	return mix(c,face*tint,silhouette);
}
vec3 sapphire(vec2 uv,vec2 p) {
	vec3 c=mix(folded_rock(uv),SHALE,.60);
	vec2 q=p-vec2(256,0);
	c=prism(c,q,vec2(-67,296),vec2(-147,110),38.,.85);
	c=prism(c,q,vec2(33,299),vec2(77,23),46.,1.);
	c=prism(c,q,vec2(-9,305),vec2(-46,104),36.,.95);
	c=prism(c,q,vec2(73,302),vec2(138,158),28.,.90);
	float lip=266.+9.*cos(TAU*2.*uv.x)+6.*sin(TAU*4.*uv.x);
	return mix(c,mix(folded_rock(uv),OXIDE,.5),mask(lip-p.y));
}
void fragment() {
	vec2 p=UV*extent;
	vec3 c;
	switch(role) {
		case 1: c=lower_floor(UV); break;
		case 2: c=curb(UV,p); break;
		case 3: c=folded_rock(UV); break;
		case 4: c=keyed_cap(UV,p); break;
		case 5: c=upper_floor(UV); break;
		case 6: c=upper_border(UV,p); break;
		case 7: c=ramp(UV,p); break;
		case 8: c=rail(UV,p); break;
		case 9: c=arcade(UV,p); break;
		case 10: c=amber(UV,p); break;
		case 11: c=bone(UV); break;
		case 12: c=cut_wood(UV,vec2(2,4)); break;
		case 13: c=banner(UV,p); break;
		case 14: c=cycad(UV,p); break;
		default: c=sapphire(UV,p); break;
	}
	COLOR=vec4(clamp(c,0.,1.),1.);
}
