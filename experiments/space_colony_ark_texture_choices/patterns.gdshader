shader_type canvas_item;
render_mode unshaded;

// Original flat colour studies. Shape coordinates follow the long axis of each strip.
uniform int role = 1;
uniform int variant = 0;
const vec3 INK = vec3(0.075, 0.078, 0.148);
const vec3 MIDNIGHT = vec3(0.104, 0.141, 0.226);
const vec3 GUNMETAL = vec3(0.178, 0.211, 0.314);
const vec3 STEEL = vec3(0.288, 0.350, 0.454);
const vec3 ICE = vec3(0.627, 0.738, 0.824);
const vec3 PURPLE = vec3(0.306, 0.264, 0.416);
const vec3 IRIS = vec3(0.408, 0.363, 0.548);
const vec3 ORCHID = vec3(0.578, 0.448, 0.598);
const vec3 LILAC = vec3(0.645, 0.666, 0.838);
const vec3 CHALK = vec3(0.799, 0.809, 0.923);
const vec3 TURQUOISE = vec3(0.215, 0.423, 0.446);
const vec3 CYAN = vec3(0.235, 0.843, 0.940);
const vec3 GOLD = vec3(0.974, 0.730, 0.209);
const vec3 HONEY = vec3(1.0, 0.865, 0.408);
const vec3 ORANGE = vec3(0.837, 0.379, 0.164);
const vec3 RED = vec3(0.865, 0.263, 0.249);

float cover(float d) { return 1.0 - smoothstep(-0.48, 0.48, d); }
float plate_sd(vec2 p, vec2 half_size, float cut) {
	vec2 q = abs(p) - half_size;
	return max(max(q.x,q.y), (q.x+q.y+cut)*0.707107);
}
float plate(vec2 p, vec2 center, vec2 half_size, float cut) {
	return cover(plate_sd(p-center, half_size, cut));
}
float outline(vec2 p, vec2 center, vec2 half_size, float cut, float width) {
	return cover(abs(plate_sd(p-center, half_size, cut))-width);
}
float stripe(float v, float center, float width) { return cover(abs(v-center)-width); }
float disk(vec2 p, float radius) { return cover(length(p)-radius); }
float stroke(vec2 p, vec2 a, vec2 b, float w) {
	vec2 v = b-a;
	return cover(length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.0,1.0))-w);
}
float run4(vec2 p, vec2 a, vec2 b, vec2 c, vec2 d, float w) {
	return max(max(stroke(p,a,b,w),stroke(p,b,c,w)),stroke(p,c,d,w));
}
float chevron(vec2 p, float width, float thickness) {
	return stroke(vec2(p.x,abs(p.y)),vec2(-width*0.65,width),vec2(width*0.35,0.0),thickness);
}
float screw(vec2 p) { return disk(p,2.4)*(1.0-0.7*stripe(p.x+p.y,0.0,0.6)); }
float grille(vec2 p, vec2 center, vec2 half_size) {
	return plate(p,center,half_size,2.0)*stripe(mod(p.x+0.30*p.y,7.0),3.5,1.4);
}

// A milled circuit-like channel. The offset return and fork leave broad plate faces between runs.
float channel(vec2 p) {
	float a = run4(p,vec2(6,30),vec2(29,30),vec2(43,16),vec2(79,16),3.6);
	float b = run4(p,vec2(18,105),vec2(18,78),vec2(36,60),vec2(64,60),4.2);
	float c = run4(p,vec2(111,55),vec2(84,55),vec2(66,73),vec2(47,73),2.8);
	float d = run4(p,vec2(83,116),vec2(61,116),vec2(49,104),vec2(32,104),1.8);
	float fork = run4(p,vec2(42,60),vec2(57,45),vec2(70,45),vec2(76,39),2.0);
	float side = run4(p,vec2(104,108),vec2(104,80),vec2(113,71),vec2(113,64),2.0);
	float corner = run4(p,vec2(12,48),vec2(27,48),vec2(40,35),vec2(50,35),1.8);
	return max(max(max(a,b),max(c,d)),max(fork,max(side,corner)));
}

vec3 milled_deck(vec2 uv) {
	vec2 p = mod(uv*256.0,128.0);
	bool mirror = mod(floor(uv.x*2.0)+floor(uv.y*2.0),2.0)>0.5;
	if (mirror) { p = vec2(128.0)-p; }
	vec3 c = mix(IRIS,LILAC,plate(p,vec2(64),vec2(62,63),6.0));
	float insert = plate(p,vec2(60,79),vec2(37,19),12.0);
	c = mix(c,mix(LILAC,CHALK,0.19),insert);
	c = mix(c,CHALK,0.52*outline(p,vec2(64),vec2(58,59),7.0,1.0));
	c = mix(c,mix(LILAC,IRIS,0.72),channel(p));
	c = mix(c,CHALK,0.92*channel(p-vec2(2.5,-2.3)));
	c = mix(c,mix(IRIS,LILAC,0.53),grille(p,vec2(76,103),vec2(9,3)));
	return mix(c,IRIS,0.65*screw(p-vec2(105,22)));
}

vec3 night_deck(vec2 uv) {
	vec2 p = uv*256.0;
	vec3 c = mix(MIDNIGHT,GUNMETAL,plate(p,vec2(128),vec2(126,122),18.0));
	c = mix(c,mix(GUNMETAL,STEEL,0.46),outline(p,vec2(128),vec2(117,112),19.0,1.3));
	vec2 mirrored = vec2(min(p.x,256.0-p.x),p.y);
	float seam = run4(mirrored,vec2(0,83),vec2(45,83),vec2(60,68),vec2(60,41),1.3);
	c = mix(c,MIDNIGHT,seam);
	float joint = run4(mirrored,vec2(40,182),vec2(60,202),vec2(96,202),vec2(110,216),1.7);
	c = mix(c,STEEL,0.57*joint);
	c = mix(c,INK,grille(mirrored,vec2(29,153),vec2(10,24)));
	c = mix(c,INK,plate(p,vec2(128,239),vec2(68,6),4.0));
	float ticks = plate(p,vec2(128,239),vec2(64,2.3),2.0)*step(4.0,mod(p.x,32.0));
	return mix(c,CYAN,ticks);
}

vec3 floor_trim(vec2 p) {
	vec2 q = vec2(mod(p.x,192.0),p.y);
	if (variant == 0) {
		vec3 c = mix(PURPLE,ORCHID,plate(q,vec2(96,30),vec2(95,24),4.0));
		c = mix(c,INK,stripe(p.y,54.0,3.0));
		c = mix(c,GOLD,stripe(p.y,60.0,2.0));
		c = mix(c,INK,chevron(q-vec2(94,30),14.0,4.0));
		c = mix(c,RED,chevron(q-vec2(94,30),12.0,1.7));
		c = mix(c,PURPLE,grille(q,vec2(27,30),vec2(15,7)));
		return mix(c,LILAC,screw(q-vec2(174,15)));
	}
	vec3 c = mix(INK,GUNMETAL,plate(q,vec2(96,31),vec2(95,27),6.0));
	c = mix(c,STEEL,stripe(p.y,54.0,2.5));
	c = mix(c,MIDNIGHT,plate(q,vec2(96,25),vec2(83,11),8.0));
	c = mix(c,CYAN,plate(q,vec2(96,25),vec2(63,3),3.0));
	return mix(c,ICE,plate(q,vec2(23,25),vec2(3,4),1.0));
}

vec3 iris_hatch(vec2 p) {
	vec3 c = mix(INK,PURPLE,disk(p,55.0));
	c = mix(c,IRIS,cover(abs(length(p)-48.0)-3.0));
	c = mix(c,MIDNIGHT,disk(p,40.0));
	float angle = atan(p.y,p.x+0.0001);
	float sector = mod(angle+3.141593,1.047198)-0.523599;
	vec2 blade = vec2(cos(sector),sin(sector))*length(p);
	c = mix(c,IRIS,disk(p,37.0)*smoothstep(-1.0,1.0,blade.y+blade.x*0.43-3.5));
	c = mix(c,INK,disk(p,15.0));
	c = mix(c,TURQUOISE,cover(abs(length(p)-11.0)-2.0));
	return mix(c,GOLD,disk(p,4.8));
}

vec3 walls(vec2 p) {
	if (variant == 0) {
		vec3 c = mix(INK,PURPLE,plate(p,vec2(192,80),vec2(190,76),11.0));
		c = mix(c,IRIS,plate(p,vec2(240,73),vec2(131,51),21.0));
		c = mix(c,PURPLE,outline(p,vec2(238,72),vec2(115,40),15.0,2.0));
		c = mix(c,PURPLE,run4(p,vec2(140,91),vec2(189,91),vec2(222,58),vec2(293,58),3.8));
		c = mix(c,INK,grille(p,vec2(330,89),vec2(18,9)));
		c = mix(c,TURQUOISE,stripe(p.y,135.0,6.0));
		c = mix(c,iris_hatch(p-vec2(76,72)),disk(p-vec2(76,72),56.0));
		return mix(c,LILAC,0.75*screw(p-vec2(350,37)));
	}
	vec2 q = vec2(mod(p.x,192.0),p.y);
	vec3 c = mix(MIDNIGHT,GUNMETAL,plate(q,vec2(96,77),vec2(94,71),8.0));
	c = mix(c,INK,plate(q,vec2(95,82),vec2(72,43),11.0));
	c = mix(c,STEEL,run4(q,vec2(7,130),vec2(35,130),vec2(98,35),vec2(184,35),8.0));
	c = mix(c,ICE,stroke(q,vec2(36,120),vec2(81,52),2.8));
	c = mix(c,TURQUOISE,stripe(p.y,144.0,5.0));
	c = mix(c,CYAN,plate(q,vec2(151,111),vec2(11,3),2.0));
	return mix(c,STEEL,grille(q,vec2(135,75),vec2(17,13)));
}

vec3 cap(vec2 p) {
	vec2 q = vec2(mod(p.x,192.0),p.y);
	if (variant == 0) {
		vec3 c = mix(PURPLE,IRIS,plate(q,vec2(96,25),vec2(95,22),7.0));
		c = mix(c,LILAC,0.50*stripe(p.y,7.0,2.0));
		c = mix(c,INK,stripe(p.y,48.0,6.0));
		c = mix(c,TURQUOISE,plate(q,vec2(96,49),vec2(72,7),5.0));
		c = mix(c,PURPLE,plate(q,vec2(96,27),vec2(23,3),2.0));
		return mix(c,ORCHID,screw(q-vec2(23,17)));
	}
	vec3 c = mix(MIDNIGHT,STEEL,stripe(p.y,29.0,21.0));
	c = mix(c,GUNMETAL,stripe(p.y,43.0,4.0));
	c = mix(c,INK,plate(q,vec2(96,32),vec2(23,27),8.0));
	c = mix(c,ICE,plate(q,vec2(96,30),vec2(15,26),5.0));
	return mix(c,GUNMETAL,plate(q,vec2(96,31),vec2(7,3),2.0));
}

vec3 upper_deck(vec2 uv) {
	vec2 p = uv*256.0;
	if (variant == 0) {
		vec3 c = mix(PURPLE,IRIS,plate(p,vec2(128),vec2(126),13.0));
		c = mix(c,ORCHID,outline(p,vec2(128),vec2(105),29.0,2.0));
		float hatch = plate_sd(p-vec2(128),vec2(71),39.0);
		c = mix(c,PURPLE,cover(hatch));
		c = mix(c,mix(IRIS,LILAC,0.28),cover(hatch+5.0));
		c = mix(c,PURPLE,grille(p,vec2(128,94),vec2(18,6)));
		c = mix(c,IRIS,stroke(p,vec2(93,152),vec2(162,152),2.3));
		return mix(c,LILAC,screw(abs(p-vec2(128))-vec2(91)));
	}
	vec2 q = vec2(mod(p.x,128.0),p.y);
	vec3 c = mix(STEEL,mix(ICE,LILAC,0.4),plate(q,vec2(64,128),vec2(61,126),10.0));
	c = mix(c,ICE*0.85,plate(q,vec2(64,128),vec2(55,79),9.0));
	c = mix(c,STEEL,outline(q,vec2(64,128),vec2(53,76),8.0,1.2));
	c = mix(c,GUNMETAL,plate(q,vec2(64,34),vec2(21,2),1.0));
	return mix(c,STEEL,grille(q,vec2(64,222),vec2(18,4)));
}

vec3 upper_trim(vec2 p) {
	vec2 q = vec2(mod(p.x,192.0),p.y);
	if (variant == 0) {
		vec3 c = mix(PURPLE,IRIS,plate(q,vec2(96,31),vec2(94,28),4.0));
		c = mix(c,TURQUOISE,stripe(p.y,47.0,6.0));
		c = mix(c,INK,plate(q,vec2(96,22),vec2(30,9),4.0));
		float panes = plate(q,vec2(96,22),vec2(24,5),2.0)*step(3.0,mod(q.x,17.0));
		return mix(c,HONEY,panes);
	}
	vec3 c = mix(INK,GUNMETAL,plate(q,vec2(96,30),vec2(95,26),6.0));
	float step_line = run4(q,vec2(0,39),vec2(63,39),vec2(78,24),vec2(112,24),2.3);
	step_line = max(step_line,run4(q,vec2(112,24),vec2(136,24),vec2(151,39),vec2(192,39),2.3));
	c = mix(c,ICE,step_line);
	return mix(c,CYAN,plate(q,vec2(106,38),vec2(16,2),1.5));
}

vec3 ramp(vec2 uv) {
	vec2 p = uv*256.0;
	if (variant == 0) {
		vec3 c = milled_deck(vec2(abs(uv.x-0.5),uv.y));
		float x = abs(p.x-128.0);
		c = mix(c,PURPLE,cover(x-14.0));
		c = mix(c,INK,cover(x-9.0));
		c = mix(c,IRIS,grille(p,vec2(128),vec2(7,130)));
		return mix(c,LILAC,0.4*stripe(x,12.0,1.0));
	}
	vec2 q = vec2(p.x,mod(p.y,64.0));
	vec3 c = mix(MIDNIGHT,GUNMETAL,plate(q,vec2(128,31),vec2(125,29),7.0));
	float tread = stripe(q.y,26.0+0.13*abs(p.x-128.0),2.3);
	c = mix(c,STEEL,tread*plate(q,vec2(128,35),vec2(96,21),2.0));
	c = mix(c,INK,stripe(q.y,61.0,2.0));
	return mix(c,CYAN,plate(q,vec2(15,32),vec2(2.5,12),2.0));
}

vec3 guards(vec2 p) {
	if (variant == 0) {
		vec3 c = mix(INK,vec3(0.52,0.24,0.65),stripe(p.y,15.0,11.0));
		c = mix(c,vec3(0.74,0.46,0.80),stripe(p.y,9.0,2.0));
		c = mix(c,ORANGE,stripe(p.y,40.0,16.0));
		c = mix(c,vec3(1.0,0.84,0.18),stripe(p.y,38.0,11.0));
		c = mix(c,HONEY,stripe(p.y,34.0,3.0));
		vec2 q = vec2(mod(p.x+96.0,192.0),p.y);
		c = mix(c,PURPLE,plate(q,vec2(96,32),vec2(8,30),4.0));
		return mix(c,IRIS,plate(q,vec2(96,30),vec2(4,22),2.0));
	}
	vec2 q = vec2(mod(p.x,192.0),p.y);
	vec3 c = mix(INK,GUNMETAL,plate(q,vec2(96,32),vec2(91,26),12.0));
	c = mix(c,STEEL,outline(q,vec2(96,32),vec2(86,22),10.0,1.6));
	c = mix(c,ICE,plate(q,vec2(98,21),vec2(61,5),5.0));
	c = mix(c,CYAN,plate(q,vec2(98,38),vec2(49,3),3.0));
	return mix(c,STEEL,screw(q-vec2(21,33)));
}

vec3 facade(vec2 p) {
	if (variant == 0) {
		vec2 q = vec2(mod(p.x,192.0),p.y);
		vec3 c = mix(PURPLE,IRIS,plate(q,vec2(96,78),vec2(94,75),6.0));
		c = mix(c,PURPLE,plate(q,vec2(96,68),vec2(82,49),9.0));
		c = mix(c,INK,plate(q,vec2(96,68),vec2(73,40),5.0));
		vec2 grid = (q-vec2(28,34))/vec2(15,13);
		vec2 cell = floor(grid);
		float lit = step(0.31,fract(sin(dot(cell+floor(p.x/192.0),vec2(42.7,81.3)))*1324.5));
		float aperture = plate(fract(grid)*vec2(15,13),vec2(7,6),vec2(5,3.5),1.0);
		vec3 lamp = mix(GOLD,HONEY,mod(cell.x+cell.y,3.0)*0.46);
		c = mix(c,mix(GUNMETAL,lamp,lit),plate(q,vec2(95.5,67),vec2(67.5,33),1.0)*aperture);
		c = mix(c,TURQUOISE,stripe(p.y,134.0,6.0));
		return mix(c,PURPLE,grille(q,vec2(96,146),vec2(43,4)));
	}
	vec3 c = mix(MIDNIGHT,GUNMETAL,plate(p,vec2(192,80),vec2(190,78),8.0));
	c = mix(c,INK,plate(p,vec2(192,81),vec2(151,49),24.0));
	vec2 q = vec2(abs(p.x-192.0),p.y);
	float ribs = run4(q,vec2(148,151),vec2(148,62),vec2(119,33),vec2(33,33),11.0);
	c = mix(c,ICE,ribs);
	c = mix(c,STEEL,run4(q,vec2(166,158),vec2(166,57),vec2(126,17),vec2(42,17),6.0));
	c = mix(c,TURQUOISE,plate(q,vec2(86,79),vec2(33,17),8.0));
	c = mix(c,CYAN,plate(q,vec2(86,76),vec2(28,10),5.0));
	c = mix(c,GUNMETAL,stripe(q.x,86.0,2.0)*plate(q,vec2(86,76),vec2(28,11),4.0));
	return mix(c,STEEL,grille(q,vec2(60,112),vec2(27,6)));
}

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f *= f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+1.0),f.x),f.y);
}
float terrain_noise(vec2 p) {
	return 0.56*noise2(p)+0.28*noise2(p*2.06+17.0)+0.16*noise2(p*4.13-31.0);
}
vec3 rock(vec2 uv) {
	// The lattice seed wraps in both axes, including the neighbouring cells outside the tile.
	float count = variant == 0 ? 5.0 : 4.0;
	vec2 warp = vec2(sin(TAU*(uv.y+0.15*sin(TAU*uv.x))),cos(TAU*(uv.x+uv.y)));
	vec2 grid = uv*count + warp*(variant == 0 ? 0.18 : 0.09);
	vec2 tile = floor(grid);
	float nearest = 10.0;
	float second = 10.0;
	float seed = 0.0;
	vec2 delta = vec2(0.0);
	for (int y=-1;y<=1;y++) {
		for (int x=-1;x<=1;x++) {
			vec2 id = tile+vec2(float(x),float(y));
			vec2 wrapped = mod(id,count);
			float a = hash21(wrapped+10.0);
			vec2 jitter = vec2(a,hash21(wrapped+31.0));
			vec2 offset = grid-id-mix(vec2(0.16),vec2(0.84),jitter);
			float dist = length(offset);
			if (dist<nearest) {
				second=nearest; nearest=dist; delta=offset; seed=a;
			} else {
				second=min(second,dist);
			}
		}
	}
	if (variant == 0) {
		vec3 c = mix(vec3(0.244,0.301,0.327),vec3(0.425,0.500,0.505),seed);
		c *= 0.92+0.08*step(delta.x,-0.32*delta.y);
		c = mix(c,vec3(0.227,0.275,0.299),0.55*(1.0-smoothstep(0.011,0.038,second-nearest)));
		return c;
	}
	float bedding = fract(uv.y*4.0+uv.x+0.18*sin(TAU*uv.x)+0.055*sin(TAU*(3.0*uv.x+uv.y)));
	vec3 c = mix(vec3(0.392,0.348,0.322),vec3(0.498,0.444,0.387),
		0.33*seed + 0.67*smoothstep(0.05,0.70,bedding));
	c = mix(c,vec3(0.315,0.294,0.282),0.65*(1.0-smoothstep(0.005,0.075,bedding)));
	float radius = mix(0.06,0.27,seed);
	float distance_to_rim = length(delta*vec2(0.93,1.14))+0.13*abs(delta.x+delta.y)-radius;
	c = mix(c,vec3(0.516,0.463,0.412),1.0-smoothstep(0.012,0.035,abs(distance_to_rim)));
	c = mix(c,vec3(0.285,0.266,0.264),1.0-smoothstep(-0.035,0.0,distance_to_rim));
	return mix(c,vec3(0.357,0.322,0.304),1.0-smoothstep(-0.087,-0.058,distance_to_rim+0.018*delta.y));
}

vec3 orbit(vec2 p) {
	vec2 starcell = floor(p/13.0);
	vec2 starpos = vec2(hash21(starcell+6.0),hash21(starcell+49.0))*9.0+2.0;
	float stars = disk(mod(p,13.0)-starpos,0.35+0.55*hash21(starcell+4.0))*step(0.76,hash21(starcell));
	vec3 sky = mix(vec3(0.032,0.039,0.095),vec3(0.090,0.104,0.191),
		terrain_noise(p*0.013)*exp(-abs(p.y-149.0+0.28*p.x)*0.022));
	sky = mix(sky,vec3(0.70,0.78,0.90),stars);
	vec2 center = variant == 0 ? vec2(143.0,87.0) : vec2(180.0,618.0);
	float radius = variant == 0 ? 75.0 : 531.0;
	vec2 surface = (p-center)/radius;
	float rim = length(p-center)-radius;
	vec3 air = variant == 0 ? vec3(0.38,0.83,0.97) : vec3(0.38,0.66,0.96);
	sky = mix(sky,air,0.65*exp(-abs(rim)*0.44));
	float z = sqrt(max(0.0,1.0-dot(surface,surface)));
	vec2 coord = vec2(atan(surface.x,max(0.001,z)),asin(clamp(surface.y,-1.0,1.0)));
	vec2 map = coord*3.15+vec2(7.6,2.8);
	float land = terrain_noise(map+0.64*vec2(noise2(map*2.0),noise2(map*2.0+6.0)));
	vec3 water = mix(vec3(0.045,0.238,0.487),vec3(0.115,0.437,0.694),smoothstep(0.26,0.52,land));
	vec3 continents = mix(vec3(0.173,0.493,0.481),vec3(0.526,0.667,0.618),smoothstep(0.53,0.69,land));
	vec3 earth = mix(water,continents,smoothstep(0.510,0.531,land));
	vec2 storm = map-vec2(7.0,2.8);
	float twist = 0.95*exp(-dot(storm,storm)*0.85);
	storm = mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*storm;
	float cloud = terrain_noise(vec2(storm.x*2.30,storm.y*4.30+0.65*sin(storm.x*1.8))+29.0);
	float cloud_cover = smoothstep(0.48,0.68,cloud)*smoothstep(0.24,0.56,noise2(map*0.72+19.0));
	earth = mix(earth,vec3(0.88,0.93,0.96),0.93*cloud_cover);
	earth *= variant == 0 ? 0.85+0.15*z : 0.64+0.25*z;
	earth = mix(earth,air,0.7*pow(1.0-z,4.5));
	earth = mix(earth,vec3(0.80,0.92,1.0),0.6*exp(-abs(rim)*0.7));
	return mix(sky,earth,cover(rim));
}

void fragment() {
	vec2 strip = UV*vec2(384.0,64.0);
	vec2 module = UV*vec2(384.0,160.0);
	vec3 colour;
	switch (role) {
		case 1: colour = variant == 0 ? milled_deck(UV) : night_deck(UV); break;
		case 2: colour = floor_trim(strip); break;
		case 3: colour = walls(module); break;
		case 4: colour = cap(strip); break;
		case 5: colour = upper_deck(UV); break;
		case 6: colour = upper_trim(strip); break;
		case 7: colour = ramp(UV); break;
		case 8: colour = guards(strip); break;
		case 9: colour = facade(module); break;
		case 10: colour = rock(UV); break;
		default: colour = orbit(UV*vec2(480.0,176.0)); break;
	}
	COLOR = vec4(colour,1.0);
}
