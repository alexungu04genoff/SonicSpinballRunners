shader_type canvas_item;
render_mode unshaded;

uniform int role = 1;

// Coordinates are in native albedo pixels. X follows the run of every strip.
const vec3 INK = vec3(27, 31, 51) / 255.0;
const vec3 NAVY = vec3(41, 49, 74) / 255.0;
const vec3 INDIGO = vec3(62, 74, 106) / 255.0;
const vec3 SLATE = vec3(86, 97, 124) / 255.0;
const vec3 PLUM = vec3(68, 51, 84) / 255.0;
const vec3 VIOLET = vec3(109, 88, 132) / 255.0;
const vec3 LILAC = vec3(197, 165, 208) / 255.0;
const vec3 GREEN = vec3(46, 99, 91) / 255.0;
const vec3 JADE = vec3(76, 130, 113) / 255.0;
const vec3 BRONZE = vec3(121, 82, 50) / 255.0;
const vec3 BRASS = vec3(197, 143, 73) / 255.0;
const vec3 GOLD = vec3(226, 181, 111) / 255.0;
const vec3 IVORY = vec3(227, 213, 181) / 255.0;
const vec3 SILVER = vec3(164, 174, 180) / 255.0;

float mask(float d) { return 1.0 - smoothstep(-0.85, 0.85, d); }
float band(float x, float center, float radius) { return mask(abs(x-center)-radius); }
float cycle(float x, float width) { return mod(x + 0.5*width, width) - 0.5*width; }
float cut_plate(vec2 p, vec2 half_size, float cut) {
	vec2 d = abs(p) - half_size;
	return mask(max(max(d.x, d.y), (d.x + d.y + cut) * 0.707107));
}
float pin(vec2 p, float radius) { return mask(length(p) - radius); }
float hash_cell(float index) { return fract(sin(index * 19.47 + 3.1) * 1951.13); }

// Slotted pins, rolled collars and narrow gasket lines recur at a common scale.
vec3 fastener(vec3 c, vec2 p, float r, vec3 alloy) {
	c = mix(c, mix(alloy, INK, 0.45), pin(p, r));
	c = mix(c, alloy, pin(p, r-1.3));
	return mix(c, mix(alloy, INK, 0.55), cut_plate(vec2((p.x+p.y)*0.7071,(p.y-p.x)*0.7071), vec2(r*0.52,0.65), 0.5));
}

vec3 floor_plates(vec2 p) {
	float row = floor(p.y / 128.0);
	float sx = p.x + 128.0*row;
	vec2 q = vec2(cycle(sx-128.0,256.0), cycle(p.y-64.0,128.0));
	float panel_id = mod(floor(sx/256.0),2.0) + 2.0*mod(row,4.0);
	vec3 enamel = mix(INDIGO, SLATE, 0.10 + 0.15*hash_cell(panel_id));
	vec3 c = mix(NAVY, mix(INDIGO, NAVY, 0.42), cut_plate(q, vec2(126,62),9.0));
	c = mix(c, enamel, cut_plate(q,vec2(123,59),8.0));
	vec2 key = abs(q)-vec2(97,46);
	c = mix(c, mix(NAVY,BRONZE,0.4), cut_plate(key,vec2(15,3.8),2.0));
	c = mix(c, mix(BRASS,SLATE,0.29), cut_plate(key,vec2(11.8,2.4),1.2));
	c = mix(c, mix(enamel,NAVY,0.48), band(abs(key.x),7.3,0.8)*band(key.y,0.0,2.4));
	float scribe = band(abs(q.y),50.0,0.8) * band(q.x,0.0,67.0);
	return mix(c, mix(enamel,NAVY,0.24), scribe);
}

vec3 slotted_curb(vec2 p) {
	float x = cycle(p.x-64.0,128.0);
	vec3 face = mix(BRASS,GOLD,0.80 + 0.10*cos(TAU*floor(p.x/128.0)/4.0));
	vec3 c = mix(BRONZE,face,band(p.y,32.0,26.5));
	c = mix(c, BRASS, band(p.y,58.0,3.0));
	c = mix(c, INDIGO, band(p.y,69.0,5.5));
	c = mix(c, mix(BRONZE,BRASS,0.50), band(abs(x),62.0,1.3));
	vec2 slot = vec2(cycle(x+37.0,13.0), p.y-33.0);
	float three = band(x,-24.0,18.5);
	c = mix(c, BRASS, cut_plate(slot,vec2(4.5,12.0),3.1)*three);
	c = mix(c, mix(BRONZE,INK,0.42), cut_plate(slot,vec2(3.0,10.4),2.2)*three);
	return fastener(c,vec2(x-43.0,p.y-33.0),3.3,BRASS);
}

vec3 return_pipes(vec2 p) {
	vec2 q = p-vec2(256,96);
	vec3 c = mix(NAVY,INDIGO,cut_plate(q,vec2(253,93),11.0));
	c = mix(c,mix(INDIGO,SLATE,0.15),cut_plate(q,vec2(249,89),10.0));
	vec2 grille = p-vec2(434,97);
	c = mix(c,NAVY,cut_plate(grille,vec2(41,65),8.0));
	c = mix(c,mix(NAVY,SLATE,0.46),cut_plate(grille,vec2(30,52),5.0));
	c = mix(c,NAVY,cut_plate(vec2(grille.x,cycle(grille.y,12.0)),vec2(22,2.9),2.3)*band(grille.y,0.0,43.0));
	vec2 bend = p-vec2(310,96);
	float pipe = bend.x>0.0 ? abs(length(bend)-45.0) : length(vec2(max(-bend.x-271.0,0.0),abs(bend.y)-45.0));
	vec2 seat = vec2(p.x-47.0,abs(bend.y)-45.0);
	c = mix(c,SLATE,cut_plate(seat,vec2(21,24),6.0));
	c = mix(c,NAVY,cut_plate(seat,vec2(16,19),5.0));
	c = mix(c,BRONZE,mask(pipe-13.8));
	c = mix(c,BRASS,mask(pipe-11.4));
	float clamp_x = min(abs(p.x-52.0),abs(p.x-240.0));
	vec2 clamp_p = vec2(clamp_x,abs(bend.y)-45.0);
	c = mix(c,BRONZE,cut_plate(clamp_p,vec2(10,17),3.0));
	c = mix(c,GOLD,cut_plate(clamp_p,vec2(7.5,15),2.5));
	c = mix(c,mix(BRASS,BRONZE,0.44),band(clamp_x,4.0,0.9)*band(clamp_p.y,0.0,14.0));
	return fastener(c,abs(q)-vec2(235,77),3.8,SLATE);
}

vec3 coping(vec2 p) {
	float x = cycle(p.x,128.0);
	vec3 c = mix(BRONZE,BRASS,band(p.y,25.0,23.0));
	c = mix(c,GOLD,band(p.y,9.0,4.8));
	c = mix(c,mix(BRASS,BRONZE,0.58),band(p.y,46.0,1.1));
	c = mix(c,NAVY,band(p.y,62.0,8.0));
	c = mix(c,mix(SLATE,NAVY,0.53),band(p.y,62.0,1.4));
	vec2 saddle = vec2(x,p.y-40.0);
	c = mix(c,BRONZE,cut_plate(saddle,vec2(18,38),8.0));
	c = mix(c,GOLD,cut_plate(saddle,vec2(14,34),7.0));
	c = mix(c,BRASS,cut_plate(saddle,vec2(9.2,28),5.0));
	return fastener(c,vec2(x,abs(saddle.y)-20.0),3.8,GOLD);
}

vec3 hatch(vec2 p) {
	vec2 q = p-vec2(256);
	vec3 c = mix(PLUM,mix(PLUM,VIOLET,0.53),cut_plate(q,vec2(252),24.0));
	c = mix(c,mix(PLUM,VIOLET,0.78),cut_plate(q,vec2(197,154),44.0));
	c = mix(c,mix(PLUM,INK,0.42),cut_plate(q,vec2(190,147),42.0));
	vec3 paint = mix(VIOLET,SLATE,0.31);
	c = mix(c,paint,cut_plate(q,vec2(185,142),40.0));
	c = mix(c,mix(paint,LILAC,0.13),cut_plate(q,vec2(172,130),38.0));
	vec2 pull = q-vec2(0,94);
	c = mix(c,PLUM,cut_plate(pull,vec2(35,9),5.0));
	c = mix(c,mix(SLATE,VIOLET,0.6),cut_plate(pull,vec2(24,3.3),2.0));
	float hinge = cut_plate(abs(q-vec2(0,-141))-vec2(84,0),vec2(17,4.6),2.0);
	c = mix(c,mix(LILAC,SLATE,0.56),hinge);
	return fastener(c,abs(q)-vec2(159,112),4.4,mix(VIOLET,SLATE,0.55));
}

vec3 ivory_keys(vec2 p) {
	float phase = p.x/256.0*7.0;
	float key = mod(floor(phase),7.0);
	float key_x = fract(phase)*(256.0/7.0);
	vec3 ivory = mix(IVORY,GOLD,0.06+0.07*hash_cell(key));
	vec3 c = mix(BRONZE,ivory,band(p.y,41.0,28.5));
	c = mix(c,mix(BRONZE,IVORY,0.28),band(cycle(key_x,256.0/7.0),0.0,1.25)*band(p.y,41.0,29.0));
	// Five shorter inlays per seven-key octave, in groups of two and three.
	float has_inlay = float(key==1.0 || key==2.0 || key==4.0 || key==5.0 || key==6.0);
	vec2 short_key = vec2(key_x-6.0,p.y-26.0);
	c = mix(c,NAVY,has_inlay*cut_plate(short_key,vec2(6.2,15.0),2.0));
	c = mix(c,INDIGO,has_inlay*cut_plate(short_key,vec2(4.3,12.8),1.4));
	c = mix(c,BRASS,band(p.y,7.3,5.3));
	c = mix(c,GOLD,max(band(p.y,10.5,1.6),band(p.y,73.0,2.4)));
	return mix(c,BRONZE,band(cycle(p.x,256.0),0.0,1.0)*band(p.y,7.0,4.0));
}

vec3 cross_treads(vec2 p) {
	float across = abs(p.y-256.0);
	float x = cycle(p.x-64.0,128.0);
	vec2 tread = vec2(x,across);
	vec3 frame = mix(NAVY,GREEN,0.53);
	vec3 c = mix(frame,GREEN,band(across,0.0,215.0));
	c = mix(c,mix(GREEN,JADE,0.30),cut_plate(tread,vec2(52,192),18.0));
	c = mix(c,mix(GREEN,JADE,0.65+0.05*cos(TAU*p.x/512.0)),cut_plate(tread,vec2(48,188),16.0));
	vec2 grooves = vec2(abs(x)-29.0,across-98.0);
	c = mix(c,GREEN,cut_plate(grooves,vec2(2.6,58),2.0));
	c = mix(c,mix(GREEN,JADE,0.36),cut_plate(vec2(x,across-151.0),vec2(6.0,12.0),5.0));
	c = mix(c,JADE,band(across,231.0,3.2));
	return mix(c,mix(frame,GREEN,0.40),band(across,244.0,1.6));
}

vec3 sleeved_rail(vec2 p) {
	float dx = abs(cycle(p.x,256.0));
	float y = p.y-40.0;
	vec3 c = mix(NAVY,BRONZE,band(y,0.0,29.0));
	c = mix(c,BRASS,band(y,0.0,26.5));
	c = mix(c,mix(BRASS,GOLD,0.63),band(y,-1.0,12.0));
	c = mix(c,GOLD,band(abs(y+1.0),12.5,0.9));
	float rings = max(band(dx,92.0,1.0),band(dx,98.0,1.5));
	c = mix(c,BRONZE,rings*band(y,0.0,27.0));
	c = mix(c,INK,cut_plate(vec2(dx,y),vec2(25,36),4.0));
	c = mix(c,SILVER,cut_plate(vec2(dx,y),vec2(21,34),3.5));
	c = mix(c,mix(SLATE,SILVER,0.47),band(dx,16.0,1.8)*band(y,0.0,34.0));
	c = mix(c,SLATE,band(dx,0.0,1.7)*band(y,0.0,34.0));
	return fastener(c,vec2(dx-9.5,abs(y)-21.0),2.8,SILVER);
}

vec3 ribbon_windows(vec2 p) {
	float bay = floor(p.x/256.0);
	vec2 q = vec2(cycle(p.x-128.0,256.0),p.y-112.0);
	vec3 c = mix(PLUM,INK,0.17);
	c = mix(c,mix(PLUM,VIOLET,0.34),cut_plate(q,vec2(119,103),13.0));
	c = mix(c,mix(PLUM,INK,0.36),cut_plate(q-vec2(0,8),vec2(109,85),10.0));
	vec2 cabinet = q-vec2(-20,-4);
	c = mix(c,VIOLET,cut_plate(cabinet,vec2(66,95),9.0));
	c = mix(c,mix(INK,PLUM,0.72),cut_plate(cabinet,vec2(57,82),5.0));
	float row = round(cabinet.y/22.0);
	vec2 pane = vec2(cabinet.x, cabinet.y-row*22.0);
	// A hard count keeps the top and bottom ribbons intact at the module bounds.
	float row_mask = step(abs(row),3.0);
	c = mix(c,INK,row_mask*cut_plate(pane,vec2(49,6.6),2.6));
	vec3 glass = mix(LILAC,vec3(0.879,0.686,0.797),0.31*hash_cell(row+4.0+bay*10.0));
	c = mix(c,glass,row_mask*cut_plate(pane,vec2(46,3.8),1.6));
	c = mix(c,mix(VIOLET,PLUM,0.18),row_mask*band(pane.x,18.0-33.0*bay,1.3)*band(pane.y,0.0,3.8));
	vec2 beacon = q-vec2(72,-2);
	c = mix(c,VIOLET,cut_plate(beacon,vec2(10,49),5.0));
	c = mix(c,vec3(0.945,0.580,0.735),cut_plate(beacon,vec2(4.5,42),3.2));
	c = mix(c,PLUM,band(beacon.y,0.0,1.5)*band(beacon.x,0.0,5.0));
	return mix(c,VIOLET,max(band(p.y,207.0,2.4),band(p.y,214.0,1.3)));
}

vec3 amber_glass(vec2 p) {
	// Repeating pressed-glass ribs vary in thickness. The wrap contains only glass.
	float y = abs(cycle(p.y-6.4,12.8));
	vec3 c = mix(vec3(0.912,0.588,0.271),vec3(1.0,0.836,0.506),smoothstep(0.6,3.6,y));
	c = mix(c,vec3(1.0,0.874,0.577),0.32*smoothstep(3.9,5.8,y));
	float flute = 0.5+0.5*cos(p.x*TAU/64.0);
	return mix(c,vec3(1.0,0.898,0.629),0.16*flute);
}

vec3 organ_pipes(vec2 p) {
	float n = floor(p.x/64.0);
	float x = cycle(p.x-32.0,64.0);
	float top = 20.0 + 17.0*abs(3.5-n);
	vec3 c = mix(NAVY,INDIGO,band(p.y,101.0,78.0));
	c = mix(c,mix(NAVY,SLATE,0.38),band(p.y,119.0,3.1));
	float body = band(x,0.0,17.0)*mask(top-p.y);
	c = mix(c,mix(BRASS,GOLD,0.10+0.08*hash_cell(n)),body);
	vec2 cap = vec2(x,p.y-top);
	c = mix(c,BRONZE,cut_plate(cap,vec2(22,6),2.6));
	c = mix(c,GOLD,cut_plate(cap,vec2(20.3,3.7),2.0));
	vec2 mouth = cap-vec2(0,22);
	c = mix(c,BRONZE,cut_plate(mouth,vec2(12,7.6),3.5));
	c = mix(c,mix(INK,BRONZE,0.42),cut_plate(mouth,vec2(9.7,4.8),2.0));
	c = mix(c,BRONZE,cut_plate(vec2(x,p.y-144.0),vec2(20,6),2.0));
	c = mix(c,IVORY,cut_plate(vec2(x,p.y-144.0),vec2(18.5,3.5),1.6));
	c = mix(c,BRONZE,band(p.y,177.0,7.0));
	c = mix(c,BRASS,band(p.y,177.0,3.6));
	return fastener(c,vec2(x,p.y-177.0),2.4,GOLD);
}

vec3 skyline(vec2 uv) {
	vec2 p = uv*vec2(768,256);
	vec3 c = mix(vec3(0.061,0.075,0.176),vec3(0.340,0.287,0.509),smoothstep(0.0,1.06,uv.y));
	vec2 cell = floor(p/32.0);
	float seed = hash_cell(mod(cell.x,24.0)+24.0*cell.y);
	vec2 star = mod(p,32.0)-vec2(6.0+20.0*seed,6.0+20.0*fract(seed*27.11));
	float core = mask(length(star)-(0.70+seed*0.9));
	if (seed>0.83) {
		core = max(core,mask(abs(star.x)*3.1+abs(star.y)-4.5));
		core = max(core,mask(abs(star.x)+abs(star.y)*2.5-3.1));
	}
	c = mix(c,mix(LILAC,vec3(0.63,0.86,0.83),seed),core*smoothstep(0.34,0.66,seed));
	float back_id = floor(p.x/32.0);
	float back_height = 152.0+38.0*hash_cell(back_id+58.0);
	vec2 back = vec2(cycle(p.x-16.0,32.0),p.y-back_height);
	c = mix(c,mix(INDIGO,VIOLET,0.34),band(back.x,0.0,11.0)*mask(-back.y));
	float id = floor(p.x/48.0);
	float x = cycle(p.x-24.0,48.0);
	float seed_t = hash_cell(id+4.0);
	float top = 133.0 + 40.0*seed_t;
	float w = 12.0 + 8.0*hash_cell(id+31.0);
	float y = p.y-top;
	c = mix(c,INDIGO,band(x,0.0,w)*mask(-y));
	c = mix(c,INDIGO,band(x,0.0,w*0.70)*mask(-y-7.5));
	c = mix(c,INDIGO,band(x,0.0,w*0.42)*mask(-y-16.0));
	if (id==3.0 || id==10.0) {
		c = mix(c,mix(INDIGO,VIOLET,0.52),mask(length(vec2(x,(y+12.0)*1.48))-12.0));
		c = mix(c,LILAC,band(x,0.0,0.9)*band(y,-26.0,6.0));
	}
	float windows = band(x,0.0,w-4.0)*max(band(y,8.0,1.3),band(y,14.0,0.9));
	c = mix(c,mix(SLATE,vec3(0.52,0.74,0.67),0.40),windows);
	float z = p.y-208.0-3.0*sin(uv.x*TAU*2.0);
	float pier = cycle(p.x,96.0);
	float arch = length(vec2(pier,min(z-47.0,0.0)));
	c = mix(c,mix(NAVY,INDIGO,0.45),mask(-z)*mask(38.0-arch));
	c = mix(c,NAVY,mask(-z)*mask(42.0-arch));
	c = mix(c,NAVY,band(z,0.0,4.0));
	return mix(c,mix(SLATE,INDIGO,0.72),band(z,-3.0,1.0));
}

void fragment() {
	vec2 strip = UV*vec2(512,80);
	vec3 c;
	if (role==1) { c = floor_plates(UV*512.0); }
	else if (role==2) { c = slotted_curb(strip); }
	else if (role==3) { c = return_pipes(UV*vec2(512,192)); }
	else if (role==4) { c = coping(strip); }
	else if (role==5) { c = hatch(UV*512.0); }
	else if (role==6) { c = ivory_keys(strip); }
	else if (role==7) { c = cross_treads(UV*512.0); }
	else if (role==8) { c = sleeved_rail(strip); }
	else if (role==9) { c = ribbon_windows(UV*vec2(512,224)); }
	else if (role==10) { c = amber_glass(UV*vec2(256,64)); }
	else if (role==11) { c = organ_pipes(UV*vec2(512,192)); }
	else { c = skyline(UV); }
	COLOR = vec4(c,1.0);
}
