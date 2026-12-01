shader_type canvas_item;
render_mode unshaded;

uniform int role = 1;
uniform bool second = false;
uniform bool floor_inlay = false;
uniform vec2 extent = vec2(320.);

const vec3 FLAX = vec3(.91,.82,.67);
const vec3 CREAM = vec3(.98,.90,.73);
const vec3 OAT = vec3(.79,.69,.56);
const vec3 MADDER = vec3(.67,.16,.29);
const vec3 ROSE = vec3(.82,.26,.39);
const vec3 GOLD = vec3(.92,.64,.20);
const vec3 TEAL = vec3(.10,.51,.51);
const vec3 AQUA = vec3(.28,.65,.60);
const vec3 INDIGO = vec3(.29,.24,.46);
const vec3 VIOLET = vec3(.47,.35,.60);
const vec3 TIMBER = vec3(.59,.36,.21);
const vec3 LARCH = vec3(.75,.51,.31);
const vec3 ENDGRAIN = vec3(.45,.28,.20);
const vec3 SHADE = vec3(.26,.22,.27);
const vec3 SLATE = vec3(.42,.46,.54);
const vec3 MOSS = vec3(.39,.46,.36);

float fill(float sdf) { return 1.-smoothstep(-.55,.55,sdf); }
float band(float x, float center, float radius) { return fill(abs(x-center)-radius); }
float wrap(float t, float pitch) { return mod(t+pitch*.5,pitch)-pitch*.5; }
vec2 centered(vec2 p, vec2 period) { return mod(p+period*.5,period)-period*.5; }
float diamond(vec2 p, vec2 radii) { return fill((dot(abs(p),1./radii)-1.)*min(radii.x,radii.y)); }
float box(vec2 p, vec2 half_size) {
	vec2 d=abs(p)-half_size;
	return fill(max(d.x,d.y));
}
float line(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 axis=b-a;
	return fill(length(p-a-axis*clamp(dot(p-a,axis)/dot(axis,axis),0.,1.))-radius);
}
float hash_id(vec2 id) { return fract(sin(dot(id,vec2(12.9898,78.233)))*4375.55); }

// Dye boundaries follow the weave grid. A second, finer repeat describes yarn.
vec2 counted(vec2 p, float pitch) { return mix(p,(floor(p/pitch)+.5)*pitch,.86); }
vec3 woven(vec3 pigment, vec2 p) {
	vec2 cell=floor(p/4.);
	vec2 f=fract(p/4.);
	float over=mod(cell.x+cell.y,2.);
	float thread=mix(sin(PI*f.x),sin(PI*f.y),over);
	float end=mix(sin(PI*f.y),sin(PI*f.x),over);
	return pigment*(.967+.058*thread+.017*end);
}
vec3 boards(vec2 p, vec2 size, float width, vec3 base) {
	float course=floor(p.y/width);
	float y=mod(p.y,width);
	float ripple=sin(TAU*(p.x/size.x+.17*course));
	float grain=.5+.5*cos(TAU*(y/width*3.+.10*ripple));
	vec3 c=base+(.018*ripple+.016*grain)*vec3(1.,.90,.66);
	return mix(c,ENDGRAIN,band(y,1.,1.2)*.75);
}
// Each strand passes over its neighbour in turn. Paint the lower arcs first.
vec3 braid(vec2 p, float radius, float pitch, vec3 ground, vec3 a, vec3 b, vec3 c) {
	vec3 result=ground;
	for (int layer=0;layer<2;layer++) {
		for (int i=0;i<3;i++) {
			float phase=TAU*(p.x/pitch+float(i)/3.);
			float wave=sin(phase);
			float depth=cos(phase);
			float ink=band(p.y,radius*.48*wave,radius*.49);
			float passage=smoothstep(-.06,.06,depth);
			ink*=layer==0 ? 1.-passage : passage;
			vec3 dye=i==0 ? a : (i==1 ? b : c);
			result=mix(result,dye*(.92+.08*(depth*.5+.5)),ink);
		}
	}
	return result;
}
vec3 loom_flower(vec2 p,float r,vec3 base,vec3 outer,vec3 petal,vec3 heart) {
	vec2 q=counted(p,3.)/r;
	float axes=abs(q.x)+abs(q.y);
	vec2 diag=abs(vec2(q.x+q.y,q.y-q.x))*.7071;
	vec2 xy=abs(q);
	float axial=abs(max(xy.x,xy.y)-.48)/.52+min(xy.x,xy.y)/.27;
	float diagonal=abs(max(diag.x,diag.y)-.42)/.45+min(diag.x,diag.y)/.24;
	vec3 c=mix(base,outer,fill((diagonal-1.)*r));
	c=mix(c,petal,fill((axial-1.)*r));
	c=mix(c,outer,fill((axial-.51)*r));
	c=mix(c,outer,fill((axes-.31)*r));
	return mix(c,heart,fill((axes-.17)*r));
}
vec3 lozenge(vec2 p,vec2 radii,vec3 base,vec3 border,vec3 inner,vec3 core) {
	vec2 q=counted(p,3.);
	vec3 c=mix(base,border,diamond(q,radii));
	c=mix(c,inner,diamond(q,radii*.71));
	return mix(c,core,diamond(q,radii*.37));
}
vec3 floor_cloth(vec2 p) {
	vec3 field;
	if (!second) {
		vec2 k=floor(p/16.);
		float over=mod(k.x+k.y,2.);
		float rib=mix(cos(TAU*p.x/8.),cos(TAU*p.y/8.),over);
		field=mix(FLAX,CREAM,.38)+(.015*rib+.015*(over-.5));
		if (floor_inlay) {
			vec2 q=p-extent*.5;
			field=loom_flower(q,128.,field,MADDER,GOLD,TEAL);
			// Four isolated counted-thread stitches finish the apron flower.
			field=mix(field,TEAL,diamond(counted(abs(q)-vec2(68.,68.),4.),vec2(14.,14.)));
		}
	} else {
		// Twill reverses at each stripe. The tonal herringbone stays visible without a colored lane marking.
		float stripe=floor(p.x/40.);
		float phase=mod(stripe,2.)<.5 ? mod(p.x,40.) : 40.-mod(p.x,40.);
		float rib=cos(TAU*(p.y*.0625+phase*.0625));
		field=mix(OAT,FLAX,.55)+.029*rib;
		field=mix(field,FLAX,band(wrap(p.x,80.),0.,2.2)*.38);
		if (floor_inlay) {
			vec2 q=counted(p-extent*.5,5.);
			field=lozenge(q,vec2(112,90),field,TEAL,CREAM,MADDER);
			field=mix(field,GOLD,diamond(q,vec2(19,15)));
			vec2 end=vec2(abs(q.x)-114.,q.y);
			field=mix(field,INDIGO,diamond(end,vec2(19,14)));
		}
	}
	return woven(field,p);
}
vec3 lower_border(vec2 p) {
	float edge=min(p.y,extent.y-p.y);
	vec3 c=MADDER;
	if (!second) {
		vec2 q=vec2(wrap(p.x-32.,64.),p.y-36.);
		c=lozenge(q,vec2(29,23),MADDER,CREAM,GOLD,MADDER);
		c=mix(c,FLAX,band(edge,8.,2.2));
		c=mix(c,ROSE,band(edge,3.,1.5));
	} else {
		c=mix(TEAL,INDIGO,band(edge,7.,4.));
		c=braid(vec2(p.x,p.y-36.),23.,64.,c,AQUA,CREAM,TEAL);
		c=mix(c,GOLD,band(edge,10.,1.5));
	}
	return woven(c,p);
}
vec3 wall(vec2 p) {
	float x=wrap(p.x-96.,192.);
	vec2 q=vec2(x,p.y);
	vec3 c=boards(p,extent,32.,TIMBER*.80);
	float beam=abs(wrap(p.x,192.));
	if (!second) {
		float hem=159.+7.*(1.-abs(x)/70.);
		float curtain=fill(max(abs(x)-71.,max(31.-p.y,p.y-hem)));
		vec3 cloth=loom_flower(vec2(x,p.y-94.),40.,TEAL,CREAM,GOLD,MADDER);
		cloth=mix(cloth,GOLD,band(p.y,hem-7.,2.));
		c=mix(c,woven(cloth,p),curtain);
		c=mix(c,LARCH,band(p.y,29.,6.));
	} else {
		c=mix(c,ENDGRAIN,max(line(q,vec2(-86,168),vec2(-40,36),6.),line(q,vec2(86,168),vec2(40,36),6.)));
		float split=149.+30.*abs(x)/58.;
		float hanging=fill(max(abs(x)-55.,max(26.-p.y,p.y-split)));
		vec3 cloth=lozenge(vec2(x,p.y-79.),vec2(35,42),GOLD,MADDER,FLAX,INDIGO);
		cloth=mix(cloth,CREAM,band(p.y,split-9.,2.));
		c=mix(c,woven(cloth,p),hanging);
	}
	c=mix(c,boards(p.yx,extent.yx,24.,TIMBER),fill(beam-10.));
	c=mix(c,LARCH,band(p.y,17.,6.5));
	return mix(c,ENDGRAIN,fill(length(vec2(beam,p.y-17.))-3.2));
}
vec3 cap(vec2 p) {
	vec3 c=boards(p,extent,36.,second ? LARCH : TIMBER);
	float x=wrap(p.x-32.,96.);
	if (!second) {
		c=mix(c,ENDGRAIN,fill(abs(x)-14.));
		for(int j=-1;j<=1;j++) c=mix(c,FLAX,band(x,8.5*float(j),3.35));
		c=mix(c,OAT,band(p.y,43.,4.)*fill(abs(x)-16.));
		c=mix(c,ENDGRAIN,fill(length(vec2(x-30.,p.y-38.))-4.));
	} else {
		c=mix(c,ENDGRAIN,band(p.y,37.,2.));
		c=mix(c,MADDER,max(band(x,(p.y-36.)*.43,3.8),band(x,-(p.y-36.)*.43,3.8)));
		c=mix(c,ROSE,band(x,(p.y-36.)*.43,1.3));
	}
	return c;
}
vec3 upper_cloth(vec2 p) {
	vec2 q=centered(p-extent*.5,extent);
	vec3 c;
	if (!second) {
		vec2 w=counted(q,4.);
		float v=abs(w.x)+abs(w.y);
		c=mix(VIOLET,INDIGO,.37);
		c=mix(c,mix(VIOLET,FLAX,.28),band(v,107.,4.8));
		c=mix(c,INDIGO,band(v,96.,2.2));
		c=mix(c,mix(VIOLET,FLAX,.30),diamond(w,vec2(22,31)));
	} else {
		q=centered(p,extent);
		c=loom_flower(q,65.,mix(TEAL,AQUA,.47),FLAX,mix(GOLD,FLAX,.4),MADDER);
		float seam=min(abs(q.x),abs(q.y));
		c=mix(c,mix(TEAL,FLAX,.24),band(seam,10.,1.7)*smoothstep(66.,78.,length(q)));
	}
	return woven(c,p);
}
vec3 upper_border(vec2 p) {
	float rim=min(p.y,extent.y-p.y);
	vec2 q=vec2(wrap(p.x-24.,48.),p.y-36.);
	vec3 c;
	if (!second) {
		vec2 w=counted(q,3.);
		float tooth=22.-abs(w.x)*.89;
		c=mix(MADDER,FLAX,fill(max(w.y-12.,12.-tooth-w.y)));
		c=mix(c,ROSE,fill(max(-w.y-14.,w.y+14.-abs(w.x)*.42)));
	} else {
		q.x=wrap(p.x-48.,96.);
		vec2 stitch=counted(q,3.);
		c=mix(INDIGO,GOLD,diamond(stitch-vec2(-18,-5),vec2(24,9)));
		c=mix(c,AQUA,diamond(stitch-vec2(18,6),vec2(23,9)));
		c=mix(c,INDIGO,max(diamond(stitch-vec2(-18,-5),vec2(8,3)),diamond(stitch-vec2(18,6),vec2(8,3))));
	}
	c=mix(c,second ? AQUA : GOLD,band(rim,9.,2.));
	return woven(c,p);
}
vec3 runner(vec2 p) {
	float edge=min(p.x,extent.x-p.x);
	vec2 q=vec2(p.x-extent.x*.5,wrap(p.y-80.,160.));
	vec3 c=second ? FLAX : VIOLET;
	if (!second) {
		c=lozenge(q,vec2(65,67),c,CREAM,INDIGO,GOLD);
		c=mix(c,GOLD,diamond(counted(vec2(abs(q.x)-92.,q.y-49.),3.),vec2(8,10)));
		c=mix(c,MADDER,fill(edge-13.));
		c=mix(c,CREAM,band(edge,20.,2.5));
	} else {
		vec2 w=counted(q,4.);
		float stroke=wrap(w.y-abs(w.x)*.55,80.);
		float motif=fill(abs(w.x)-80.)*smoothstep(7.,13.,abs(w.x));
		c=mix(c,mix(MADDER,ROSE,.25),band(stroke,0.,6.)*motif);
		c=mix(c,GOLD,band(stroke,13.,2.)*motif);
		c=mix(c,MADDER,fill(edge-13.));
		c=mix(c,TEAL,band(edge,18.,2.4));
	}
	return woven(c,p);
}
vec3 rail(vec2 p) {
	vec3 c=boards(p,extent,32.,TIMBER);
	float x=wrap(p.x,96.);
	if (!second) {
		c=braid(vec2(p.x,p.y-30.),16.,64.,c,FLAX,MADDER,GOLD);
		c=mix(c,ENDGRAIN,band(p.y,74.,2.));
		c=mix(c,GOLD,fill(length(vec2(x,p.y-71.))-4.4));
	} else {
		float panel=box(vec2(x,p.y-49.),vec2(40,29));
		vec3 cloth=lozenge(vec2(x,p.y-49.),vec2(19,22),TEAL,AQUA,FLAX,GOLD);
		c=mix(c,woven(cloth,p),panel);
		c=mix(c,LARCH,max(band(p.y,16.,4.5),band(p.y,82.,4.5)));
		c=mix(c,ENDGRAIN,fill(length(vec2(abs(x)-46.,p.y-15.))-3.));
	}
	return c;
}
vec3 workshop(vec2 p) {
	float x=p.x-extent.x*.5;
	vec3 c=boards(p,extent,32.,ENDGRAIN);
	float jamb=abs(x);
	if (!second) {
		float warp=band(wrap(p.x,8.),0.,1.1)*step(38.,p.y)*step(p.y,91.)*fill(jamb-94.);
		c=mix(c,FLAX,warp);
		float width=91.+.085*(p.y-88.);
		float textile=fill(max(jamb-width,max(88.-p.y,p.y-189.)));
		vec3 rug=loom_flower(vec2(x,p.y-136.),46.,MADDER,CREAM,GOLD,TEAL);
		rug=mix(rug,TEAL,fill(abs(jamb-width+12.)-5.));
		c=mix(c,woven(rug,p),textile);
		c=mix(c,LARCH,max(band(p.y,36.,8.),band(p.y,192.,8.))*fill(jamb-117.));
	} else {
		float leaf=fill(max(jamb-112.,max(47.-p.y,p.y-185.)));
		vec2 q=vec2(x,p.y-113.);
		vec3 shutter=mix(INDIGO,TEAL,step(0.,q.x*q.y));
		shutter=mix(shutter,GOLD,diamond(counted(q,4.),vec2(59,51)));
		shutter=mix(shutter,FLAX,diamond(counted(q,4.),vec2(37,34)));
		c=mix(c,woven(shutter,p),leaf);
		c=mix(c,LARCH,band(x,0.,3.3)*leaf);
		c=mix(c,TIMBER,band(abs(x)*.63,abs(q.y),3.2)*leaf);
		c=mix(c,LARCH,band(p.y,189.,6.)*fill(jamb-121.));
	}
	c=mix(c,boards(p.yx,extent.yx,24.,LARCH),band(jamb,132.,9.5));
	c=mix(c,TIMBER,max(band(p.y,18.,8.),band(p.y,211.,8.)));
	float bindings=band(abs(wrap(p.x-28.,264.)),0.,11.)*max(band(p.y,17.,2.3),band(p.y,23.,2.3));
	return mix(c,FLAX,bindings);
}
vec3 wood(vec2 p) {
	vec3 c=boards(p,extent,40.,second ? TIMBER : LARCH);
	float row=floor(p.y/40.);
	float local=wrap(p.y-20.,40.);
	float x=wrap(p.x-(63.+row*86.),384.);
	if (!second) {
		float eye=length(vec2(x*.36,local));
		c=mix(c,ENDGRAIN,band(eye,7.3,1.1)*.66);
		c=mix(c,TIMBER,fill(eye-3.));
		float growth=wrap(local-2.6*cos(TAU*p.x/extent.x)-6.4*exp(-abs(x)*.025),15.);
		c=mix(c,TIMBER,band(growth,0.,1.0)*.59);
	} else {
		c=mix(c,ENDGRAIN,band(x,local*1.62,1.5));
		c=mix(c,LARCH,band(x,local*1.62-3.,1.));
		float pin=length(vec2(abs(x)-24.,local));
		c=mix(c,ENDGRAIN,fill(pin-4.1));
		c=mix(c,OAT,fill(pin-2.5));
	}
	return c;
}
vec3 fiber(vec2 p) {
	if (!second) {
		float row=floor(p.y/16.);
		float y=wrap(p.y,16.);
		vec3 c=mix(MADDER,ROSE,.26+.11*cos(TAU*row/5.));
		float traverse=wrap(p.y-.20*p.x,32.);
		c=mix(c,ROSE,band(traverse,0.,3.4)*.72);
		c=mix(c,mix(MADDER,INDIGO,.36),band(y,0.,1.2));
		return woven(c,p);
	}
	float y=wrap(p.y-20.,40.);
	return woven(braid(vec2(p.x,y),22.,64.,INDIGO,TEAL,AQUA,FLAX),p);
}
vec3 hanging(vec2 p) {
	vec2 q=p-extent*.5;
	float edge=min(p.x,extent.x-p.x);
	vec3 c;
	if (!second) {
		c=loom_flower(q,106.,MADDER,CREAM,GOLD,TEAL);
		vec2 corner=vec2(abs(q.x)-110.,abs(q.y)-111.);
		c=mix(c,AQUA,diamond(counted(corner,4.),vec2(35,45)));
		c=mix(c,FLAX,band(edge,9.,2.5));
	} else {
		c=mix(FLAX,CREAM,.40);
		c=lozenge(q,vec2(63,76),c,INDIGO,TEAL,GOLD);
		c=mix(c,MADDER,band(abs(q.x),88.,2.2));
		float stitch=band(wrap(p.y,16.),0.,4.)*band(abs(q.x),94.,1.3);
		c=mix(c,TIMBER,stitch);
		c=mix(c,MADDER,fill(edge-8.));
	}
	return woven(c,p);
}
vec3 mountain(vec2 uv) {
	if (!second) {
		float h=fract(uv.y+.135*sin(TAU*uv.x)+.05*cos(TAU*(2.*uv.x+uv.y)));
		vec3 c=mix(SLATE,vec3(.50,.49,.56),smoothstep(.0,.11,h));
		c=mix(c,vec3(.58,.58,.61),smoothstep(.28,.30,h));
		c=mix(c,vec3(.37,.40,.49),smoothstep(.49,.50,h));
		c=mix(c,SLATE,smoothstep(.72,.80,h));
		return mix(c,vec3(.58,.64,.52),band(h*192.,85.,2.6)*smoothstep(-.15,.5,cos(TAU*uv.x)));
	}
	// Periodic, offset fracture centers divide the entire cliff into broad irregular faces.
	vec2 grid=uv*vec2(5.,3.);
	float nearest=10.;
	float next=10.;
	float face=0.;
	for(int j=-1;j<=1;j++) {
		for(int i=-1;i<=1;i++) {
			vec2 off=vec2(float(i),float(j));
			vec2 id=mod(floor(grid)+off,vec2(5.,3.));
			vec2 center=.20+.60*vec2(hash_id(id),hash_id(id+vec2(7,3)));
			float dist=length((off+center-fract(grid))*vec2(1.,1.13));
			if (dist<nearest) { next=nearest; nearest=dist; face=hash_id(id+vec2(1,11)); }
			else { next=min(next,dist); }
		}
	}
	vec3 c=mix(vec3(.41,.47,.55),vec3(.62,.65,.68),face);
	float facet=sin(TAU*(uv.x+uv.y*2.))+.4*cos(TAU*(uv.x*2.-uv.y));
	c=mix(c,c*.92,smoothstep(.18,.22,facet+face*.45));
	return mix(mix(SLATE,SHADE,.12),c,smoothstep(.006,.026,next-nearest));
}
float leaf(vec2 p,vec2 a,vec2 b,float w) {
	vec2 axis=b-a;
	vec2 dir=normalize(axis);
	float t=dot(p-a,dir)/length(axis);
	float width=w*max(0.,1.-abs(2.*t-1.));
	return fill(max(abs(dot(p-a,vec2(-dir.y,dir.x)))-width,max(-t,t-1.)*length(axis)));
}
vec3 planting(vec2 p) {
	vec2 q=centered(p-extent*vec2(.5,.58),extent);
	vec3 c=mix(MOSS,SLATE,.53);
	if (!second) {
		for(int i=0;i<7;i++) {
			float k=float(i);
			vec2 n=vec2((k-3.)*28.,14.*sin(k*2.12));
			vec2 d=q-n;
			float lip=2.7*sin(d.x*.19+k)+1.8*cos(d.y*.21);
			float cushion=length(d*vec2(.82,1.2))-(25.+4.*cos(k)+lip);
			c=mix(c,mix(MOSS,vec3(.54,.62,.40),.20+.13*cos(k)),fill(cushion));
			vec2 f=d-vec2(4.*cos(k*3.),-5.);
			for(int j=0;j<5;j++) {
				float a=float(j)*TAU/5.+k;
				vec2 dir=vec2(cos(a),sin(a));
				c=mix(c,mix(MOSS,FLAX,.24),leaf(f,dir*5.,dir*19.,4.8));
				c=mix(c,mix(ROSE,FLAX,.35),fill(length(f-dir*5.2)-4.4));
			}
			c=mix(c,GOLD,fill(length(f)-2.4));
		}
	} else {
		for(int i=0;i<11;i++) {
			float k=float(i);
			vec2 root=vec2((k-5.)*10.,20.+5.*cos(k));
			vec2 tip=root+vec2(16.+17.*sin(k*.54),-28.-32.*(.5+.5*sin(k*2.6)));
			c=mix(c,mix(MOSS,OAT,.38+.15*sin(k)),leaf(q,root,tip,4.4));
			c=mix(c,mix(MOSS,OAT,.23),leaf(q,root,root+vec2(18.+k,-15.-k),3.7));
			if (i%2==0) {
				c=mix(c,FLAX,leaf(q,tip-vec2(6,-13),tip+vec2(4,-8),3.2));
				c=mix(c,OAT,leaf(q,tip-vec2(4,-11),tip+vec2(9,-1),3.1));
			}
		}
	}
	return c;
}
void fragment() {
	vec2 p=UV*extent;
	vec3 c;
	switch(role) {
		case 1: c=floor_cloth(p); break;
		case 2: c=lower_border(p); break;
		case 3: c=wall(p); break;
		case 4: c=cap(p); break;
		case 5: c=upper_cloth(p); break;
		case 6: c=upper_border(p); break;
		case 7: c=runner(p); break;
		case 8: c=rail(p); break;
		case 9: c=workshop(p); break;
		case 10: c=wood(p); break;
		case 11: c=fiber(p); break;
		case 12: c=hanging(p); break;
		case 13: c=mountain(UV); break;
		default: c=planting(p); break;
	}
	COLOR=vec4(clamp(c,0.,1.),1.);
}
