shader_type canvas_item;
render_mode unshaded;
uniform int role = 1;
uniform bool second = false;
uniform vec2 tile_size = vec2(320.0);

// Pigments shared by the two proposals for each role.
const vec3 SAGE = vec3(0.6745, 0.7098, 0.5961);
const vec3 CERAMIC = vec3(0.5098, 0.6078, 0.4941);
const vec3 CELADON = vec3(0.7490, 0.8078, 0.6902);
const vec3 JADE = vec3(0.1882, 0.4235, 0.3490);
const vec3 PATINA = vec3(0.3373, 0.5490, 0.4549);
const vec3 PINE = vec3(0.1490, 0.3020, 0.2706);
const vec3 LEAF = vec3(0.3294, 0.5216, 0.3216);
const vec3 LEAF_LIGHT = vec3(0.5373, 0.6471, 0.3529);
const vec3 LIMESTONE = vec3(0.8667, 0.8118, 0.6941);
const vec3 IVORY = vec3(0.9294, 0.8667, 0.7490);
const vec3 SAND = vec3(0.7725, 0.6784, 0.5451);
const vec3 GROUT = vec3(0.5647, 0.5843, 0.4902);
const vec3 COPPER = vec3(0.7216, 0.4627, 0.2980);
const vec3 BRONZE = vec3(0.5059, 0.3137, 0.2392);
const vec3 GOLD = vec3(0.8588, 0.6549, 0.4196);
const vec3 AMBER = vec3(0.9412, 0.7373, 0.3216);
const vec3 PLUM = vec3(0.3255, 0.2000, 0.2510);
const vec3 BARK = vec3(0.5020, 0.2941, 0.2667);
const vec3 CORAL = vec3(0.9137, 0.4863, 0.3490);
const vec3 WATER = vec3(0.3765, 0.7412, 0.7059);
const vec3 INK = vec3(0.2039, 0.2941, 0.3020);

float paint(float distance_to_edge) { return 1.0 - smoothstep(-0.45, 0.45, distance_to_edge); }
float strip(float x, float center, float radius) { return paint(abs(x-center)-radius); }
float wrap(float t, float pitch) { return mod(t+pitch*0.5,pitch)-pitch*0.5; }
float line(vec2 p, vec2 a, vec2 b, float width) {
	vec2 ab=b-a;
	return paint(length(p-a-ab*clamp(dot(p-a,ab)/dot(ab,ab),0.0,1.0))-width);
}
float disk(vec2 p, float radius) { return paint(length(p)-radius); }
float rim(vec2 p, float radius, float width) { return strip(length(p),radius,width); }
float box(vec2 p, vec2 half_size, float cut) {
	vec2 d=abs(p)-half_size;
	return paint(max(max(d.x,d.y), (d.x+d.y+cut)*0.7071));
}
float seed(vec2 id) { return fract(sin(dot(id,vec2(12.9898,78.233)))*4375.55); }
vec3 stone(vec3 pigment, vec2 uv) {
	float wash=sin(TAU*(uv.x+uv.y))*0.012+cos(TAU*(uv.x*3.0-uv.y*2.0))*0.009;
	return pigment+vec3(wash,wash,wash*0.6);
}
vec3 blockwork(vec2 p, vec2 extent, vec2 count, vec3 base, vec3 joint) {
	vec2 size=extent/count;
	float row=floor(p.y/size.y);
	p.x+=mod(row,2.0)*size.x*0.5;
	vec2 id=mod(floor(p/size), count);
	vec2 edge=min(mod(p,size),size-mod(p,size));
	float gap=min(edge.x,edge.y);
	vec3 pigment=stone(base+(seed(id)-0.5)*0.034,p/extent);
	return mix(joint,pigment,smoothstep(0.65,1.85,gap));
}
// Botanical faces use a pointed blade with a broad shoulder and two flat planes.
vec3 blade(vec3 under, vec2 p, vec2 root, vec2 tip, float breadth, vec3 dark, vec3 light, bool vein) {
	vec2 axis=tip-root;
	float span=length(axis);
	vec2 along=axis/span;
	vec2 local=vec2(dot(p-root,along),dot(p-root,vec2(-along.y,along.x)));
	float f=local.x/span;
	float width=breadth*max(0.0,min(min(f/0.30,(1.0-f)/0.70),1.0));
	float mask=paint(max(abs(local.y)-width, max(-local.x,local.x-span)));
	vec3 face=mix(dark,light,smoothstep(-0.5,0.5,local.y+0.07*width));
	if (vein) face=mix(face,mix(light,IVORY,0.22),strip(local.y,0.0,0.85)*smoothstep(0.0,0.13,f)*(1.0-smoothstep(0.70,0.92,f)));
	return mix(under,face,mask);
}

vec3 lower_floor(vec2 p) {
	if (!second) {
		vec3 c=blockwork(p,tile_size,vec2(2,4),SAGE,GROUT);
		vec2 q=vec2(wrap(p.x-160.0,320.0),wrap(p.y-160.0,320.0));
		float arc=rim(q,117.0,1.3)*step(0.38,abs(q.x)/117.0)*step(0.31,abs(q.y)/117.0);
		c=mix(c,mix(SAGE,COPPER,0.55),arc);
		for(int i=0;i<2;i++){
			vec2 seal=q-vec2(i==0 ? 93.0 : -93.0,i==0 ? 71.0 : -71.0);
			c=mix(c,BRONZE,disk(seal,3.8));
			c=mix(c,GOLD,disk(seal,2.0));
		}
		return c;
	}
	// Three courses of wedge stones turn around each off-center fan foot.
	vec2 q=vec2(wrap(p.x+80.0*mod(floor(p.y/160.0),2.0),320.0),mod(p.y,160.0)+70.0);
	float r=length(q);
	float row=floor(r/56.0);
	float angle=atan(q.x,q.y);
	float angular_gap=abs(wrap(angle+mod(row,2.0)*0.19,0.38))*r;
	float gap=min(abs(wrap(r,56.0)),angular_gap);
	gap=min(gap,min(abs(abs(q.x)-160.0),min(mod(p.y,160.0),160.0-mod(p.y,160.0))));
	float id=seed(vec2(floor((angle+mod(row,2.0)*0.19)/0.38),row));
	vec3 c=stone(mix(SAGE,CELADON,0.22+0.52*id),p/tile_size);
	return mix(GROUT,c,smoothstep(0.65,2.3,gap));
}

vec3 curb(vec2 p) {
	if (!second) {
		vec3 c=mix(BRONZE,COPPER,strip(p.y,35.0,28.0));
		c=mix(c,GOLD,max(strip(p.y,8.0,2.2),strip(p.y,62.0,2.2)));
		float x=abs(wrap(p.x,96.0));
		float h=x<2.8 ? 25.0 : (abs(x-48.0)<2.2 ? 18.0 : 11.0);
		float marks=strip(wrap(p.x,12.0),0.0,x<2.8 ? 2.2 : 1.3)*step(15.0,p.y)*step(p.y,15.0+h);
		c=mix(c,BRONZE*0.77,marks);
		return mix(c,GOLD,box(vec2(wrap(p.x,96.0),p.y-51.0),vec2(3.0),3.0));
	}
	vec3 c=mix(PINE,CERAMIC,strip(p.y,36.0,31.0));
	c=mix(c,JADE,strip(p.y,37.0,16.0));
	c=mix(c,WATER,strip(p.y,37.0,9.0));
	c=mix(c,mix(WATER,IVORY,0.6),strip(p.y,34.0+2.0*sin(p.x*TAU/96.0),1.0));
	float x=wrap(p.x,96.0);
	c=mix(c,BRONZE,box(vec2(x,p.y-36.0),vec2(7.5,27.0),3.0));
	return mix(c,COPPER,box(vec2(x,p.y-36.0),vec2(4.5,24.0),2.0));
}

float numeral(vec2 p, int hour) {
	// IX, X, XI and XII share the same stroke weight on the wall's hour stones.
	float xpos=hour==0 ? 4.0 : (hour==1 ? 0.0 : (hour==2 ? -4.5 : -8.0));
	vec2 x=p-vec2(xpos,0);
	float n=max(line(x,vec2(-6,-11),vec2(6,11),1.6),line(x,vec2(6,-11),vec2(-6,11),1.6));
	n=max(n,strip(abs(x.y),11.0,0.9)*strip(abs(x.x),6.0,2.8));
	for(int i=0;i<2;i++){
		if ((hour==0 && i==0) || hour>i+1) {
			float at=hour==0 ? -9.0 : xpos+13.0+float(i)*7.0;
			n=max(n,strip(p.x,at,1.4)*strip(p.y,0.0,11.0));
			n=max(n,strip(p.x,at,3.0)*strip(abs(p.y),11.0,1.0));
		}
	}
	return n;
}
vec3 wall(vec2 p) {
	vec3 c=blockwork(p,tile_size,vec2(4,4),LIMESTONE,SAND);
	if (!second) {
		float x=wrap(p.x-54.0,108.0);
		c=mix(c,SAND,strip(p.y,113.0,2.0));
		c=mix(c,BRONZE,box(vec2(x,p.y-66.0),vec2(32,32),10.0));
		c=mix(c,GOLD,box(vec2(x,p.y-66.0),vec2(30,30),9.0));
		c=mix(c,mix(SAND,LIMESTONE,0.55),box(vec2(x,p.y-66.0),vec2(27,27),8.0));
		c=mix(c,BRONZE*0.85,numeral(vec2(x,p.y-66.0),int(floor(p.x/108.0))));
		return mix(c,PATINA,strip(p.y,139.0,5.0));
	}
	vec2 arch=vec2(wrap(p.x-108.0,216.0),min(0.0,p.y-111.0));
	float depth=length(arch);
	c=mix(c,SAND,paint(depth-78.0));
	float angle=atan(arch.y,arch.x);
	if (p.y<111.0) c=mix(c,LIMESTONE,rim(arch,68.0,9.0)*(1.0-paint(abs(sin(angle*9.0))*68.0-1.6)));
	c=mix(c,PINE,paint(depth-58.0));
	c=mix(c,mix(JADE,PINE,0.50),paint(depth-52.0));
	c=mix(c,PATINA,strip(abs(arch.x),40.0,1.7)*step(95.0,p.y));
	c=mix(c,WATER,strip(p.y,143.0,4.0)*paint(depth-54.0));
	return mix(c,mix(IVORY,SAND,0.5),strip(p.y,14.0,4.0));
}

vec3 cap(vec2 p) {
	if (!second) {
		vec3 c=mix(BRONZE,COPPER,strip(p.y,34.0,31.0));
		c=mix(c,GOLD,strip(p.y,17.0,4.0));
		c=mix(c,PATINA,strip(p.y,54.0,7.0));
		c=mix(c,BRONZE,strip(wrap(p.x,128.0),0.0,2.0));
		return mix(c,GOLD,disk(vec2(wrap(p.x-8.0,128.0),p.y-34.0),2.5));
	}
	float x=wrap(p.x-48.0,96.0);
	vec3 c=blockwork(p+vec2(48,0),tile_size,vec2(4,1),IVORY,SAND);
	float join=abs(wrap(p.x-48.0,96.0));
	c=mix(c,SAND,strip(join,0.0,1.5));
	float narrow=4.0+max(0.0,(16.0-abs(x))*0.42);
	c=mix(c,BRONZE,box(vec2(x,p.y-34.0),vec2(24,18),4.0)*paint(abs(p.y-34.0)-(16.0-narrow+4.0)));
	c=mix(c,COPPER,paint(abs(p.y-34.0)-(6.0+0.40*abs(x)))*strip(x,0.0,21.0));
	return mix(c,mix(SAND,IVORY,0.28),strip(p.y,61.0,3.0));
}

vec3 terrace(vec2 p) {
	if (!second) {
		vec3 c=blockwork(p,tile_size,vec2(2,2),mix(SAGE,CELADON,0.55),GROUT);
		vec2 q=mod(p,160.0);
		if (mod(floor(p.x/160.0)+floor(p.y/160.0),2.0)<0.5) {
			c=blade(c,q,vec2(49,109),vec2(106,45),18.0,mix(CERAMIC,SAGE,0.30),CERAMIC,false);
			c=mix(c,mix(COPPER,SAGE,0.5),line(q,vec2(44,118),vec2(91,64),1.15));
		}
		return c;
	}
	vec2 grid=mod(p+80.0,160.0)-80.0;
	float corner=abs(grid.x)+abs(grid.y);
	vec3 c=stone(mix(LIMESTONE,IVORY,0.28+0.10*sin(TAU*p.x/320.0)),p/tile_size);
	c=mix(c,GROUT,strip(max(abs(grid.x),abs(grid.y)),80.0,1.7));
	c=mix(c,BRONZE,paint(135.0-corner));
	c=mix(c,PATINA,paint(137.5-corner));
	return c;
}

vec3 border(vec2 p) {
	if (!second) {
		vec3 c=mix(JADE,PINE,strip(p.y,35.0,24.0));
		c=mix(c,GOLD,max(strip(p.y,8.0,2.2),strip(p.y,62.0,2.2)));
		vec2 q=vec2(mod(p.x,96.0),p.y);
		c=mix(c,COPPER,line(q,vec2(0,47),vec2(96,47),2.4));
		c=blade(c,q,vec2(12,47),vec2(76,19),10.5,COPPER,GOLD,false);
		return mix(c,BRONZE,line(q,vec2(12,47),vec2(57,28),1.1));
	}
	float slope=0.28*(p.y-36.0);
	float cell=mod(p.x-slope,96.0);
	float inner_joint=48.0-2.0*slope;
	vec3 c=mix(CERAMIC,CELADON,step(inner_joint,cell));
	float spoke=min(abs(cell-inner_joint),min(cell,96.0-cell));
	c=mix(c,BRONZE,paint(spoke-3.1));
	c=mix(c,COPPER,paint(spoke-1.6));
	c=mix(c,JADE,strip(p.y,59.0,7.8));
	return mix(c,GOLD,max(strip(p.y,8.0,1.6),strip(p.y,49.0,1.8)));
}

vec3 ramp(vec2 p) {
	float across=p.y-112.0;
	if (!second) {
		vec3 c=blockwork(p,tile_size,vec2(2,2),CERAMIC,mix(CERAMIC,PINE,0.4));
		c=mix(c,JADE,strip(abs(across),86.0,8.8));
		c=mix(c,COPPER,strip(abs(across),86.0,3.6));
		c=mix(c,GOLD,strip(abs(across),86.0,1.1));
		return mix(c,JADE,strip(abs(across),106.0,3.0));
	}
	float station=p.x-0.0029*across*across;
	float slab=floor(station/64.0);
	float seam=abs(wrap(station,64.0));
	vec3 c=stone(mix(SAGE,CELADON,0.26+0.50*mod(slab,5.0)/4.0),p/tile_size);
	c=mix(c,mix(PATINA,SAGE,0.25),strip(across,0.0,1.3));
	c=mix(c,mix(JADE,GROUT,0.6),paint(seam-2.2));
	return mix(c,COPPER,strip(abs(across),105.0,2.7));
}

vec3 guard(vec2 p) {
	if (!second) {
		vec2 q=vec2(mod(p.x,128.0),p.y);
		vec3 c=mix(PINE,JADE,strip(p.y,35.0,25.0));
		float t=clamp(q.x/128.0,0.0,1.0);
		float leaf_arc=sin(PI*t);
		float axis=mix(59.0,12.0,t);
		float metal=max(strip(p.y,axis-12.5*leaf_arc,2.8),strip(p.y,axis+12.5*leaf_arc,2.8));
		metal=max(metal,line(q,vec2(4,57),vec2(122,14),1.8));
		c=mix(c,COPPER,metal);
		return mix(c,GOLD,max(strip(p.y,8.0,3.1),strip(p.y,64.0,2.5)));
	}
	float x=wrap(p.x,128.0);
	vec3 c=mix(PINE,PATINA,strip(p.y,36.0,27.0));
	c=mix(c,JADE,strip(p.y,51.0,10.0));
	float brace=strip(abs(x+0.28*(p.y-36.0)),0.0,8.0);
	c=mix(c,COPPER,brace);
	c=mix(c,GOLD,disk(vec2(x+4.0,p.y-22.0),3.3));
	c=mix(c,COPPER,strip(p.y,8.0,3.4));
	return mix(c,BRONZE,strip(p.y,64.0,3.0));
}

vec3 observatory(vec2 p) {
	vec3 c=blockwork(p,tile_size,vec2(4,4),LIMESTONE,SAND);
	if (!second) {
		// A full dome bay and its little hanging instrument fit on a single panel.
		vec2 q=vec2(wrap(p.x-108.0,216.0),p.y);
		float dome=length(vec2(q.x,(q.y-75.0)*1.28));
		c=mix(c,BRONZE,paint(dome-78.0)*step(q.y,77.0));
		c=mix(c,PATINA,paint(dome-72.0)*step(q.y,74.0));
		for(int i=-1;i<=1;i++){
			float scale_x=i==0 ? 0.065 : 0.52;
			float rib=strip(length(vec2(q.x/scale_x,(q.y-75.0)*1.28)),72.0,3.8/scale_x);
			c=mix(c,COPPER,rib*paint(dome-73.0)*step(q.y,74.0));
		}
		c=mix(c,BRONZE,box(q-vec2(0,79),vec2(85,7),3.0));
		c=mix(c,GOLD,strip(q.y,75.0,2.0)*strip(q.x,0.0,82.0));
		c=mix(c,PINE,box(q-vec2(0,120),vec2(66,34),7.0));
		c=mix(c,IVORY,strip(abs(q.x),62.0,7.7)*strip(q.y,120.0,37.0));
		c=mix(c,COPPER,strip(abs(q.x),62.0,10.0)*strip(abs(q.y-121.0),32.0,3.0));
		c=mix(c,COPPER,line(q,vec2(0,84),vec2(0,111),1.8));
		vec2 orb=q-vec2(0,121);
		float belt=length(vec2(orb.x*0.94,(orb.y+orb.x*0.3)*2.6));
		c=mix(c,GOLD,max(rim(orb,20.0,1.9),strip(belt,21.5,2.5)));
		c=mix(c,AMBER,disk(orb,4.2));
		return mix(c,PATINA,strip(p.y,164.0,5.0));
	}
	vec2 q=vec2(wrap(p.x-108.0,216.0),p.y);
	vec2 normalized=vec2(q.x/74.0,(q.y-97.0)/76.0);
	float lancet=abs(normalized.x)+(0.40+0.60*abs(normalized.y))*abs(normalized.y);
	c=mix(c,BRONZE,paint((lancet-1.0)*57.0));
	c=mix(c,COPPER,paint((lancet-0.925)*57.0));
	vec3 pane=mix(JADE,PATINA,step(0.0,q.x));
	pane=mix(pane,mix(CELADON,PATINA,0.55),step(0.0,q.x)*step(q.y,99.0));
	float mullion=strip(q.x,0.0,2.5);
	for(int i=0;i<3;i++){
		float h=71.0+25.0*float(i);
		mullion=max(mullion,line(vec2(abs(q.x),q.y),vec2(0,h+18.0),vec2(67,h-24.0),2.0));
	}
	pane=mix(pane,GOLD,mullion);
	c=mix(c,pane,paint((lancet-0.86)*57.0));
	c=mix(c,BRONZE,strip(p.y,171.0,2.0));
	return mix(c,PATINA,box(vec2(wrap(q.x-108.0,216.0),q.y-97.0),vec2(5.5,48.0),5.0));
}

vec3 clockwork(vec2 p) {
	vec2 q=vec2(wrap(p.x-96.0,192.0),p.y-84.0);
	float r=length(q);
	float a=atan(q.y,q.x);
	vec3 c=mix(PINE,JADE,box(q,vec2(90,76),14.0));
	if (!second) {
		c=mix(c,BRONZE,disk(q,68.0));
		c=mix(c,COPPER,disk(q,64.0));
		c=mix(c,SAND,disk(q,58.0));
		c=mix(c,LIMESTONE,disk(q,54.0));
		float ticks=paint(abs(sin(a*12.0))*r/12.0-1.15)*step(45.0,r)*step(r,53.0);
		float hours=paint(abs(sin(a*6.0))*r/6.0-2.0)*step(40.0,r)*step(r,54.0);
		c=mix(c,BRONZE,max(ticks,hours));
		c=mix(c,mix(SAND,LIMESTONE,0.4),rim(q,35.0,0.9));
		c=blade(c,q,vec2(-8,8),vec2(31,-34),7.0,JADE,PATINA,true);
		c=mix(c,COPPER,line(q,vec2(-14,-7),vec2(13,7),2.5));
		c=mix(c,BRONZE,disk(q,6.2));
		return mix(c,GOLD,disk(q,3.2));
	}
	c=mix(c,BRONZE,disk(q,64.0));
	c=mix(c,PLUM,disk(q,59.0));
	float eight=cos(a*8.0);
	float tooth=47.0+13.0*clamp((eight+0.18)*1.45,0.0,1.0);
	c=mix(c,GOLD,paint(r-tooth));
	for(int i=0;i<8;i++){
		float t=float(i)*TAU/8.0;
		vec2 direction=vec2(cos(t),sin(t));
		c=blade(c,q,direction*15.0,direction*53.0,10.0,PATINA,JADE,false);
	}
	c=mix(c,COPPER,disk(q,24.0));
	c=mix(c,BRONZE,disk(q,17.0));
	c=mix(c,AMBER,disk(q,11.0));
	return mix(c,LIMESTONE,disk(q-vec2(-2,1),3.0));
}

vec3 root_skin(vec2 p) {
	float y=p.y/192.0;
	if (!second) {
		float offset=13.0*sin(TAU*y)+5.0*sin(TAU*(2.0*y+p.x/320.0));
		float x=p.x+offset;
		float flute=mod(x,64.0);
		float rib=1.0-abs(flute-30.0)/34.0;
		vec3 c=mix(PLUM,BARK,clamp(floor(rib*4.0+0.8)/4.0,0.0,1.0));
		float fiber=abs(wrap(x+4.0*sin(TAU*y),64.0));
		c=mix(c,mix(PLUM,BARK,0.17),paint(fiber-1.3));
		float bud=mod(x+14.0,160.0);
		vec2 knot=vec2((bud-63.0)*1.45,wrap(p.y-106.0,192.0)*0.72);
		return mix(c,mix(PLUM,BARK,0.22),rim(knot,9.0,1.7));
	}
	float grain=p.x+6.5*sin(TAU*(y+p.x/320.0))+2.4*sin(TAU*(2.0*y-p.x/320.0));
	float scars=0.0;
	float exposed=0.0;
	for(int i=0;i<2;i++){
		vec2 center=i==0 ? vec2(80,61) : vec2(243,138);
		vec2 q=vec2(wrap(p.x-center.x,320.0),wrap(p.y-center.y,192.0));
		q.x+=0.12*q.y;
		float scale_x=i==0 ? 1.0 : 1.5;
		q.x*=scale_x;
		float swell=exp(-0.5*pow(q.y/24.0,2.0));
		grain-=17.0*tanh(q.x/6.0)*exp(-0.5*pow(q.x/25.0,2.0))*swell;
		float slit=abs(q.x-1.6*sin(q.y/11.0))+pow(abs(q.y)/32.0,1.22)*8.0;
		scars=max(scars,paint(slit-6.1));
		exposed=max(exposed,paint(slit-9.0)*smoothstep(-2.0,4.0,q.x));
	}
	float stripe=mod(grain,40.0);
	float fiber_id=mod(floor(grain/40.0),8.0);
	vec3 c=mix(BARK,mix(BARK,COPPER,0.52),0.23+0.55*seed(vec2(fiber_id,9.0)));
	float split=sin(TAU*y+fiber_id*0.72);
	c=mix(c,mix(BARK,PLUM,0.54),paint(abs(stripe-11.0-1.8*split)-1.15));
	c=mix(c,mix(BARK,COPPER,0.51),paint(abs(stripe-14.2-1.8*split)-1.10));
	c=mix(c,mix(BARK,PLUM,0.42),paint(abs(stripe-29.0)-1.0)*smoothstep(0.04,0.67,split));
	c=mix(c,mix(COPPER,BARK,0.35),exposed);
	c=mix(c,PLUM,scars);
	return c;
}

vec3 leafy_spray(vec3 c,vec2 p,vec2 origin,float flip) {
	vec2 q=vec2((p.x-origin.x)*flip,p.y-origin.y);
	c=mix(c,JADE,line(q,vec2(0,0),vec2(9,-68),1.7));
	for(int j=0;j<4;j++) {
		float n=float(j);
		float offset=7.0+n*13.0;
		float reach=28.0-n*3.0;
		vec2 start=vec2(offset*0.12,-offset);
		c=blade(c,q,start,start+vec2(-reach,-12.0-1.2*n),7.0-n*0.6,JADE,LEAF,false);
		c=blade(c,q,start+vec2(0,-6),start+vec2(reach+3.0,-24.0),7.5-n*0.6,LEAF,LEAF_LIGHT,false);
	}
	return c;
}
vec3 flower(vec3 c,vec2 p,float radius,float phase) {
	for(int i=0;i<5;i++){
		float a=float(i)*TAU/5.0+phase;
		vec2 axis=vec2(cos(a),sin(a));
		vec2 normal=vec2(-axis.y,axis.x);
		float along=dot(p,axis)/radius;
		float crosswise=dot(p,normal)/radius;
		float bend=0.17*along*along;
		float width=0.36*max(0.0,min(min((along+0.12)/0.38,1.0),(1.0-along)/0.36));
		float mask=paint(radius*max(abs(crosswise-bend)-width,max(-along-0.12,along-1.0)));
		vec3 petal=mix(mix(CORAL,BRONZE,0.31),mix(CORAL,vec3(1.0,0.65,0.39),0.40),smoothstep(-0.015,0.02,crosswise-bend));
		c=mix(c,petal,mask);
	}
	c=mix(c,COPPER,disk(p,radius*0.22));
	for(int j=0;j<3;j++){
		vec2 tip=vec2(float(j-1)*0.16,-0.24-0.10*float(j%2))*radius;
		c=mix(c,GOLD,line(p,vec2(0,2),tip,0.8));
		c=mix(c,AMBER,disk(p-tip,radius*0.074));
	}
	return c;
}
vec3 foliage(vec2 p) {
	vec3 c=mix(PINE,JADE,0.20);
	// Long leaves cross cell boundaries. Wrapping coordinates keeps clumps together.
	for(int i=0;i<19;i++){
		float n=float(i);
		vec2 base=vec2(18.0+mod(n*81.0,320.0),mod(35.0+n*53.0,192.0));
		vec2 q=vec2(wrap(p.x-base.x,320.0),wrap(p.y-base.y,192.0));
		float a=n*2.0;
		vec2 axis=vec2(cos(a),sin(a));
		c=blade(c,q,vec2(0),axis*(54.0+7.0*float(i%3)),17.0+3.0*float(i%3),
				i%2==0 ? PINE : mix(PINE,JADE,0.62),i%4==0 ? mix(JADE,LEAF,0.70) : JADE,false);
	}
	if (!second) {
		for(int i=0;i<3;i++){
			vec2 center=i==0 ? vec2(61,62) : (i==1 ? vec2(213,125) : vec2(303,26));
			vec2 q=vec2(wrap(p.x-center.x,320.0),wrap(p.y-center.y,192.0));
			for(int j=0;j<7;j++){
				float a=float(j)*TAU/7.0+float(i)*0.6;
				vec2 axis=vec2(cos(a),sin(a));
				c=blade(c,q,axis*6.0,axis*(45.0+float(j%3)*6.0),12.0+float(j%2)*3.0,
						mix(JADE,PINE,0.18),j%3==0 ? LEAF_LIGHT : LEAF,true);
			}
			c=flower(c,q,31.0-float(i)*2.0,float(i)*0.85);
			c=flower(c,q-vec2(28,9),16.0-float(i),0.5);
		}
		return c;
	}
	for(int i=0;i<6;i++) {
		vec2 base=vec2(mod(20.0+float(i)*59.0,320.0),mod(100.0+float(i)*61.0,192.0));
		vec2 q=vec2(wrap(p.x-base.x,320.0),wrap(p.y-base.y,192.0));
		vec2 bent=vec2(q.x*0.87-q.y*0.48,q.x*0.48+q.y*0.87);
		c=leafy_spray(c,bent,vec2(0),-1.0);
		c=leafy_spray(c,q,vec2(0),i%2==0 ? 1.0 : -1.0);
	}
	for(int i=0;i<3;i++){
		vec2 base=vec2(45.0+float(i)*105.0,mod(104.0+float(i)*66.0,192.0));
		vec2 q=vec2(wrap(p.x-base.x,320.0),wrap(p.y-base.y,192.0));
		c=mix(c,LEAF_LIGHT,line(q,vec2(0,8),vec2(6,-53),1.9));
		for(int j=0;j<6;j++){
			float n=float(j);
			vec2 from=vec2(n*0.9,-n*7.0);
			float side=j%2==0 ? -1.0 : 1.0;
			c=blade(c,q,from,from+vec2(side*(13.0-n),-15.0),5.7-n*0.4,COPPER,AMBER,false);
		}
	}
	return c;
}

void fragment() {
	vec2 p=UV*tile_size;
	vec3 c=SAGE;
	switch(role) {
		case 1: c=lower_floor(p); break;
		case 2: c=curb(p); break;
		case 3: c=wall(p); break;
		case 4: c=cap(p); break;
		case 5: c=terrace(p); break;
		case 6: c=border(p); break;
		case 7: c=ramp(p); break;
		case 8: c=guard(p); break;
		case 9: c=observatory(p); break;
		case 10: c=clockwork(p); break;
		case 11: c=root_skin(p); break;
		case 12: c=foliage(p); break;
	}
	COLOR=vec4(c,1.0);
}
