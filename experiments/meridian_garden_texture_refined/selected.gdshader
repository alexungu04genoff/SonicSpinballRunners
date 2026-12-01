shader_type canvas_item;
render_mode unshaded;
uniform int role = 1;

// All dimensions below are in design pixels. Color is surface pigment only.
vec3 ink(int hex) {
	return vec3(float((hex >> 16) & 255), float((hex >> 8) & 255), float(hex & 255)) / 255.0;
}
float fill_shape(float distance_to_edge) { return 1.0 - smoothstep(-0.55, 0.55, distance_to_edge); }
float band(float x, float center, float width) { return fill_shape(abs(x - center) - width); }
float centered(float x, float period) { return mod(x + period * 0.5, period) - period * 0.5; }
vec2 local_wrap(vec2 point, vec2 period) { return mod(point + period * 0.5, period) - period * 0.5; }
float circle(vec2 p, float radius) { return fill_shape(length(p) - radius); }
float ring(vec2 p, float radius, float width) { return band(length(p), radius, width); }
float stroke(vec2 p, vec2 a, vec2 b, float width) {
	vec2 edge = b - a;
	return fill_shape(length(p - a - edge * clamp(dot(p - a, edge) / dot(edge, edge), 0.0, 1.0)) - width);
}
float cartouche(vec2 point, vec2 half_size, float corner) {
	vec2 edge = abs(point) - half_size;
	return fill_shape(max(max(edge.x, edge.y), (edge.x + edge.y + corner) * 0.7071));
}
float seed(vec2 id) {
	vec3 v = fract(vec3(id.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}
float wash(vec2 uv) {
	return 0.47 * cos(TAU * (uv.x * 2.0 + uv.y)) + 0.32 * sin(TAU * (uv.y * 3.0 - uv.x))
		+ 0.21 * cos(TAU * (uv.x * 5.0 + uv.y * 4.0));
}
vec3 ashlar(vec2 p, vec2 extent, vec2 courses, vec3 base, vec3 mortar, float joint) {
	vec2 block = extent / courses;
	float shift = 0.5 * mod(floor(p.y / block.y), 2.0);
	vec2 grid = p / block + vec2(shift, 0.0);
	vec2 edges = (0.5 - abs(fract(grid) - 0.5)) * block;
	float gap = min(edges.x, edges.y);
	float stone_id = seed(mod(floor(grid), courses));
	vec3 pigment = base + (stone_id - 0.5) * 0.048 + wash(p / extent) * 0.012;
	return mix(mortar, pigment, smoothstep(joint * 0.30, joint + 0.60, gap));
}
vec2 rotate_to_local(vec2 v, float angle) {
	float c = cos(angle), s = sin(angle);
	return vec2(c * v.x + s * v.y, -s * v.x + c * v.y);
}
// Curvature follows the midrib. The two pigment fields meet along that same curve.
vec3 leaf(vec3 under, vec2 p, vec2 root, vec2 tip, float breadth, float bend,
		vec3 lower, vec3 upper) {
	vec2 axis = tip - root;
	float span = length(axis);
	vec2 dir = axis / span;
	vec2 offset = p - root;
	float along = dot(offset, dir);
	float t = clamp(along / span, 0.0, 1.0);
	float bulge = 4.0 * t * (1.0 - t);
	float side = dot(offset, vec2(-dir.y, dir.x)) - bend * bulge;
	float width = breadth * min(min(t / 0.22, (1.0 - t) / 0.54), 0.82 + 0.18 * bulge);
	float area = fill_shape(max(abs(side) - width, max(-along, along - span)));
	return mix(under, mix(lower, upper, smoothstep(-0.55, 0.55, side)), area);
}

vec3 fan_paving(vec2 uv) {
	vec2 p = uv * 512.0;
	// Staggered fans overlap in row order. Their outer arcs form the joints
	// between neighboring fans, so the floor has no rectangular module outlines.
	float course = floor(p.y / 128.0);
	vec3 result = ink(0x9ca393);
	for (int i = 0; i < 3; i++) {
		float row = course + float(i);
		float shift = mod(row, 2.0) * 128.0;
		float col = floor((p.x - shift + 128.0) / 256.0);
		vec2 q = vec2(centered(p.x - shift, 256.0), p.y - row * 128.0);
		float r = length(q);
		if (q.y <= 0.0 && r <= 182.0) {
			float a = atan(q.x, max(-q.y, 0.0001));
			float course_id = floor(r / 36.0);
			float count = 3.0 + course_id * 2.0;
			float pitch = PI / count;
			float biased_angle = a + pitch * (0.5 + 0.5 * mod(course_id, 2.0));
			float radial_joint = abs(centered(biased_angle, pitch)) * r;
			float gap = min(abs(centered(r, 36.0)), 182.0 - r);
			if (r > 36.0) { gap = min(gap, radial_joint); }
			gap = min(gap, 128.0 - abs(q.x));
			float slab = seed(vec2(floor(biased_angle / pitch) + course_id * 16.0,
				mod(row, 4.0) * 2.0 + mod(col, 2.0)));
			vec3 pigment = mix(ink(0xa6b29a), ink(0xc3c6a9), 0.18 + slab * 0.66);
			if (r < 36.0) { pigment = ink(0xb7bca0); }
			pigment += wash(uv) * 0.014;
			result = mix(ink(0x909a87), pigment, smoothstep(0.55, 1.95, gap));
		}
	}
	return result;
}

vec3 irrigation_curb(vec2 uv) {
	vec2 p = uv * vec2(512, 96);
	float y = abs(p.y - 48.0);
	float fitting = centered(p.x - 64.0, 256.0);
	vec3 c = ashlar(p, vec2(512,96), vec2(4,1), ink(0x85a48a), ink(0x657e69), 1.45);
	c = mix(c, ink(0x32594e), fill_shape(y - 25.0));
	c = mix(c, ink(0x507f70), fill_shape(y - 21.0));
	c = mix(c, ink(0x58b2a7) + wash(uv) * 0.012, fill_shape(y - 14.5));
	// Broken glaze strokes lie in the water channel. Every wave is periodic along the run.
	float wave = 48.0 + 4.2 * sin(TAU * uv.x * 2.0) + 1.8 * cos(TAU * uv.x * 4.0);
	c = mix(c, ink(0x9bd5c3), band(p.y, wave, 1.4) * smoothstep(-0.42, 0.12, cos(TAU * uv.x * 3.0)));
	c = mix(c, ink(0x446952), band(y, 39.0, 1.55));
	c = mix(c, ink(0xd0a76e), band(y, 29.0, 1.10));
	vec2 saddle = vec2(fitting, p.y - 48.0);
	c = mix(c, ink(0x80563c), cartouche(saddle, vec2(11.0,33.0), 6.0));
	c = mix(c, ink(0xbe8554), cartouche(saddle, vec2(7.5,30.5), 4.5));
	c = mix(c, ink(0x705543), circle(vec2(fitting, y - 24.0), 3.4));
	return mix(c, ink(0xd9b779), circle(vec2(fitting, y - 24.0), 1.8));
}

float roman_hour(vec2 p, int index) {
	float x_origin = index == 0 ? 5.0 : (index == 1 ? 0.0 : (index == 2 ? -4.5 : -8.0));
	vec2 x = p - vec2(x_origin, 0.0);
	float letter = max(stroke(x, vec2(-7,-12), vec2(7,12), 1.8), stroke(x, vec2(7,-12), vec2(-7,12), 1.25));
	letter = max(letter, band(abs(x.y), 12.0, 0.85) * band(abs(x.x), 7.0, 3.0));
	for (int i = 0; i < 2; i++) {
		if ((index == 0 && i == 0) || index > i + 1) {
			float center = index == 0 ? -9.0 : x_origin + 14.0 + float(i) * 7.0;
			letter = max(letter, band(p.x, center, 1.5) * band(p.y, 0.0, 12.0));
			letter = max(letter, band(p.x, center, 3.35) * band(abs(p.y), 12.0, 0.85));
		}
	}
	return letter;
}
vec3 hour_wall(vec2 uv) {
	vec2 p = uv * vec2(512,192);
	vec3 c = ashlar(p, vec2(512,192), vec2(4,4), ink(0xdeceb1), ink(0xbfaa8d), 1.5);
	vec2 q = vec2(centered(p.x - 64.0, 128.0), p.y - 85.0);
	c = mix(c, ink(0xd3be9c), band(p.y, 30.0, 5.0));
	c = mix(c, ink(0x8e6344), cartouche(q, vec2(39,44), 14.0));
	c = mix(c, ink(0xc69a64), cartouche(q, vec2(36.5,41.5), 12.5));
	c = mix(c, ink(0xe4cfaa), cartouche(q, vec2(33.3,38.3), 10.4));
	c = mix(c, ink(0xbc9e78), cartouche(q, vec2(30,34.8), 9.0) - cartouche(q, vec2(28.7,33.5), 8.0));
	c = mix(c, ink(0x73513f), roman_hour(q / 1.13, int(floor(p.x / 128.0))));
	float lozenge = fill_shape(abs(q.x) + 0.70 * abs(abs(q.y) - 26.0) - 2.6);
	c = mix(c, ink(0x947347), lozenge);
	c = mix(c, ink(0x9b865f), band(p.y, 160.0, 6.0));
	c = mix(c, ink(0x568574), band(p.y, 160.0, 4.0));
	return c;
}

vec3 leaf_terrace(vec2 uv) {
	vec2 extent = vec2(512);
	vec2 p = uv * extent;
	vec3 c = ashlar(p, extent, vec2(2,4), ink(0xb5bfa6), ink(0x929f8a), 1.65);
	float row = floor(p.y / 128.0);
	vec2 cell = vec2(p.x / 256.0 + 0.5 * mod(row, 2.0), p.y / 128.0);
	// A single inlaid leaf every second slab. Its tip and stem stay inside the stone.
	if (mod(floor(cell.x) + row, 2.0) < 0.5) {
		vec2 q = (fract(cell) - 0.5) * vec2(256,128);
		q.x *= mod(row, 4.0) < 2.0 ? 1.0 : -1.0;
		c = leaf(c, q, vec2(-28,18), vec2(38,-24), 12.5, 3.0, ink(0x879b80), ink(0x9cad8e));
		c = mix(c, ink(0xb29770), stroke(q, vec2(-38,24), vec2(11,-6), 1.1));
		c = mix(c, ink(0x9ba387), stroke(q, vec2(0,0), vec2(8,-10), 0.8));
	}
	return c;
}

vec3 leaf_border(vec2 uv) {
	vec2 p = uv * vec2(512,96);
	float y = abs(p.y - 48.0);
	vec3 c = mix(ink(0x355d50), ink(0x254d45), fill_shape(y - 32.0)) + wash(uv) * 0.009;
	c = mix(c, ink(0x71927b), band(y, 41.0, 4.8));
	c = mix(c, ink(0xb48153), band(y, 35.0, 2.0));
	vec2 q = vec2(mod(p.x, 128.0), p.y);
	c = mix(c, ink(0x946846), stroke(q, vec2(0,61), vec2(128,61), 2.5));
	// The pierced hand, pivot ferrule and connecting rod form one repeat.
	c = leaf(c, q, vec2(23,61), vec2(111,24), 13.0, 2.3, ink(0xb57d50), ink(0xd0a469));
	c = leaf(c, q, vec2(37,56), vec2(85,35), 3.9, 1.7, ink(0x355d50), ink(0x466a56));
	c = mix(c, ink(0x8c644a), circle(q - vec2(24,61), 7.2));
	c = mix(c, ink(0xd6ac6c), circle(q - vec2(24,61), 4.9));
	return mix(c, ink(0x866548), circle(q - vec2(24,61), 2.3));
}

vec3 ramp_deck(vec2 uv) {
	vec2 p = uv * vec2(512,256);
	float lane = abs(p.y - 128.0);
	vec3 c = ashlar(p, vec2(512,256), vec2(2,2), ink(0x95ac99), ink(0x768e7e), 1.8);
	c = mix(c, ink(0x638d79), fill_shape(94.0 - lane));
	c = mix(c, ink(0x406d60), band(lane, 102.0, 7.5));
	c = mix(c, ink(0xb9845a), band(lane, 102.0, 3.8));
	c = mix(c, ink(0xd0a373), band(lane, 102.0, 1.15));
	vec2 joint = vec2(centered(p.x - 55.0, 256.0), lane - 102.0);
	c = mix(c, ink(0x956e51), cartouche(joint, vec2(4.0,7.0), 2.5));
	c = mix(c, ink(0xb99d70), circle(joint, 1.9));
	return mix(c, ink(0x527b68), band(lane, 122.0, 2.8));
}

vec3 folded_guard(vec2 uv) {
	vec2 p = uv * vec2(512,96);
	float y = p.y;
	vec3 c = ink(0x4c7a69) + wash(uv) * 0.013;
	c = mix(c, ink(0x709a83) + wash(uv) * 0.013, band(y, 38.0, 21.5));
	c = mix(c, ink(0x416e60), band(y, 70.0, 11.0));
	c = mix(c, ink(0x355e52), band(y, 82.0, 2.3));
	float strap = centered(p.x + (y - 48.0) * 0.30 - 48.0, 170.66667);
	c = mix(c, ink(0x9d6d4e), band(strap, 0.0, 11.8));
	c = mix(c, ink(0xc49262), band(strap, 0.0, 8.5));
	float pin_y = abs(y - 48.0) - 21.0;
	vec2 pin = vec2(strap, pin_y);
	c = mix(c, ink(0x946a4c), circle(pin, 3.8));
	c = mix(c, ink(0xd6b37d), circle(pin, 2.3));
	c = mix(c, ink(0xab7955), band(abs(y - 48.0), 40.0, 5.2));
	return mix(c, ink(0xcd9d6d), band(abs(y - 48.0), 40.0, 1.35));
}

// Signed thickness stays approximately uniform even at the ends of the armillary belts.
float ellipse_ring(vec2 p, vec2 axes, float width) {
	vec2 q = p / axes;
	float metric = length(q);
	float distance_to_rim = abs(metric - 1.0) / max(length(q / axes) / max(metric, 0.001), 0.001);
	return fill_shape(distance_to_rim - width);
}
vec3 arcade(vec2 uv) {
	vec2 p = uv * vec2(512,256);
	vec2 q = p - vec2(256,0);
	vec3 c = ashlar(p, vec2(512,256), vec2(4,4), ink(0xdac9ab), ink(0xbdaa8c), 1.5);
	float dome_y = (p.y - 111.0) / 86.0;
	float dome_limit = 137.0 * sqrt(max(1.0 - dome_y * dome_y, 0.0));
	float dome = fill_shape(abs(q.x) - dome_limit) * step(25.0, p.y) * step(p.y, 111.0);
	float sector = q.x / max(dome_limit, 1.0);
	vec3 enamel = mix(ink(0x4d8070), ink(0x6a9880), 0.32 + 0.33 * cos(floor((sector + 1.0) * 3.5) * 1.85));
	c = mix(c, enamel, dome);
	float belt_y = 63.0 + 5.0 * (1.0 - sector * sector);
	c = mix(c, ink(0x819982), band(p.y, belt_y, 1.35) * dome);
	for (int i = -2; i <= 2; i++) {
		float offset = float(i) * 0.34;
		c = mix(c, ink(0xb78256), band(q.x, offset * dome_limit, 2.8) * dome);
	}
	c = mix(c, ink(0x9c6e4c), band(abs(q.x), dome_limit, 3.0) * dome);
	c = mix(c, ink(0x99774e), stroke(q, vec2(0,28), vec2(0,12), 2.0));
	c = mix(c, ink(0xd5a663), cartouche(q - vec2(0,15), vec2(4.5,6.0), 4.0));
	// A complete open bay between the columns carries one hanging sphere.
	vec2 recess = vec2(q.x, min(p.y - 154.0, 0.0) * 1.85);
	float arch = fill_shape(length(recess) - 111.0) * step(113.0,p.y) * step(p.y,205.0);
	c = mix(c, ink(0x466d60), arch);
	c = mix(c, ink(0x2a524c), fill_shape(length(recess) - 101.0) * arch);
	for (int side = -1; side <= 1; side += 2) {
		vec2 col = vec2(q.x - float(side) * 117.0, p.y - 159.0);
		c = mix(c, ink(0xc4ad8d), cartouche(col, vec2(13.5,46.0), 2.5));
		c = mix(c, ink(0xe9d9b8), cartouche(col, vec2(11.0,46.0), 2.5));
		c = mix(c, ink(0xcab896), band(abs(col.x), 6.0, 1.35) * band(col.y, 0.0, 37.0));
		c = mix(c, ink(0xdac29d), band(col.x, 0.0, 17.5) * band(abs(col.y), 38.0, 3.0));
		c = mix(c, ink(0xb68b5c), band(col.x, 0.0, 16.0) * band(abs(col.y), 42.0, 3.4));
	}
	c = mix(c, ink(0x845d43), cartouche(q - vec2(0,112), vec2(148,7), 5.0));
	c = mix(c, ink(0xd3a870), cartouche(q - vec2(0,109), vec2(143,2.4), 2.0));
	c = mix(c, ink(0x997249), stroke(q,vec2(0,119),vec2(0,141),1.7));
	vec2 orb = q - vec2(0,164);
	c = mix(c, ink(0xc0905a), ring(orb,29.0,2.4));
	c = mix(c, ink(0xae8057), ellipse_ring(rotate_to_local(orb, 0.57), vec2(11,28), 1.5));
	c = mix(c, ink(0xe3bc7d), ellipse_ring(rotate_to_local(orb, -0.36), vec2(37.0,10.5), 2.1));
	c = mix(c, ink(0xe9b75e), circle(orb,5.5));
	// A quiet leaf relief separates neighboring bays.
	vec2 inset = vec2(abs(q.x) - 203.0, p.y - 156.0);
	c = mix(c, ink(0xc4b694), cartouche(inset, vec2(22,35), 12.0));
	c = leaf(c, inset, vec2(-9,18), vec2(9,-20), 8.0, 1.7, ink(0x839780), ink(0xa6af91));
	c = mix(c, ink(0xae956f), band(p.y, 211.0, 4.5));
	c = mix(c, ink(0x628a75), band(p.y, 225.0, 6.5));
	return c;
}


vec3 drip_cap(vec2 uv) {
	vec2 p = uv * vec2(512,80);
	float station = centered(p.x - 40.0, 256.0);
	float plate = floor(mod(p.x - 40.0, 512.0) / 256.0);
	vec3 c = mix(ink(0xb87c55), ink(0xc1865b), plate) + wash(uv) * 0.012;
	c = mix(c, ink(0xa76e4c), band(p.y, 17.0, 8.0));
	c = mix(c, ink(0xcf9d6a), band(p.y, 17.0, 3.0));
	float tide = 56.0 + 1.7 * sin(TAU * uv.x * 3.0) + cos(TAU * uv.x);
	c = mix(c, ink(0x7d9781), fill_shape(tide - 2.5 - p.y));
	c = mix(c, ink(0x588672) + wash(uv) * 0.012, fill_shape(tide + 1.0 - p.y));
	c = mix(c, ink(0x806447), band(p.y, 75.0, 4.0));
	c = mix(c, ink(0x7b563d), band(station, 0.0, 1.55));
	for (int i = 0; i < 2; i++) {
		vec2 pin = vec2(station + (i == 0 ? 8.0 : -8.0), p.y - 36.0);
		c = mix(c, ink(0x986849), circle(pin, 3.6));
		c = mix(c, ink(0xd6ac72), circle(pin, 2.25));
	}
	return c;
}

vec3 leaf_clock(vec2 uv) {
	vec2 p = (uv - 0.5) * 256.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec3 c = mix(ink(0x2d544a), ink(0x446e5d), cartouche(p, vec2(122), 23.0)) + wash(uv) * 0.009;
	c = mix(c, ink(0x78937b), cartouche(p,vec2(117),21.0) - cartouche(p,vec2(115.7),20.0));
	vec2 stud = abs(p) - vec2(97);
	c = mix(c, ink(0x9d764e), circle(stud, 4.2));
	c = mix(c, ink(0xd0a76c), circle(stud, 2.45));
	c = mix(c, ink(0x785940), circle(p, 103.0));
	c = mix(c, ink(0xb68252), circle(p, 99.3));
	c = mix(c, ink(0xd4aa70), ring(p, 95.0, 1.6));
	c = mix(c, ink(0x927752), circle(p, 91.0));
	c = mix(c, ink(0xe4d2ad) + 0.012 * wash(uv), circle(p, 88.0));
	c = mix(c, ink(0xb49873), ring(p, 81.5, 0.8));
	c = mix(c, ink(0xbca17b), ring(p, 61.5, 0.9));
	float minute = abs(centered(a, TAU / 60.0)) * r;
	float hour = abs(centered(a, TAU / 12.0)) * r;
	c = mix(c, ink(0x9d815e), fill_shape(minute - 0.95) * band(r, 78.5, 3.8));
	c = mix(c, ink(0x765741), fill_shape(hour - 2.25) * band(r, 73.5, 8.0));
	vec2 cardinal = vec2(min(abs(p.x),abs(p.y)), max(abs(p.x),abs(p.y)) - 59.0);
	c = mix(c, ink(0xa07a50), fill_shape(cardinal.x + abs(cardinal.y) * 0.64 - 2.8));
	// Short copper hour hand has a counterweight. Long leaf-shaped minute hand is pierced.
	c = leaf(c,p,vec2(8,5),vec2(-41,-25),6.2,-1.0,ink(0x9b6949),ink(0xbb8957));
	c = mix(c, ink(0xb18352), stroke(p,vec2(1,1),vec2(17,11),2.1));
	c = mix(c, ink(0xa87a4c), ring(p - vec2(19,12),3.7,1.4));
	c = leaf(c,p,vec2(-14,14),vec2(49,-51),10.0,2.4,ink(0x346858),ink(0x68957a));
	c = leaf(c,p,vec2(13,-11),vec2(38,-37),3.1,1.1,ink(0xe4d2ad),ink(0xe4d2ad));
	c = mix(c, ink(0x77583e), circle(p, 7.8));
	c = mix(c, ink(0xce9b61), circle(p, 5.3));
	return mix(c, ink(0xedd1a0), circle(p, 2.0));
}

vec3 russet_root(vec2 uv) {
	vec2 p = uv * 512.0;
	float fiber = p.x + 8.0 * sin(TAU * (uv.y + uv.x)) + 4.5 * sin(TAU * (uv.y * 2.0 - uv.x));
	float eye = 0.0, collar = 0.0, heartwood = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 center = i == 0 ? vec2(91,92) : (i == 1 ? vec2(357,182) : (i == 2 ? vec2(233,382) : vec2(489,461)));
		vec2 q = local_wrap(p - center, vec2(512));
		q.x += q.y * (i % 2 == 0 ? 0.14 : -0.10);
		float span = 0.79 + 0.14 * float(i % 3);
		q /= span;
		float envelope = exp(-0.5 * dot(q / vec2(37,44), q / vec2(37,44)));
		fiber -= (23.0 * tanh(q.x / 7.0) + 4.0) * envelope * span;
		float tail = abs(q.y) / (q.y < 0.0 ? 47.0 : 35.0);
		float lens = abs(q.x + sin(q.y / 17.0) * 2.8) + pow(tail, 1.28) * 12.5;
		eye = max(eye, fill_shape(lens - 6.7));
		heartwood = max(heartwood, fill_shape(lens - 10.1));
		collar = max(collar, band(lens, 14.8, 1.55) * (1.0 - smoothstep(13.0,29.0,abs(q.y + 9.0))));
	}
	float k = floor(fiber / 32.0);
	float id = mod(k,16.0);
	float t = mod(fiber,32.0);
	float hue = seed(vec2(id,3));
	float twist = sin(TAU * uv.y + hue * TAU);
	vec3 c = mix(ink(0x8c5349), ink(0xb07758), 0.13 + hue * 0.65) + wash(uv) * 0.012;
	c = mix(c, mix(c,ink(0x704541),0.44), fill_shape(t - 8.0 - twist * 2.1));
	float split = 10.0 + twist * (2.3 + hue * 1.8);
	c = mix(c, ink(0x75463f), band(t,split,1.15 + 0.5 * hue));
	float fork = 15.0 + 5.0 * twist;
	c = mix(c, ink(0x865047), band(t,fork,1.05) * smoothstep(-0.35,0.30,cos(TAU * uv.y + hue * TAU)));
	c = mix(c, mix(c,ink(0xc08a63),0.44), band(t,25.0 + 2.0 * twist,2.6) * smoothstep(-0.65,0.5,twist));
	c = mix(c, ink(0x764b42), collar);
	c = mix(c, ink(0xaa7353), heartwood);
	return mix(c, ink(0x603e3b), eye);
}

vec3 fern_frond(vec3 c, vec2 p, float angle, float span, float bend, float hue) {
	vec2 q = rotate_to_local(p, angle);
	// The curved central stem runs along local +x. Leaflet pairs narrow toward its tip.
	float t = clamp(q.x / span, 0.0, 1.0);
	float curve = bend * t * t;
	float rachis = fill_shape(max(abs(q.y - curve) - (1.8 - t), max(-q.x,q.x - span)));
	c = mix(c, ink(0x91a36c), rachis);
	for (int j = 0; j < 6; j++) {
		float f = 0.08 + float(j) * 0.139;
		float reach = span * (0.18 + 0.095 * sin(PI * (f + 0.10))) * (1.0 - f * 0.65);
		for (int side = -1; side <= 1; side += 2) {
			float at = f + (side < 0 ? 0.0 : 0.043);
			float sign_side = float(side);
			vec2 base = vec2(at * span, bend * at * at);
			vec2 tip = base + vec2(12.0 + 8.0 * (1.0 - f), sign_side * reach + bend * at * 0.26);
			vec3 dark = mix(ink(0x356a51),ink(0x568457),hue);
			vec3 light = mix(ink(0x67965d),ink(0x95ac66),hue * 0.83 + f * 0.13);
			c = leaf(c,q,base,tip,5.7 - 2.7 * f,sign_side * 2.3,dark,light);
		}
	}
	return leaf(c,q,vec2(span * 0.82,bend * 0.67),vec2(span + 4.0,bend + 1.5),4.0,1.0,ink(0x557c51),ink(0x91a56a));
}

vec3 amber_spire(vec3 c, vec2 q, float size, float lean) {
	q = rotate_to_local(q,lean) / size;
	c = mix(c,ink(0x829759), stroke(q,vec2(0,5),vec2(4,-79),1.55));
	for (int j = 0; j < 8; j++) {
		float n = float(j);
		float side = j % 2 == 0 ? -1.0 : 1.0;
		vec2 start = vec2(n * 0.48,-n * 8.3 - 10.0);
		vec2 tip = start + vec2(side * (15.8 - n * 1.03),-11.0 + n * 0.43);
		c = leaf(c,q,start - vec2(0,-2),tip - vec2(0,0.8),6.4 - n * 0.47,side * 1.6,ink(0xba743e),ink(0xe7a347));
		vec2 bell = q - tip;
		bell.x *= side;
		float hood = length((bell - vec2(-1.5,-1)) / vec2(5.4 - 0.30*n,5.6 - 0.32*n));
		c = mix(c,ink(0xf1ba57),fill_shape((hood - 1.0) * 4.0));
		float lip = length((bell - vec2(0.7,1.0)) / vec2(3.9 - n*0.20,1.6));
		c = mix(c,ink(0xc37d40),fill_shape((lip - 1.0) * 2.0));
	}
	return leaf(c,q,vec2(3,-68),vec2(5,-83),3.1,0.7,ink(0xd89443),ink(0xf5c466));
}
vec3 fern_bed(vec2 uv) {
	vec2 p = uv * 512.0;
	vec3 c = ink(0x294e44) + wash(uv) * 0.014;
	// Larger jade blades give the finer fern silhouettes one continuous value mass.
	for (int i = 0; i < 36; i++) {
		float n = float(i);
		vec2 center = mod(vec2(n * 127.0 + 47.0 * sin(n*1.7),n * 93.0 + 34.0*cos(n*2.7)),512.0);
		vec2 q = local_wrap(p - center,vec2(512));
		float a = n * 2.399;
		vec2 tip = vec2(cos(a),sin(a)) * (63.0 + 12.0 * float(i % 3));
		c = leaf(c,q,vec2(0),tip,17.0 + float(i % 4) * 2.7,6.0,
			ink(0x2c5749),i % 3 == 0 ? ink(0x447256) : ink(0x38684f));
	}
	for (int i = 0; i < 7; i++) {
		float n = float(i);
		vec2 base = i == 0 ? vec2(57,99) : (i == 1 ? vec2(224,74) : (i == 2 ? vec2(433,161)
			: (i == 3 ? vec2(112,302) : (i == 4 ? vec2(311,305) : (i == 5 ? vec2(429,474) : vec2(176,480))))));
		vec2 q = local_wrap(p-base,vec2(512));
		if (dot(q,q) > 16000.0) { continue; }
		float orient = -1.7 + 0.9 * sin(n * 2.43);
		for (int k = 0; k < 5; k++) {
			float f = float(k);
			float a = orient - 2.4 + f * 1.06 + 0.25 * sin(n + f);
			vec2 tip = vec2(cos(a),sin(a)) * (45.0 + 13.0 * cos(f * 2.3 + n));
			c = leaf(c,q,vec2(0),tip,10.5 + float(k % 3) * 1.8,5.5,
				ink(0x396b50), k % 2 == 0 ? ink(0x56875c) : ink(0x4d7958));
		}
		c = fern_frond(c,q,orient - 0.88,79.0 + 12.0 * sin(n),-10.0,0.24);
		c = fern_frond(c,q,orient + 0.82,91.0 + 11.0 * cos(n),16.0,0.53);
		c = fern_frond(c,q,orient,103.0 + 10.0 * sin(n),9.0,0.71);
	}
	for (int i = 0; i < 4; i++) {
		vec2 base = i == 0 ? vec2(81,89) : (i == 1 ? vec2(386,188) : (i == 2 ? vec2(253,316) : vec2(453,462)));
		vec2 q = local_wrap(p - base,vec2(512));
		if (dot(q,q) > 12500.0) { continue; }
		float lean = -0.15 + float(i % 3) * 0.17;
		c = amber_spire(c,q,1.0,lean);
		if (i == 0 || i == 2) { c = amber_spire(c,q - vec2(19,4),0.68,lean + 0.35); }
	}
	return c;
}

void fragment() {
	vec3 c = vec3(0.0);
	switch (role) {
		case 1: c = fan_paving(UV); break;
		case 2: c = irrigation_curb(UV); break;
		case 3: c = hour_wall(UV); break;
		case 4: c = drip_cap(UV); break;
		case 5: c = leaf_terrace(UV); break;
		case 6: c = leaf_border(UV); break;
		case 7: c = ramp_deck(UV); break;
		case 8: c = folded_guard(UV); break;
		case 9: c = arcade(UV); break;
		case 10: c = leaf_clock(UV); break;
		case 11: c = russet_root(UV); break;
		case 12: c = fern_bed(UV); break;
	}
	COLOR = vec4(c,1.0);
}


