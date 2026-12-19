const float TURN = 6.2831853;

vec3 ink(int hex) {
	return vec3(float((hex >> 16) & 255), float((hex >> 8) & 255), float(hex & 255)) / 255.0;
}

float hash_cell(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise_at(vec2 uv, vec2 count) {
	vec2 p = uv * count;
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec2 i = floor(p);
	float a = hash_cell(mod(i, count));
	float b = hash_cell(mod(i + vec2(1,0), count));
	float c = hash_cell(mod(i + vec2(0,1), count));
	float d = hash_cell(mod(i + 1.0, count));
	return mix(mix(a,b,f.x), mix(c,d,f.x), f.y);
}

float grain(vec2 p) {
	return noise_at(p, vec2(24)) * .55 + noise_at(p, vec2(94)) * .45 - .5;
}

float band(float x, float center, float width) {
	return 1.0 - smoothstep(width, width + .005, abs(x - center));
}

float rect(vec2 p, vec2 center, vec2 half_size) {
	vec2 d = abs(p - center) - half_size;
	return 1.0 - smoothstep(-.002, .003, max(d.x,d.y));
}

float rule(float x, float half_width) {
	return band(fract(x + .5), .5, half_width);
}

// Returns the gap between the nearest two seeds and a stable tint for the nearest face.
vec2 cells(vec2 uv, vec2 count) {
	vec2 grid = uv * count;
	float first = 8.0;
	float second = 8.0;
	float tint = .5;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 at = vec2(float(x), float(y));
			vec2 id = mod(floor(grid) + at, count);
			float seed = hash_cell(id + 7.0);
			vec2 center = at + .16 + .68 * vec2(seed, hash_cell(id + 41.0));
			float dist = length(center - fract(grid));
			if (dist < first) {
				second = first;
				first = dist;
				tint = seed;
			} else {
				second = min(second, dist);
			}
		}
	}
	return vec2(second - first, tint);
}

vec3 ashlar(vec2 uv, vec2 rows, vec3 base, vec3 joint, float wear) {
	float mineral = noise_at(uv, vec2(13,9)) - .5;
	vec2 p = uv * rows + wear * vec2(mineral, noise_at(uv,vec2(9,7))-.5);
	p.x += .5 * mod(floor(p.y), 2.0);
	vec2 f = fract(p);
	float edge = min(min(f.x,1.0-f.x) * 1.45, min(f.y,1.0-f.y));
	float block = hash_cell(mod(floor(p), rows));
	vec3 face = base * (1.0 + (block-.5)*.16 + mineral*.09 + grain(uv)*.14);
	face += .041 * (1.0 - smoothstep(.033,.067,edge));
	return mix(joint, face, smoothstep(.009,.032,edge));
}

vec3 rock(vec2 uv, vec2 scale, vec3 dark, vec3 pale, bool layered) {
	vec2 p = uv + vec2(.026 * (noise_at(uv,vec2(9,6))-.5), .04 * (noise_at(uv,vec2(12,7))-.5));
	if (layered) { p.y += p.x; }
	vec2 split = cells(p, scale);
	float deposit = noise_at(p,vec2(19,11));
	float facet = .38 * split.y + .28 * deposit + .3 * smoothstep(.02,.49,split.x);
	vec3 c = mix(dark,pale,facet);
	c = mix(dark*.68,c,smoothstep(.003,.06,split.x));
	c += .08 * (1.0-smoothstep(.04,.09,split.x)) * smoothstep(.012,.04,split.x);
	return c + grain(uv)*.095;
}

vec3 timber(vec2 uv, vec3 base, float rows) {
	float row = floor(uv.y*rows);
	vec2 pos = vec2(uv.x + .5*mod(row,2.0), uv.y);
	float dy = fract(uv.y*rows);
	float dx = fract(pos.x*1.0);
	float id = hash_cell(vec2(mod(row,rows), 7.0));
	float wobble = noise_at(pos,vec2(3,8)) + .24*sin(TURN*pos.x);
	float fiber = noise_at(pos + vec2(0,.019*wobble),vec2(4,94));
	float grain_arc = abs(sin(TURN*(dy*2.4 + wobble*1.1 + id)));
	vec3 c = base * (.91+.16*id+.12*(fiber-.5)) + grain(uv)*.035;
	c *= 1.0 - .16*(1.0-smoothstep(.07,.29,grain_arc))*(.3+.7*fiber);
	c *= mix(.51,1.0,smoothstep(.008,.038,min(dy,1.0-dy)));
	c *= mix(.58,1.0,smoothstep(.001,.006,min(dx,1.0-dx)));
	float pin = length(vec2((abs(dx-.5)-.47)*4.0,abs(dy-.5)-.31));
	return mix(c,c*.51,1.0-smoothstep(.024,.045,pin));
}

vec3 sand(vec2 p) {
	float drift = noise_at(p,vec2(4,6));
	float ripple = sin(TURN*(p.y*10.0 + p.x + drift*.88));
	vec3 c = mix(ink(0xd9c6a5),ink(0xffefdc),.36+.33*drift+.13*ripple);
	float shell = noise_at(p + .37,vec2(69,94));
	return c + grain(p)*.10 + smoothstep(.74,.90,shell)*.065;
}

vec3 water(vec2 p, vec3 bed, vec3 light_tint, bool glints) {
	float swell = noise_at(p,vec2(5,7));
	vec2 drift = vec2(noise_at(p+.24,vec2(6,8)),swell)-.5;
	vec2 current = p + drift*.081;
	float wrinkle = noise_at(current,vec2(12,18));
	float phase = p.y*13.0+p.x+1.25*swell+.46*wrinkle;
	float tip = rule(phase,.034);
	float tint = noise_at(current,vec2(9,11));
	vec3 c = bed*(.85+.22*swell+.16*tint);
	if (glints) {
		float flash = smoothstep(.43,.74,tint)*tip;
		float broken = rule(phase*2.0 + wrinkle*.9,.042)*smoothstep(.55,.82,wrinkle);
		return mix(c,light_tint,.70*flash+.30*broken)+grain(p)*.041;
	}
	float folded = abs(noise_at(current + vec2(.0,.026*wrinkle),vec2(11,16))-.48);
	float network = 1.0-smoothstep(.013,.095,folded);
	return mix(c,light_tint,network*(.22+.44*swell)+.12*tip) + grain(p)*.038;
}

// Neighbouring crowns overhang the cell edges. Each frond has a midrib and paired leaflets.
vec3 leaves(vec2 p, bool fan, vec3 dark, vec3 light_color) {
	vec3 c = dark*(.77+.36*noise_at(p,vec2(14)));
	vec2 count = fan ? vec2(3,4) : vec2(4,5);
	vec2 grid = p*count;
	float top = -1.0;
	for (int y=-1;y<=1;y++) {
		for (int x=-1;x<=1;x++) {
			vec2 offset = vec2(float(x),float(y));
			vec2 id = mod(floor(grid)+offset,count);
			float seed = hash_cell(id+11.0);
			vec2 center = .21+.58*vec2(seed,hash_cell(id+29.0));
			vec2 local = fract(grid)-offset-center;
			for (int leaf=0;leaf<4;leaf++) {
				float n = hash_cell(id + vec2(float(leaf)*7.0,34.0));
				float angle = TURN*(seed + float(leaf)*.25 + .10*n);
				vec2 along = vec2(cos(angle),sin(angle));
				float t = dot(local,along)/(.56+.25*n);
				if (t<=0.0 || t>=1.0) { continue; }
				float cross_axis = dot(local,vec2(-along.y,along.x))-(n-.5)*.46*t*t;
				float width = (.12+.085*seed)*pow(sin(3.14159*t),.71);
				float mask = smoothstep(-.008,.009,width-abs(cross_axis));
				float midrib = 1.0-smoothstep(.005,.015,abs(cross_axis));
				float vein = fract(t*(fan ? 12.0 : 6.0)-abs(cross_axis)*(fan ? 21.0 : 9.0));
				if (fan) { mask *= max(midrib,smoothstep(.12,.48,vein)); }
				float z = .61*seed+.3*n+.03*float(leaf);
				if (z>top && mask>.35) {
					top=z;
					float color = .19+.33*n+.20*smoothstep(-.012,.014,cross_axis)+.12*midrib+.07*vein;
					c=mix(dark,mix(dark,light_color,color),mask);
				}
			}
		}
	}
	return c + grain(p)*.047;
}

vec3 enamel(vec2 p, vec3 paint, vec3 frame) {
	vec3 c = mix(frame,paint,smoothstep(.025,.080,min(p.y,1.0-p.y)));
	c += .06*(band(p.y,.12,.012)+band(p.y,.88,.012));
	return c * (1.0-.24*rule(p.x*2.0,.009)) + grain(p)*.033;
}

vec3 shore_strip(vec2 p) {
	float line = .45 + .50*(noise_at(p,vec2(5,1))-.5) + .07*sin(TURN*p.x);
	float offset = p.y - line;
	vec3 shallows = water(p*vec2(1.0,.26),ink(0x40bcb2),ink(0xb5f4dd),false);
	vec3 foam = mix(ink(0xe3e9ce),ink(0xfff9e8),noise_at(p,vec2(35,10)));
	vec3 c = mix(sand(p)*.96,shallows,smoothstep(-.2,.20,offset));
	float fringe = 1.0-smoothstep(.010,.105,abs(offset+.084*(noise_at(p,vec2(45,11))-.5)));
	return mix(c,foam,fringe);
}

vec3 rope(vec2 p) {
	float turn = fract(p.x*19.0+p.y*1.15);
	return mix(ink(0xae8658),ink(0xe6c996),smoothstep(.03,.21,turn)*(1.0-.36*smoothstep(.67,.99,turn))) + grain(p)*.049;
}

vec3 resort_tile(vec2 p, bool stripe) {
	vec3 base = ashlar(p,vec2(4,4),ink(0xf4e1bd),ink(0xadaf99),.0);
	if (stripe) {
		float edge = min(p.x,1.0-p.x);
		base = mix(base,ink(0x367e93)+grain(p)*.055,1.0-smoothstep(.074,.082,edge));
		return mix(base,ink(0x8ad4c3),band(edge,.058,.006));
	}
	vec2 grid = abs(fract(p*4.0+.5)-.5);
	return mix(base,ink(0x528e95),1.0-smoothstep(.12,.14,grid.x+grid.y));
}

// 3A. Two limestone beds split by a broken ledge. Each joint dies out
// inside its own bed so the cliff never turns into a wall of bricks.
vec3 limestone(vec2 p) {
	float x = p.x;
	float ledge = .51 + .19 * abs(fract(x + .14) - .5)
		- .083 * abs(fract(3.0*x + .17) - .5) + .048 * noise_at(p,vec2(12,4));
	float y = fract(p.y + .08 + .055*abs(fract(x*2.0) - .5) + .012*noise_at(p,vec2(16,6)));
	bool upper = y < ledge;
	float h = upper ? y / ledge : (y - ledge) / (1.0 - ledge);
	float u = x * (upper ? 3.0 : 2.0) + (upper ? .16 : .67);
	float split = u + .08 * h - .19 * max(0.0,h-.28) + .19 * max(0.0,h-.61);
	float face = hash_cell(vec2(mod(floor(split),upper ? 3.0 : 2.0),upper ? 2.0 : 5.0));
	float edge = fract(split);
	float chip = .15 * abs(fract(2.0*split+.3)-.5) + .085 * abs(edge-.5);
	vec3 c = upper ? ink(0xdac6a0) : ink(0xbda989);
	c += .09*(face-.5) + .055*(noise_at(p,vec2(8,12))-.5);
	c = mix(c, upper ? ink(0xa78870) : ink(0x7d8981),smoothstep(.77,.79,h-chip));
	c = mix(c,ink(0x706963),smoothstep(.86,.95,h-chip));
	c += .085 * (1.0-smoothstep(.04,.065,h-chip));
	c -= .12 * smoothstep(.95,.995,edge) * (1.0-smoothstep(.21,.76,h));
	c += .07 * (1.0-smoothstep(.04,.065,edge)) * (1.0-smoothstep(.25,.82,h));
	c += .068 * band(h-.6*chip,.33,.017) * smoothstep(.45,.7,noise_at(p,vec2(6,5)));
	return c + .044 * grain(p);
}

vec3 coast(vec2 p, int item, bool b) {
	vec3 aqua = ink(0x339c9e);
	vec3 ivory = ink(0xf2e9d0);
	if (item == 1) {
		return b ? rock(p,vec2(4,4),ink(0xb5a690),ink(0xffe9bf),false) : sand(p);
	}
	if (item == 2) {
		if (!b) { return shore_strip(p); }
		vec3 c = timber(p,ink(0xa16e42),2.0);
		return mix(c,rope(p),band(p.y,.5,.13));
	}
	if (item == 3) {
		if (!b) { return limestone(p); }
		vec3 c = rock(p,vec2(7,4),ink(0x454e4f),ink(0xa3a998),false);
		float patch = noise_at(p,vec2(7,5)) + .25*noise_at(p,vec2(22,17));
		return mix(c,ink(0x528246)+grain(p)*.12,smoothstep(.73,1.03,patch)*.82);
	}
	if (item == 4) {
		if (!b) { return ashlar(p,vec2(5,1),ink(0xe3d0a7),ink(0xa5987e),.13); }
		return mix(timber(p,ink(0xb78553),2.0),ink(0x688c87),rule(p.x*3.0,.035));
	}
	if (item == 6) {
		if (!b) { return ashlar(p,vec2(6,1),aqua,ivory,.0); }
		return mix(timber(p,ink(0xab7b53),1.0),ivory,band(fract(p.x*2.0),.45,.055));
	}
	if (item == 7) { return b ? resort_tile(p,true) : timber(p,ink(0xc0925e),8.0); }
	if (item == 8) {
		if (!b) { return mix(timber(p,ink(0x936c4a),1.0),rope(p),band(p.y,.5,.28)); }
		return mix(enamel(p,ivory,aqua),aqua,rule(p.x*2.0,.046));
	}
	if (item == 9) {
		vec3 c = b ? timber(p,ink(0xc49e74),8.0) : ivory + grain(p)*.048;
		vec2 bay = vec2(fract(p.x*2.0),p.y);
		c = mix(c,ink(0x21505c),rect(bay,vec2(.5,.51),vec2(.40,.33)));
		c = mix(c,ink(0x3f909e)+.09*bay.y,rect(bay,vec2(.5,.51),vec2(.35,.28)));
		if (!b) {
			float shutter = rect(bay,vec2(.23,.51),vec2(.10,.28))+rect(bay,vec2(.77,.51),vec2(.10,.28));
			c = mix(c,aqua*(.78+.22*smoothstep(.13,.33,fract(p.y*16.0))),shutter);
			return mix(c,ivory,rect(bay,vec2(.5,.85),vec2(.43,.032)));
		}
		float valance = step(bay.y,.29+.045*cos(TURN*bay.x*5.0));
		return mix(c,mix(ivory,ink(0xce634c),step(.5,fract(bay.x*5.0))),valance);
	}
	if (item == 10) { return b ? water(p,ink(0x55bfae),ink(0xc6f5db),false) : water(p,ink(0x147f9f),ink(0x9ee8ed),true); }
	return leaves(p,!b,ink(0x244c35),b ? ink(0x8bb134) : ink(0x95bc4a));
}

vec3 pebble_pocket(vec2 p) {
	vec3 c = mix(sand(p),ink(0xb9aa8d),.48);
	vec2 grid = p*vec2(20,23);
	vec2 id = floor(grid);
	float size = hash_cell(id+8.0);
	vec2 q = fract(grid)-(.34+.31*vec2(hash_cell(id+5.0),hash_cell(id+91.0)));
	q.x += q.y*(size-.5)*.85;
	float dist = length(q*vec2(.74,1.2));
	float pocket = noise_at(p,vec2(4,4))+.16*noise_at(p,vec2(11));
	float radius = (.105+.26*size)*smoothstep(.46,.69,pocket);
	float pebble = 1.0-smoothstep(radius-.014,radius+.009,dist);
	vec3 stone = mix(ink(0x887f74),ink(0xe2d8bf),hash_cell(id+29.0));
	stone += .045*smoothstep(.015,.13,radius-dist)+grain(p)*.058;
	return mix(c,stone,pebble*step(.025,radius));
}

vec3 shell_cap(vec2 p) {
	vec3 c = ink(0xd9cbb1)+grain(p)*.12;
	vec2 grid = p*vec2(45,12);
	vec2 id = floor(grid);
	float seed = hash_cell(id+.43);
	vec2 q = fract(grid)-vec2(.42,.53);
	float chip = abs(q.x+q.y*(seed-.5))*.80+abs(q.y);
	float mask = (1.0-smoothstep(.14,.25,chip))*step(.52,seed);
	c=mix(c,mix(ink(0x809e9c),ink(0xf8e9cd),hash_cell(id+1.0)),mask);
	return mix(c,ink(0x938976),rule(p.x*2.0,.003));
}

vec3 breeze_block(vec2 p) {
	vec3 c = ashlar(p,vec2(4,2),ink(0xe8dfc6),ink(0xb3b19d),.008);
	vec2 q = fract(p*vec2(4,2))-.5;
	// Four pierced lobes surround a solid central web.
	vec2 lobe = abs(q)-vec2(.195,.185);
	float dist = length(vec2(lobe.x+lobe.y,(lobe.x-lobe.y)*.69));
	float cut = 1.0-smoothstep(.14,.165,dist);
	float inner = 1.0-smoothstep(.105,.136,dist);
	c = mix(c,ink(0x799c99),cut);
	return mix(c,mix(ink(0x315f68),ink(0x548589),.38+.30*p.y),inner);
}

vec3 breakers(vec2 p) {
	float swirl = noise_at(p,vec2(4,6)) + .34*noise_at(p,vec2(13,17));
	float front = fract(p.y*3.0 + p.x + .49*swirl + .06*sin(TURN*p.x*3.0));
	float foam = noise_at(p,vec2(28,43));
	vec3 sea = mix(ink(0x238fa0),ink(0x5acbbb),.25+.47*(1.0-front)+.17*swirl);
	float lace = (1.0-smoothstep(.025,.09,abs(foam-.49))) * (1.0-smoothstep(.03,.29,front));
	float lip = (1.0-smoothstep(.018,.095,front))*(.46+.54*foam);
	return mix(sea,ink(0xf4f5df),max(lace*.76,lip))+grain(p)*.033;
}

vec3 dune_grass(vec2 p) {
	vec2 count = vec2(8,7);
	vec2 grid = p*count;
	vec3 c = mix(ink(0x546740),ink(0x859757),noise_at(p,vec2(11,9)));
	for (int y=-1;y<=1;y++) {
		for (int x=-1;x<=1;x++) {
			vec2 off = vec2(float(x),float(y));
			vec2 id = mod(floor(grid)+off,count);
			float seed = hash_cell(id+18.0);
			vec2 foot = .15+.68*vec2(seed,hash_cell(id+39.0));
			vec2 q = fract(grid)-off-foot;
			for (int n=0;n<8;n++) {
				float v = hash_cell(id+vec2(float(n)*7.0,53.0));
				float t = -q.y/(.32+.54*v);
				if (t<=.0 || t>=1.0) { continue; }
				float lean = -.68+1.36*float(n)/7.0+.23*(seed-.5);
				float arc = lean*(.32*t+.68*t*t);
				float blade = 1.0-smoothstep(.015,.038,max(0.0,abs(q.x-arc)-.025*(1.0-t)));
				c = mix(c,mix(ink(0x637b43),ink(0xcac587),.16+.48*v+.23*t),blade);
			}
		}
	}
	return c+grain(p)*.046;
}

vec3 coast_c(vec2 p, int item) {
	if (item==1) { return pebble_pocket(p); }
	if (item==2) {
		float enamel_blue = mod(floor(p.x*6.0),2.0);
		vec3 c = mix(ink(0xeee9d7),ink(0x376995),enamel_blue);
		c = mix(c,ink(0xaab6b7),rule(p.x*6.0,.012));
		return mix(c,ink(0x3a6277),band(abs(p.y-.5),.41,.025))+grain(p)*.035;
	}
	if (item==3) {
		float dip = .42*noise_at(p,vec2(4,4))+.14*noise_at(p,vec2(12,8))+.12*sin(TURN*p.x);
		float bed = fract(p.y*6.0+dip);
		float stripe = floor(p.y*6.0+dip);
		float seam = smoothstep(.012,.07,min(bed,1.0-bed));
		vec3 stratum = mix(ink(0xb68e67),ink(0xdbb890),hash_cell(vec2(mod(stripe,6.0),3.0)));
		stratum += .046*noise_at(p,vec2(14,29)) - .042*band(bed,.30,.034);
		return mix(ink(0x8d745c),stratum,seam)+grain(p)*.083;
	}
	if (item==4) { return shell_cap(p); }
	if (item==6) {
		vec3 c = enamel(p,ink(0x254866),ink(0x738b92));
		vec2 q = vec2(fract(p.x*5.0)-.5,p.y-.5);
		float stud = length(q*vec2(.78,1.0));
		return mix(c,ink(0xd8b96e),1.0-smoothstep(.074,.095,stud));
	}
	if (item==7) {
		vec3 c = ink(0xb9b5a7)+grain(p)*.12;
		float drain = rule(p.y*8.0-abs(p.x-.5)*2.3,.030);
		return mix(c,ink(0x8d8f86),drain*.79+rule(p.y,.005)*.19);
	}
	if (item==8) {
		vec3 c = enamel(p,ink(0xc35944),ink(0x933f39));
		float seam = rule(p.x*2.0,.044);
		c = mix(c,ink(0xb4bfc0),seam);
		return mix(c,ink(0x526774),seam*band(p.y,.50,.058)*rule(p.x*2.0,.012));
	}
	if (item==9) { return breeze_block(p); }
	if (item==10) { return breakers(p); }
	return dune_grass(p);
}

vec3 horizon(vec2 p, int variant) {
	vec3 zenith = ink(variant==0 ? 0x2459a4 : (variant==1 ? 0x457aa3 : 0x3384b4));
	vec3 haze = ink(variant==0 ? 0x99d7e9 : (variant==1 ? 0xc1d9d4 : 0xb4e6e2));
	vec3 c = mix(zenith,haze,pow(p.y,.89));
	vec2 cloud_pos = p + vec2(.026*(noise_at(p,vec2(9,6))-.5),0);
	vec2 scale = variant==2 ? vec2(6,20) : vec2(7,4);
	float cloud = noise_at(cloud_pos,scale)*.58 + noise_at(cloud_pos+vec2(.25,.13),scale*2.0)*.27 + noise_at(p,scale*4.0)*.15;
	float altitude = variant==0 ? .52 : (variant==1 ? .69 : .31);
	float thickness = variant==2 ? .17 : .35;
	float density = cloud - .54*pow(abs(p.y-altitude)/thickness,2.0);
	vec3 mist = mix(ink(variant==2 ? 0xc2e7e5 : 0xb2c8da),ink(0xfff9ea),smoothstep(.42,.73,cloud+.12*(altitude-p.y)));
	c = mix(c,mist,smoothstep(.37,variant==2 ? .68 : .52,density));
	float distance_hill = noise_at(vec2(p.x,.3),vec2(6,1))+.62*noise_at(vec2(p.x,.8),vec2(11,1));
	float ridge = .885-.17*smoothstep(.64,1.35,distance_hill);
	if (variant==1) { ridge -= .077*smoothstep(.50,1.1,distance_hill); }
	if (variant==2) { ridge += .067; }
	if (p.y>ridge) {
		float foliage = noise_at(p,vec2(49,14));
		c=mix(ink(0x367e79),ink(0x78a785),.25+.44*foliage);
	}
	float ocean = .912;
	if (p.y>ocean) { c=mix(ink(0x479da7),ink(0x89c6c4),.32+.49*(1.0-smoothstep(ocean,1.0,p.y))); }
	return c;
}

vec3 upper_grass(vec2 p, int variant) {
	// Bed colour establishes the broad green at play distance. Local tufts supply the blade detail.
	float growth = noise_at(p,vec2(5,7))*.65 + noise_at(p,vec2(14,11))*.35;
	vec3 shadow = ink(variant==0 ? 0x427336 : (variant==1 ? 0x718342 : 0x3c7345));
	vec3 sun = ink(variant==0 ? 0x8abc4b : (variant==1 ? 0xb8bd6e : 0x8bac65));
	vec3 c = mix(shadow,sun,.22+.37*growth)+grain(p)*.13;
	vec2 count = variant==1 ? vec2(12,13) : vec2(18,17);
	vec2 grid = p*count;
	for (int y=-1;y<=1;y++) {
		for (int x=-1;x<=1;x++) {
			vec2 off=vec2(float(x),float(y));
			vec2 id=mod(floor(grid)+off,count);
			float seed=hash_cell(id+17.0);
			vec2 base=.10+.8*vec2(seed,hash_cell(id+77.0));
			vec2 q=fract(grid)-off-base;
			float wind=(seed-.5)*1.05 + .47*sin(TURN*noise_at((id+.5)/count,vec2(5,4)));
			vec2 tuft=vec2(cos(wind)*q.x+sin(wind)*q.y,-sin(wind)*q.x+cos(wind)*q.y);
			for (int blade=0;blade<7;blade++) {
				float n=hash_cell(id+vec2(9.0*float(blade),40.0));
				float t=-tuft.y/(.30+.79*n);
				if (t<=.0 || t>=1.0) { continue; }
				float lean=(float(blade)/6.0-.5)*1.33+.18*(seed-.5);
				float x_at=lean*(.12+.55*t+.33*t*t);
				float side=tuft.x-x_at;
				float width=(variant==2 ? .085 : .063)*(.45+.55*sin(3.14159*t))*(1.0-t*.7);
				float leaf=1.0-smoothstep(width-.01,width+.011,abs(side));
				vec3 tint=mix(shadow,sun,.32+.36*n+.20*t+.09*step(.0,side));
				c=mix(c,tint,leaf*(variant==1 ? .90 : .80));
			}
		}
	}
	if (variant==1) { c=mix(c,sand(p)*.93,smoothstep(.60,.76,growth)*.86); }
	if (variant==2) {
		float outcrop=smoothstep(.65,.79,growth + .08*noise_at(p,vec2(22)));
		c=mix(c,rock(p,vec2(5,7),ink(0xa39d80),ink(0xd5c9aa),true),outcrop*.92);
	}
	return c;
}

