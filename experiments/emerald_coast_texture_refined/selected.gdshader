shader_type canvas_item;
render_mode unshaded;
uniform int role = 1;
#include "res://experiments/emerald_coast_texture_choices/brushes.gdshaderinc"

vec3 cord(vec2 p, bool guard) {
	float sag = .045*cos(TURN*p.x*2.0);
	float v = (p.y-.5-sag)/(guard ? .25 : .16);
	vec3 board = timber(p, guard ? ink(0x936846) : ink(0xb08359),guard ? 1.0 : 2.0);
	float coil = .5+.5*cos(TURN*(p.x*(guard ? 18.0 : 24.0) + v*.38));
	float thread = .5+.5*cos(TURN*(p.x*76.0-v*.48));
	vec3 hemp = mix(ink(0x9e754a),ink(0xe6cc92),.18+.57*coil+.13*thread);
	float wrap = 1.0-smoothstep(.025,.037,abs(fract(p.x*2.0+.25)-.5));
	hemp = mix(hemp,ink(0xe7d6ad)*(.9+.1*thread),wrap);
	return mix(board,hemp,1.0-smoothstep(.96,1.0,abs(v)));
}
vec3 hut(vec2 p) {
	vec3 paint=ink(0xf2e5c9), coral=ink(0xd2503c), teal=ink(0x327e81);
	vec3 c=timber(p,ink(0xc5986c),7.0);
	c=mix(c,paint,rect(p,vec2(.5,.54),vec2(.382,.305)));
	c=mix(c,ink(0x255466),rect(p,vec2(.5,.54),vec2(.346,.266)));
	c=mix(c,teal,rect(p,vec2(.5,.54),vec2(.012,.266)));
	c=mix(c,paint,rect(p,vec2(.5,.85),vec2(.41,.027)));
	float stripe=floor(p.x*10.0);
	float scallop=.27+.053*sqrt(max(0.0,1.0-pow(2.0*fract(p.x*10.0)-1.0,2.0)));
	float valance=step(.07,p.y)*step(p.y,scallop);
	return mix(c,mix(coral,paint,mod(stripe,2.0)),valance);
}
vec3 cloudbank(vec2 p) {
	vec3 c=mix(ink(0x224c98),ink(0xa6dcec),pow(p.y,.85));
	float mass=-1.0;
	for(int i=0;i<9;i++) {
		float k=float(i);
		float x=fract(k*.382+.07);
		vec2 d=vec2(fract(p.x-x+.5)-.5,p.y-(.47+.17*sin(k*5.1)));
		vec2 radii=vec2(.062+.034*cos(k*2.7),.092+.072*sin(k*2.8+.5));
		mass=max(mass,1.0-length(d/radii));
	}
	float rim=noise_at(p,vec2(38,11))*.34+noise_at(p,vec2(76,22))*.12;
	c=mix(c,mix(ink(0xbdcde4),ink(0xfffcf0),smoothstep(.07,.53,mass+rim)),smoothstep(.16,.25,mass+rim));
	return mix(c,horizon(p,0),smoothstep(.76,.85,p.y));
}
void fragment() {
	vec2 p=fract(UV);
	float drift=noise_at(p,vec2(4,5));
	vec3 c;
	if(role==1) {
		c=sand(p)*(.97+.045*drift);
		vec2 id=floor(p*vec2(18,24)); vec2 shell=fract(p*vec2(18,24))-.5;
		float seed=hash_cell(id); shell.x+=shell.y*(seed-.5)*1.7;
		float shape=length(shell*vec2(4.5,10.0));
		c=mix(c,ink(0xc1ab88),step(.78,seed)*(1.0-smoothstep(.82,1.0,shape))*.65);
	} else if(role==2 || role==8) { c=cord(p,role==8); }
	else if(role==3) {
		c=coast(p,3,false);
		float vein=rule(p.x*2.0+p.y*5.0+.23*noise_at(p,vec2(7,5)),.026);
		c=mix(c,ink(0xcfbf9b),.42*vein*smoothstep(.36,.68,drift));
	} else if(role==4) {
		c=ashlar(p,vec2(4,1),ink(0xe0cead),ink(0xaa9b83),.09);
		c*=.96+.045*noise_at(p,vec2(12,4));
	} else if(role==5) {
		c=upper_grass(p+.014*vec2(sin(TURN*p.y),sin(TURN*p.x)),0);
		c=mix(c,ink(0x799746),.17*drift);
	} else if(role==6) {
		c=timber(p,ink(0xaa7750),1.0);
		float u=fract(p.x*2.0+.12);
		c=mix(c,ink(0xeee4cb),band(u,.46,.041)+band(u,.56,.019));
	} else if(role==7) {
		c=timber(p,ink(0xb8885a),6.0);
		vec2 q=fract(p*vec2(1,6))-.5; q.x+=.24*sin(TURN*floor(p.y*6.0)/6.0);
		float knot=length(q*vec2(12,4));
		c*=1.0-.13*band(knot,.63,.085)-.17*(1.0-smoothstep(.10,.29,knot));
	} else if(role==9) { c=hut(p); }
	else if(role==10) {
		c=water(p,ink(0x147f9b),ink(0xc9f2e7),true);
		float wave=rule(p.y*8.0+p.x+.42*sin(TURN*(p.x+drift)),.032);
		c=mix(c,ink(0x80d5d3),wave*smoothstep(.52,.72,drift)*.55);
	} else if(role==11) {
		c=leaves(p+vec2(.018*sin(TURN*p.y),.015*sin(TURN*p.x)),true,ink(0x245337),ink(0x9fc258));
	} else { c=cloudbank(p); }
	COLOR=vec4(clamp(c,vec3(0.0),vec3(1.0)),1.0);
}
