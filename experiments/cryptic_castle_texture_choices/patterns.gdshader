shader_type canvas_item;
render_mode unshaded;

uniform int role = 1;
uniform bool second = false;
uniform bool refined = false;
uniform bool emission_mask = false;
const float TURN = 6.2831853;

vec3 ink(int hex) {
	return vec3(float((hex >> 16) & 255), float((hex >> 8) & 255), float(hex & 255)) / 255.0;
}

float mark(float distance) {
	return 1.0 - smoothstep(-0.002, 0.002, distance);
}

float stroke(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 ab = b - a;
	return mark(length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0)) - radius);
}

float oval(vec2 p, vec2 center, vec2 radius) {
	return mark(length((p - center) / radius) - 1.0);
}

float box(vec2 p, vec2 center, vec2 half_size) {
	vec2 d = abs(p - center) - half_size;
	return mark(max(d.x, d.y));
}

float hash_cell(vec2 id) {
	return fract(sin(dot(id, vec2(27.1, 61.7))) * 4175.75);
}

float mineral(vec2 uv) {
	vec2 q = uv * TURN;
	return 0.5 * sin(q.x * 2.0 + 1.3 * sin(q.y)) + 0.3 * cos(q.y * 3.0 - q.x)
		 + 0.2 * sin(q.x * 5.0 + q.y * 3.0);
}

// Broad rock plates. Wrap seed IDs so the cell borders continue across the tile.
vec3 broken_stone(vec2 uv, vec2 count, int dark, int light, int grout, bool fissures) {
	vec2 p = uv * count;
	float first = 8.0;
	float next = 9.0;
	vec2 nearest = vec2(0.0);
	vec2 closest_point = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cell = floor(p) + vec2(float(x), float(y));
			vec2 key = mod(cell, count);
			vec2 center = cell + 0.20 + 0.60 * vec2(hash_cell(key), hash_cell(key + 11.0));
			float d = dot(p - center, p - center);
			if (d < first) {
				next = first;
				first = d;
				nearest = key;
				closest_point = p - center;
			} else { next = min(next, d); }
		}
	}
	float grit = mineral(uv) * 0.035;
	float edge = next - first + 0.018 * sin(TURN * (7.0 * uv.x + 3.0 * uv.y));
	vec3 stone = mix(ink(dark), ink(light), 0.14 + 0.68 * hash_cell(nearest + 23.0) + grit);
	stone += 0.019 * mineral(uv) + 0.012 * step(0.32, dot(closest_point, vec2(0.8, 1.0)));
	if (fissures && hash_cell(nearest + 1.0) > 0.47) {
		float y = closest_point.y;
		float crack = abs(closest_point.x - 0.13 - y * 0.45 + max(y - 0.22, 0.0) * 1.4);
		stone = mix(stone, ink(grout), (1.0 - smoothstep(0.0, 0.018, crack)) * smoothstep(0.01, 0.24, y) * 0.76);
	}
	stone += 0.035 * (1.0 - smoothstep(0.035, 0.10, edge));
	return mix(ink(grout), stone, smoothstep(0.007, 0.052, edge));
}

vec3 courses(vec2 uv, vec2 count, int dark, int light, int mortar, float joint) {
	vec2 p = uv * count;
	p.x += mod(floor(p.y), 2.0) * 0.5;
	vec2 id = mod(floor(p), count);
	vec2 f = abs(fract(p) - 0.5);
	float boundary = min(0.5-f.y, (0.5-f.x)*1.45);
	boundary -= max(0.0, f.x + f.y - 0.87) * 0.30;
	vec3 stone = mix(ink(dark), ink(light), 0.18 + 0.63 * hash_cell(id + 4.0));
	stone += 0.019 * mineral(uv) + 0.015 * step(0.4, mineral(uv * 2.0));
	stone += 0.035 * (1.0-smoothstep(joint, joint+0.040, boundary));
	return mix(ink(mortar), stone, smoothstep(joint-0.007, joint+0.007, boundary));
}

float lip(float y, float center, float width) { return mark(abs(y-center)-width); }
vec2 panel(vec2 uv, float across) { return vec2(fract(uv.x*across)-0.5, uv.y-0.5); }

float spider(vec2 p) {
	float sigil = max(oval(p, vec2(0.0,0.07),vec2(0.115,0.15)), oval(p,vec2(0,-0.10),vec2(0.072,0.068)));
	p.x = abs(p.x);
	for (int i=0; i<4; i++) {
		float n = float(i);
		vec2 knee = vec2(0.15+0.018*n, -0.22+0.11*n);
		sigil = max(sigil,stroke(p,vec2(0.05,-0.09+0.055*n),knee,0.018));
		sigil = max(sigil,stroke(p,knee,vec2(0.24+0.032*n,-0.37+0.21*n),0.014));
	}
	return sigil;
}

vec3 trim(vec2 uv, int kind) {
	float y = uv.y;
	vec2 p = panel(uv, 4.0);
	vec3 col = courses(uv,vec2(4,2),0x6a6651,0x94876d,0x403d35,0.018);
	if (kind == 2 && !second) {
		vec2 coin = p*vec2(0.94,1.0);
		float r = length(coin);
		float wheel = r < 0.25 ? cos(8.0*atan(coin.y,coin.x))*0.5+0.5 : 0.0;
		col = mix(col,ink(0x574e44),mark(r-0.34));
		col = mix(col,ink(0xb2a483),mark(r-0.30));
		col = mix(col,ink(0x726753),mark(r-0.246));
		col = mix(col,ink(0xb5a481),mark(r-0.057)+mark(abs(r-0.158)-0.059)*smoothstep(0.47,0.76,wheel));
	} else if (kind == 2) {
		col = courses(uv,vec2(4,1),0x766a59,0xad9981,0x483e37,0.024);
		float bar = max(box(p,vec2(0,0),vec2(0.18,0.042)),box(abs(p),vec2(0.18,0.055),vec2(0.04,0.095)));
		col = mix(col,ink(0x414044),bar);
		col = mix(col,ink(0x93806a),oval(abs(p),vec2(0.18,0.085),vec2(0.026)));
	} else if (kind == 4 && !second) {
		col = courses(uv,vec2(3,1),0x80796b,0xb4a68a,0x554b41,0.013);
		col *= (y<0.24 ? 1.1 : (y<0.52 ? 0.86 : (y<0.66 ? 1.03 : 0.69)));
	} else if (kind == 4) {
		col = courses(uv,vec2(4,2),0x494945,0x766856,0x383435,0.018);
		float tooth = mark(y-0.88+0.43*abs(p.x)*2.0);
		col = mix(col,ink(0x94836b) + 0.04*step(0.0,p.x),tooth);
		col = mix(col,ink(0x655b4e),mark(y-0.33));
	} else if (kind == 6 && !second) {
		float diamond = abs(p.x)*1.40 + abs(p.y)*0.92;
		col = mix(col,ink(0xaba288),mark(diamond-0.49));
		col = mix(col,ink(0x393631),mark(diamond-0.40));
		col = mix(col,ink(0x57534a),mark(abs(p.y)-0.046)*mark(diamond-0.40));
	} else {
		col = courses(uv,vec2(4,2),0x474039,0x776b59,0x332d2c,0.02);
		col = mix(col,ink(0x30292b),box(p,vec2(0,0.01),vec2(0.29,0.145)));
		col = mix(col,ink(0xb8642f),box(p,vec2(0,0.01),vec2(0.24,0.076)));
		col = mix(col,ink(0xe0a14a),box(p,vec2(0,0.04),vec2(0.24,0.028)));
	}
	col *= 1.0-0.33*(lip(y,0.07,0.018)+lip(y,0.91,0.024));
	return col;
}

vec3 rail(vec2 uv) {
	vec2 p = panel(uv,second ? 3.0 : 4.0);
	vec3 col = mix(ink(0x28242a),ink(0x392d32),uv.y);
	if (!second) {
		p.x = abs(p.x);
		float tine = stroke(p,vec2(0.04,0.4),vec2(0.22,0.01),0.043);
		tine = max(tine,stroke(p,vec2(0.22,0.01),vec2(0.3,-0.18),0.032));
		col = mix(col,ink(0x69705a),tine);
		float tip = mark(abs(p.x-(0.27-0.36*(p.y+0.18)))-(p.y+0.45)*0.27)*step(-0.45,p.y)*step(p.y,-0.12);
		col = mix(col,ink(0xc9bea0),tip);
	} else {
		vec2 web = vec2(p.x,p.y+0.40);
		float theta = atan(web.x,web.y);
		float rays = abs(sin(4.0*theta))*length(web);
		float ribs = abs(fract((length(web)+0.045*cos(8.0*theta))*3.8)-0.5);
		float webbing = max(mark(rays-0.020),mark(ribs-0.049));
		col = mix(col,ink(0x82766c),webbing);
		col = mix(col,ink(0x4d4848),mark(abs(abs(p.x)-0.47)-0.027));
	}
	col = mix(col,ink(0x6f6556),lip(uv.y,0.83,0.050));
	return mix(col,ink(0x928568),lip(uv.y,0.92,0.019));
}

float lancet(vec2 p) {
	float shoulder = p.y < -0.035 ? length(vec2(abs(p.x)+0.155,p.y+0.035))-0.40 : abs(p.x)-0.245;
	return max(shoulder,p.y-0.30);
}

vec3 facade(vec2 uv) {
	vec3 col = courses(uv,vec2(4,6),0x45473c,0x726c54,0x34362f,0.035);
	vec2 p = panel(uv,second ? 1.0 : 2.0);
	if (!second) { p.x *= 1.65; }
	float opening = lancet(p);
	col = mix(col,ink(0x3f3c39),mark(opening-0.057));
	col = mix(col,mix(ink(0x908571),ink(0x756b56),step(0.51,fract((abs(p.x)+p.y)*7.0))),mark(opening-0.044));
	col = mix(col,ink(0x252229),mark(opening+0.006));
	col = mix(col,second ? mix(ink(0x553881),ink(0xc48cea),uv.y) : mix(ink(0xa34b26),ink(0xf8c167),uv.y),mark(opening+0.050));
	if (second) {
		float tracery = max(stroke(vec2(abs(p.x),p.y),vec2(0.0,-0.05),vec2(0.17,0.10),0.017),stroke(p,vec2(0,-0.05),vec2(0,0.30),0.018));
		col = mix(col,ink(0x4d4156),tracery*mark(opening+0.05));
	} else { col = mix(col,ink(0x39352d),mark(abs(p.x)-0.036)*mark(opening+0.05)); }
	return col * (1.0-0.24*lip(uv.y,0.89,0.018));
}

vec3 rind(vec2 uv) {
	float u = uv.x + (second ? 0.016 : 0.035)*cos(TURN*uv.y);
	float ribs = abs(sin(TURN*u*(second ? 4.0 : 2.0)));
	float facet = floor(ribs*5.99)/5.0;
	vec3 col = mix(ink(second ? 0x643329 : 0x77331b),ink(second ? 0xde8b46 : 0xe59a38),0.76*facet+0.15*ribs);
	float scars = abs(fract(u*13.0+0.07*sin(uv.y*TURN))-0.5);
	col += 0.023*mineral(uv);
	col -= 0.08*mark(scars-0.025)*smoothstep(0.0,0.65,mineral(uv));
	if (second) {
		vec2 tab=panel(uv,3.0);
		float binding=lip(uv.y,0.76,0.070);
		binding=max(binding,mark(abs(tab.x)*0.63+abs(tab.y-0.26)-0.139));
		col=mix(col,ink(0x5c4238),binding);
		col=mix(col,ink(0x977559),lip(uv.y,0.71,0.010)+lip(uv.y,0.81,0.012));
		col=mix(col,ink(0xbf9372),oval(tab,vec2(0,0.26),vec2(0.036,0.030)));
	}
	return col;
}

vec3 grave(vec2 uv) {
	vec2 p = (uv-0.5)*vec2(1.0,1.16);
	vec3 col = mix(ink(0x757265),ink(0x9a9380),0.43+0.18*mineral(uv));
	float crest = max(abs(p.x)-0.38, max(-p.y-0.48+0.48*abs(p.x),p.y-0.50));
	col = mix(col,ink(0x5c584f),mark(abs(crest)-0.014));
	vec2 face = p+vec2(0,0.16);
	if (!second) {
		vec2 wing = vec2(abs(face.x),face.y);
		for(int i=0; i<3; i++){
			float f = float(i);
			col = mix(col,ink(0x5e5b50),stroke(wing,vec2(0.09,0.045+f*0.035),vec2(0.30-f*0.028,-0.15+f*0.085),0.026));
		}
		float skull = max(oval(face,vec2(0,-0.012),vec2(0.132,0.122)),box(face,vec2(0,0.093),vec2(0.078,0.041)));
		col = mix(col,ink(0xb4aa90),skull);
		col = mix(col,ink(0x514c46),max(oval(abs(face),vec2(0.056,0.011),vec2(0.033,0.036)),oval(face,vec2(0,0.060),vec2(0.016,0.023))));
	} else {
		vec2 badge = face*1.35;
		col = mix(col,ink(0x59554d),mark(abs(length(badge)-0.36)-0.016));
		col = mix(col,ink(0xc0ad8e),spider(badge));
	}
	for(int i=0;i<3;i++){float n=float(i);col=mix(col,ink(0x666054),box(p,vec2(0,0.12+0.082*n),vec2(0.22-0.046*n,0.010)));}
	return col;
}

float fire_tongue(vec2 p, float bend) {
	float t = clamp(1.0-p.y,0.0,1.0);
	float axis = bend*(t*t-0.21)+0.073*sin(7.5*t)*t;
	float width = 0.39*pow(t,0.53)*pow(1.0-t,1.18)*3.2;
	return mark(abs(p.x-axis)-width)*step(0.001,t)*step(t,0.998);
}

vec3 flame(vec2 uv) {
	vec2 p=vec2((uv.x-0.5)*1.65,(uv.y-0.09)/0.82);
	vec3 col=mix(ink(0x25212b),ink(0x332a40),0.52*oval(uv,vec2(0.5,0.60),vec2(0.44,0.46)));
	float fire=fire_tongue(p,second ? -0.22 : 0.21);
	if(second) {fire=max(fire,fire_tongue(vec2((p.x-0.16)*1.9,(p.y-0.17)/0.68),0.15));}
	col=mix(col,ink(second ? 0x9256d5 : 0x5169cb),fire);
	col=mix(col,ink(second ? 0xd79cff : 0x91bfff),fire_tongue(vec2(p.x*1.44,(p.y-0.26)/0.70),0.11));
	return mix(col,ink(0xf0f0ff),fire_tongue(vec2((p.x+0.02)*2.8,(p.y-0.52)/0.38),-0.14));
}

vec3 sky(vec2 uv) {
	float a=TURN*uv.x;
	float swell=0.075*sin(a*2.0+sin(a+uv.y*6.0))+0.047*cos(a*3.0-uv.y*7.0)+0.022*sin(a*7.0+uv.y*9.0);
	float field=uv.y+swell;
	vec3 col=mix(ink(second ? 0x201c33 : 0x321720),ink(second ? 0x885560 : 0xc16243),smoothstep(0.02,1.0,field));
	col+=0.045*smoothstep(0.39,0.42,field);
	vec2 p=(uv-vec2(0.68,0.35))*vec2(2.5,1.0);
	float r=second ? 0.205 : 0.30;
	float disc=mark(length(p)-r);
	float hidden=mark(length(p+vec2(second ? 0.037 : 0.068,second ? 0.056 : 0.087))-r);
	col=mix(col,ink(second ? 0xe2c6ac : 0xffcc79),disc*(1.0-hidden));
	float bands=sin((uv.y+swell)*15.0+sin(a*2.0));
	col=mix(col,ink(second ? 0x322941 : 0x6a2935),0.56*smoothstep(0.30,0.61,bands)*smoothstep(0.23,0.72,uv.y));
	return col;
}

float slot_aperture(vec2 uv) {
	vec2 p = abs(panel(uv, 4.0) - vec2(0,0.01));
	return mark(max(p.x-0.234,p.y-0.069)) * (1.0-mark(p.x-0.015));
}

float cloud_field(vec2 uv, vec2 cells) {
	vec2 p=uv*cells;
	vec2 base=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash_cell(mod(base,cells)),hash_cell(mod(base+vec2(1,0),cells)),f.x),
		mix(hash_cell(mod(base+vec2(0,1),cells)),hash_cell(mod(base+vec2(1,1),cells)),f.x),f.y);
}

vec3 storm_sky(vec2 uv) {
	vec2 wind=uv+vec2(0.048*mineral(uv),0.076*sin(uv.x*TURN*2.0+uv.y*4.0));
	float drift=0.53*cloud_field(wind,vec2(7,4))+0.29*cloud_field(wind+0.13,vec2(13,9))
		+0.13*cloud_field(wind+0.37,vec2(29,17))+0.05*cloud_field(wind,vec2(53,34));
	float bank=drift+0.12*sin(uv.y*13.0+1.6*mineral(uv))+0.24*(1.0-uv.y);
	vec3 air=mix(ink(0x48212e),ink(0xde7850),smoothstep(0.20,0.94,uv.y));
	vec2 moon=(uv-vec2(.68,.35))*vec2(2.5,1.0);
	float cut=mark(length(moon)-.239)*(1.0-mark(length(moon+vec2(.057,.071))-.239));
	air=mix(air,ink(0xffcb76),cut);
	vec3 cloud=mix(ink(0x7d3640),ink(0x2f1e2b),smoothstep(.42,.82,bank));
	float cloud_cover=smoothstep(.43,.64,bank)*(1.0-0.60*cut);
	return mix(air,cloud,cloud_cover);
}

vec3 finish_color(vec2 uv, vec3 col) {
	vec2 p = panel(uv,4.0);
	float stone = mineral(uv*2.0)*0.012 + mineral(uv*4.0)*0.005;
	if (role==1) {
		col += stone + 0.016*smoothstep(0.42,0.50,mineral(uv*2.0));
	} else if (role==2) {
		float radius=length(p*vec2(0.94,1.0));
		col += 0.09*mark(abs(radius-0.282)-0.011);
		col = mix(col,ink(0x605649),mark(radius-0.023));
	} else if (role==3) {
		float bed=abs(fract(uv.y*6.0)-0.5);
		float moss=smoothstep(-0.02,0.70,mineral(uv*2.0))*smoothstep(0.18,0.48,bed);
		col=mix(col,ink(0x88905c),moss*0.26)+stone;
	} else if (role==4) {
		float point=uv.y-0.88+0.86*abs(p.x);
		col+=0.070*mark(abs(point+0.023)-0.010)+stone;
	} else if (role==5) {
		float vein=abs(sin(TURN*(uv.x+2.0*uv.y)+1.4*mineral(uv)));
		col+=0.030*(1.0-smoothstep(0.022,0.11,vein))*smoothstep(-0.25,0.6,mineral(uv))+stone;
	} else if (role==6) {
		col=mix(col,ink(0x4c3a31),box(p,vec2(0,0.01),vec2(0.245,0.083)));
		col=mix(col,mix(ink(0xf18336),ink(0xffc077),smoothstep(-0.05,0.07,p.y)),slot_aperture(uv));
	} else if (role==7) {
		float board=floor(uv.y*8.0);
		float t=fract(uv.y*8.0);
		float joint=min(t,1.0-t);
		float grain=sin(TURN*(uv.y*38.0+0.13*sin(TURN*uv.x*2.0)+0.13*mineral(uv)));
		float width=abs(abs(uv.x-0.5)-0.34);
		if(width>.041) {
			col=mix(ink(0x694736),ink(0xa27952),.31+.42*hash_cell(vec2(board,4)));
			col+=.025*sin(uv.y*TURN*27.0+sin(uv.x*TURN*2.0));
			col=mix(ink(0x4a3831),col,smoothstep(.018,.035,joint));
		}
		col-=0.037*mark(grain+0.90)*step(0.043,width);
		col+=0.060*mark(abs(width-0.036)-0.004);
	} else if (role==8) {
		col+=0.095*oval(p,vec2(0,0.33),vec2(0.029,0.037));
		col+=0.045*lip(uv.y,0.795,0.009);
	} else if (role==9) {
		vec2 arch=uv-0.5;
		float joints=abs(sin(atan(arch.y,arch.x)*11.0));
		col-=0.14*mark(joints-0.075)*mark(abs(lancet(arch)-0.024)-0.023)*step(arch.y,-0.05);
		col+=0.09*mark(abs(lancet(arch)+0.028)-0.009);
	} else if (role==10) {
		float band=1.0-smoothstep(0.073,0.077,abs(uv.y-0.76));
		col+=stone*band+vec3(0.028,0.012,0.0)*mineral(uv*2.0)*(1.0-band);
	} else if (role==11) {
		float chip=mark(abs(sin(TURN*(uv.y*4.0-uv.x+0.16*mineral(uv))))-0.047);
		col-=0.035*chip*smoothstep(0.25,0.37,abs(uv.x-0.5));
		col+=stone;
	} else if (role==13) {
		col=storm_sky(uv);
	}
	return col;
}

void fragment() {
	vec2 uv=UV;
	vec3 col=vec3(0);
	if(role==1) {
		col = second ? courses(uv,vec2(5,7),0x8c8272,0xbcb19a,0x5e574c,0.049)
			: broken_stone(uv,vec2(3,4),0x9f9273,0xc0b596,0x645e4e,true);
	} else if (role==2 || role==4 || role==6) {col=trim(uv,role);}
	else if (role==3) {
		col = second ? broken_stone(uv,vec2(4,4),0x50464c,0x8b7b76,0x363036,true)
			: courses(uv,vec2(3,refined ? 6.0 : 5.0),0x434a3c,0x777851,0x36392f,0.036);
	} else if (role==5 && !second) {
		vec2 q=uv*4.0;
		vec2 f=abs(fract(q)-0.5);
		col=mix(ink(0x575257),ink(0xb6b29d),mod(floor(q.x)+floor(q.y),2.0));
		col+=0.022*mineral(uv)+0.03*step(0.43,max(f.x,f.y));
		col=mix(col,ink(0x4c4845),mark(min(0.5-f.x,0.5-f.y)-0.014));
	} else if (role==5) {
		col=courses(uv,vec2(3,4),0x82766d,0xa89984,0x685e56,0.019);
		vec2 p=uv-0.5;
		float r=length(p);
		col=mix(col,ink(0x71646a),mark(r-0.325));
		col=mix(col,ink(0xac9d87),mark(abs(r-0.304)-0.010));
		col=mix(col,ink(0xa7998f),spider(p*1.46));
	} else if(role==7) {
		if(!second) {
			vec2 q=vec2(uv.x,uv.y+0.057*abs(2.0*uv.x-1.0));
			col=courses(q,vec2(3,5),0x827f72,0xb6aa94,0x605e55,0.027);
			col=mix(col,ink(0x776857),mark(abs(abs(uv.x-0.5)-0.43)-0.014));
		} else {
			float board=floor(uv.y*8.0);
			float grain=0.028*sin(uv.y*TURN*27.0+sin(uv.x*TURN*2.0));
			col=mix(ink(0x694736),ink(0xa27952),0.31+0.42*hash_cell(vec2(board,4)))+grain;
			col=mix(col,ink(0x4a3831),mark(abs(fract(uv.y*8.0)-0.5)-0.032));
			float strap=abs(abs(uv.x-0.5)-0.34);
			col=mix(col,ink(0x555154),mark(strap-0.041));
			col=mix(col,ink(0xab9280),oval(vec2(strap,fract(uv.y*4.0)),vec2(0,0.38),vec2(0.017,0.045)));
		}
	} else if(role==8) { col=rail(uv); }
	else if(role==9) { col=facade(uv); }
	else if(role==10) { col=rind(uv); }
	else if(role==11) { col=grave(uv); }
	else if(role==12) { col=flame(uv); }
	else if(role==13) { col=sky(uv); }
	float alpha=1.0;
	if (refined) {
		col=finish_color(uv,col);
		if (role==12) {
			vec2 local=vec2((uv.x-0.5)*1.65,(uv.y-0.09)/0.82);
			alpha=fire_tongue(local,0.21);
		}
		if (emission_mask) { col=vec3(slot_aperture(uv)); }
	}
	COLOR=vec4(clamp(col,0.0,1.0),alpha);
}
