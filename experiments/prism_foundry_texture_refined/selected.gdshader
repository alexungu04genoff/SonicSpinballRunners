shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform int role = 1;
uniform bool option_b = false;
uniform vec2 design_size = vec2(512.0);

const vec3 INK = vec3(42, 51, 72) / 255.0;
const vec3 SLATE = vec3(85, 106, 136) / 255.0;
const vec3 ASH = vec3(153, 151, 165) / 255.0;
const vec3 OPAL = vec3(204, 227, 216) / 255.0;
const vec3 BRONZE = vec3(103, 65, 57) / 255.0;
const vec3 COPPER = vec3(193, 119, 70) / 255.0;
const vec3 BRASS = vec3(228, 166, 88) / 255.0;
const vec3 DEEP = vec3(34, 96, 123) / 255.0;
const vec3 AQUA = vec3(44, 174, 182) / 255.0;
const vec3 MINT = vec3(126, 216, 202) / 255.0;
const vec3 BLUE = vec3(65, 71, 139) / 255.0;
const vec3 IRIS = vec3(132, 93, 186) / 255.0;
const vec3 LILAC = vec3(185, 143, 214) / 255.0;
const vec3 EMBER = vec3(180, 59, 32) / 255.0;
const vec3 ORANGE = vec3(241, 114, 40) / 255.0;
const vec3 HONEY = vec3(255, 181, 67) / 255.0;
const vec3 HOT = vec3(255, 226, 138) / 255.0;

float mask(float d) { return 1.0 - smoothstep(-0.65, 0.65, d); }
float wrap(float t, float pitch) { return mod(t + pitch * 0.5, pitch) - pitch * 0.5; }
float band(float t, float mid, float width) { return mask(abs(t - mid) - width); }
float seed(vec2 id) { return fract(sin(dot(id, vec2(37.17, 91.73))) * 4173.73); }
float cut(vec2 p, vec2 size, float corner) {
	vec2 d = abs(p) - size;
	return max(max(d.x, d.y), (d.x + d.y + corner) * 0.7071);
}

// Periodic, low-frequency pigment variation. Nothing in the albedo depends on a light vector.
float pigment(vec2 uv) {
	return 0.52 * sin(TAU * (2.0 * uv.x - uv.y) + 0.5 * cos(TAU * uv.y))
		+ 0.31 * cos(TAU * (uv.x + 3.0 * uv.y)) + 0.17 * sin(TAU * (4.0 * uv.x + uv.y));
}
vec3 stone(vec3 color, vec2 uv) {
	float bed = pigment(uv);
	return color * (1.0 + 0.043 * bed) + vec3(0.010, 0.009, 0.008) * smoothstep(0.23, 0.31, bed);
}
vec3 brick(vec2 p, vec2 count, vec3 color, vec3 mortar) {
	vec2 period = design_size / count;
	vec2 q = p;
	q.x += mod(floor(q.y / period.y), 2.0) * period.x * 0.5;
	vec2 id = mod(floor(q / period), count);
	vec2 d = abs(mod(q, period) - period * 0.5);
	float joint = cut(d, period * 0.5 - 1.5, 3.0);
	vec3 batch = stone(color + 0.060 * (seed(id) - 0.5), p / design_size);
	return mix(mortar, batch, mask(joint));
}
vec3 pane(vec3 tint, vec2 uv) {
	float cord = sin(TAU * (uv.x + uv.y) + 0.73 * sin(TAU * uv.x));
	vec3 color = tint * (0.985 + 0.038 * pigment(uv));
	return mix(color, OPAL, (0.06 + 0.10 * smoothstep(0.61, 0.98, cord)));
}
vec3 molding(vec3 base, float distance, float width) {
	base = mix(base, BRONZE, mask(distance - width - 1.4));
	base = mix(base, COPPER, mask(distance - width));
	return mix(base, BRASS, mask(distance - width * 0.4));
}
vec3 stud(vec3 base, vec2 local, float radius) {
	float r = length(local);
	base = mix(base, BRONZE, mask(r - radius));
	return mix(base, mix(COPPER, BRASS, 0.53), mask(r - radius + 1.35));
}

vec3 pavers(vec2 p, vec2 uv) {
	float pitch = design_size.x / 3.0;
	vec2 id = floor(p / pitch);
	vec2 q = mod(p, pitch) - pitch * 0.5;
	vec2 corner = pitch * 0.5 - abs(q);
	float d = cut(q, vec2(pitch * 0.5 - 1.6), 38.0);
	vec3 face = stone(mix(SLATE, ASH, 0.10 + 0.22 * seed(id)), uv);
	vec3 grout = mix(INK, SLATE, 0.56);
	vec3 c = mix(grout, face, mask(d));
	// Each quartet of clipped stones holds a separate fired diamond and metal key.
	float diamond = (corner.x + corner.y - 36.5) * 0.7071;
	vec3 plug = pane(mix(DEEP, SLATE, 0.59), uv * 3.0);
	plug = mix(plug, mix(SLATE, ASH, 0.45), 0.20 * step(corner.x, corner.y));
	c = mix(c, plug, mask(diamond));
	float key = (corner.x + corner.y - 9.0) * 0.7071;
	c = mix(c, mix(SLATE, BRASS, 0.68), mask(key));
	return mix(c, mix(SLATE, COPPER, 0.51), mask(key + 2.1));
}

vec3 curb(vec2 p, vec2 uv) {
	float x = wrap(p.x - 64.0, 128.0);
	float y = p.y - 48.0;
	vec3 copper = COPPER * (1.0 + 0.035 * pigment(uv));
	vec3 c = mix(BRONZE, copper, mask(abs(y) - 41.0));
	c = mix(c, mix(BRONZE, INK, 0.60), mask(abs(y) - 28.0));
	float within = mod(p.x - 64.0, 128.0) / 128.0;
	vec3 enamel = pane(mix(AQUA, MINT, 0.22), uv * vec2(4, 1));
	enamel = mix(enamel, DEEP, 0.18 * smoothstep(-0.02, 0.02, y / 48.0 - within * 0.68 + 0.28));
	c = mix(c, enamel, mask(abs(y) - 23.0));
	c = molding(c, abs(abs(y) - 29.0), 2.4);
	float clasp = cut(vec2(x, y), vec2(13, 43), 6.5);
	c = mix(c, BRONZE, mask(clasp));
	c = mix(c, copper, mask(clasp + 2.4));
	c = mix(c, mix(BRASS, COPPER, 0.30), mask(clasp + 5.8));
	return stud(c, vec2(x, abs(y) - 32.0), 3.1);
}

vec3 arch_wall(vec2 p, vec2 uv) {
	vec3 mortar = mix(ASH, SLATE, 0.53);
	vec3 c = brick(p, vec2(4, 5), ASH, mortar);
	vec2 q = vec2(wrap(p.x - 128.0, 256.0), p.y - 147.0);
	vec2 arch = vec2(q.x, min(q.y, 0.0));
	float radius = length(arch);
	float angle = atan(arch.x, max(-arch.y, 0.001));
	float pitch = PI / 11.0;
	float segment = floor(angle / pitch + 0.5);
	float crown = 1.0 - step(0.5, abs(segment));
	float outer = 110.0 + 6.0 * crown * step(q.y, 0.0);
	c = mix(c, mortar, mask(radius - outer - 1.8));
	vec3 wedge = stone(mix(ASH, OPAL, 0.10 + 0.17 * seed(vec2(segment, 4.0)) + 0.11 * crown), uv);
	c = mix(c, wedge, mask(radius - outer + 1.0));
	float joint = abs(wrap(angle + 0.5 * pitch, pitch)) * radius;
	c = mix(c, mortar, mask(joint - 1.45) * mask(radius - outer) * step(q.y, -0.5));
	c = mix(c, mix(SLATE, ASH, 0.30), mask(radius - 82.0));
	c = mix(c, brick(p + vec2(32, 0), vec2(4, 5), mix(ASH, SLATE, 0.39), mortar * 0.91), mask(radius - 78.5));
	float impost = cut(vec2(abs(q.x) - 96.0, q.y), vec2(19, 5), 1.5);
	c = mix(c, mix(ASH, OPAL, 0.33), mask(impost));
	return mix(c, mix(ASH, OPAL, 0.20), band(p.y, 232.0, 4.8));
}

vec3 kiln_wall(vec2 p, vec2 uv) {
	vec3 fired = mix(ASH, BRONZE, 0.32);
	vec3 c = brick(p, vec2(5, 7), fired, mix(fired, INK, 0.46));
	vec2 q = vec2(wrap(p.x - 128.0, 256.0), p.y - 111.0);
	c = mix(c, BRONZE, band(p.y, 184.0, 11.0));
	c = mix(c, COPPER, band(p.y, 184.0, 7.5));
	c = mix(c, mix(COPPER, BRASS, 0.64), band(p.y, 178.0, 1.8));
	c = stud(c, vec2(wrap(p.x, 128.0), p.y - 184.0), 3.5);
	float port = cut(q, vec2(29, 88), 14.0);
	c = mix(c, mix(BRONZE, INK, 0.51), mask(port));
	c = mix(c, COPPER, mask(port + 2.7));
	c = mix(c, mix(BRONZE, COPPER, 0.22), mask(port + 7.2));
	c = stud(c, vec2(q.x, abs(q.y) - 71.0), 3.7);
	float slit = cut(q, vec2(9, 49), 7.0);
	c = mix(c, EMBER, mask(slit));
	return mix(c, mix(ORANGE, HONEY, 0.73 + pigment(uv) * 0.19), mask(slit + 3.0));
}

vec3 copper_cap(vec2 p, vec2 uv) {
	float x = wrap(p.x - 32.0, 256.0);
	float y = p.y;
	vec3 rolled = COPPER * (1.0 + 0.045 * pigment(uv));
	vec3 c = mix(BRONZE, rolled, band(y, 30.0, 26.0));
	c = mix(c, mix(COPPER, BRASS, 0.46), band(y, 17.0, 8.5));
	c = mix(c, mix(BRONZE, INK, 0.29), band(y, 49.0, 3.4));
	c = molding(c, abs(y - 60.0), 2.1);
	c = mix(c, mix(COPPER, BRASS, 0.28), band(y, 73.0, 2.2));
	c = mix(c, BRONZE, band(x, 0.0, 1.35) * band(y, 28.0, 23.0));
	return stud(c, vec2(abs(x) - 6.5, y - 37.5), 2.3);
}

vec3 frosted_glass(vec2 p, vec2 uv) {
	vec2 diamond = vec2(p.x + p.y, p.x - p.y) / 256.0;
	vec2 id = floor(diamond);
	float batch = seed(mod(vec2(id.x + id.y, id.x - id.y), 4.0));
	vec2 local = fract(diamond);
	float gap = min(min(local.x, 1.0 - local.x), min(local.y, 1.0 - local.y)) * 181.02;
	vec3 c = pane(mix(mix(MINT, ASH, 0.38), OPAL, 0.20 + 0.32 * batch), uv);
	float veil = pigment(uv * 2.0);
	c = mix(c, OPAL, 0.16 * smoothstep(0.04, 0.76, veil));
	c = mix(c, mix(DEEP, ASH, 0.59), mask(gap - 2.0));
	return mix(c, mix(OPAL, BRASS, 0.35), mask(gap - 0.78));
}

vec3 gem_border(vec2 p, vec2 uv) {
	vec2 q = vec2(wrap(p.x - 64.0, 128.0), p.y - 48.0);
	float d = (abs(q.x) / 64.0 + abs(q.y) / 32.0 - 1.0) * 28.62;
	float alternate = mod(floor(p.x / 128.0), 2.0);
	vec3 pigment_color = mix(mix(HONEY, COPPER, 0.27), IRIS, alternate);
	vec3 gem = pane(pigment_color, uv * vec2(4, 1));
	gem = mix(gem, mix(HOT, LILAC, alternate), 0.31 * smoothstep(-0.7, 0.7, q.y - 0.53 * q.x) * mask(d + 4.0));
	float small_face = abs(q.x) / 38.0 + abs(q.y) / 15.0;
	gem = mix(gem, pigment_color, 0.58 * mask((small_face - 1.0) * 13.9));
	vec3 c = mix(BRONZE, SLATE, 0.47) * (1.0 + 0.04 * pigment(uv));
	c = mix(c, BRONZE, mask(d - 2.0));
	c = mix(c, BRASS, mask(d));
	c = mix(c, gem, mask(d + 3.6));
	return molding(c, abs(abs(q.y) - 39.0), 3.1);
}

vec3 ramp(vec2 p, vec2 uv) {
	float lane = abs(p.y - 160.0);
	float id = mod(floor((p.x + 64.0) / 128.0), 4.0);
	vec3 c = pane(mix(BLUE, IRIS, 0.33 + 0.25 * seed(vec2(id, floor(p.y / 160.0)))), uv);
	float cord = p.y - 146.0 - 34.0 * sin(TAU * uv.x) - 9.0 * cos(TAU * (2.0 * uv.x + uv.y));
	c = mix(c, LILAC, 0.16 * (1.0 - smoothstep(1.0, 19.0, abs(cord))));
	c = mix(c, LILAC, 0.14 * step(119.0, lane));
	float joint = min(abs(wrap(p.x + 64.0, 128.0)), lane);
	c = mix(c, mix(INK, BLUE, 0.56), mask(joint - 1.45));
	c = molding(c, abs(lane - 111.0), 2.7);
	return mix(c, mix(BLUE, LILAC, 0.60), band(lane, 139.0, 1.4));
}

vec3 guard(vec2 p, vec2 uv) {
	vec2 q = vec2(wrap(p.x - 64.0, 128.0), p.y - 56.0);
	vec3 c = mix(INK, DEEP, mask(abs(q.y) - 44.0));
	vec3 tube = pane(mix(BLUE, AQUA, 0.53), uv * vec2(2, 1));
	float draw_line = q.y + 7.0 + 2.0 * cos(TAU * uv.x);
	tube = mix(tube, MINT, 0.83 * band(draw_line, 0.0, 5.2));
	tube = mix(tube, IRIS, 0.52 * band(q.y, 21.0, 4.2));
	tube = mix(tube, OPAL, 0.23 * band(q.y, -24.0, 1.6));
	c = mix(c, tube, mask(abs(q.y) - 37.0));
	float saddle = cut(q, vec2(14, 52), 7.0);
	c = mix(c, BRONZE, mask(saddle));
	c = mix(c, COPPER, mask(saddle + 3.1));
	c = mix(c, BRASS, band(abs(q.x), 8.5, 1.25) * mask(saddle + 3.0));
	return stud(c, vec2(q.x, abs(q.y) - 40.0), 3.5);
}

vec3 lancets(vec2 p, vec2 uv) {
	vec3 c = brick(p, vec2(5, 6), mix(ASH, SLATE, 0.41), mix(INK, ASH, 0.54));
	vec2 q = vec2(wrap(p.x - 128.0, 256.0), p.y - 151.0);
	float opening = max(length(vec2(abs(q.x) + 56.0, min(q.y, 0.0))) - 143.0, p.y - 222.0);
	c = mix(c, BRONZE, mask(opening - 13.0));
	c = mix(c, COPPER, mask(opening - 9.0));
	c = mix(c, BRASS, mask(opening - 3.5));
	vec2 lead = vec2(q.x + (p.y - 120.0) * 0.73, q.x - (p.y - 120.0) * 0.73) / 54.0 + 0.5;
	vec2 id = floor(lead);
	vec2 local = fract(lead);
	float family = mod(2.0 * id.x + id.y + floor(p.x / 256.0), 5.0);
	vec3 tone = mix(AQUA, MINT, 0.53);
	if (family < 1.0) { tone = IRIS; }
	else if (family < 2.0) { tone = mix(BLUE, AQUA, 0.50); }
	else if (family < 3.0) { tone = mix(MINT, OPAL, 0.46); }
	if (abs(q.x) + 0.73 * abs(p.y - 120.0) < 27.0) { tone = mix(BRASS, HOT, 0.65); }
	vec3 stained = pane(tone, uv * vec2(4, 2));
	stained = mix(stained, OPAL, 0.23 * smoothstep(0.52, 0.56, local.x - local.y * 0.45));
	vec2 edge = min(local, 1.0 - local) * 43.60;
	stained = molding(stained, min(edge.x, edge.y), 1.5);
	c = mix(c, stained, mask(opening + 1.3));
	// The repeat ends on the centerline of a pier. Two adjacent bays share it.
	float pier = abs(wrap(p.x, 256.0));
	float column = max(pier - 9.0, abs(p.y - 135.0) - 82.0);
	c = mix(c, BRONZE, mask(column));
	c = mix(c, COPPER, mask(column + 2.8));
	c = mix(c, BRASS, mask(cut(vec2(pier, p.y - 152.0), vec2(16, 5), 2.0)));
	c = mix(c, mix(COPPER, BRASS, 0.26), mask(cut(vec2(pier, p.y - 218.0), vec2(16, 7), 3.0)));
	return molding(c, abs(p.y - 236.0), 3.6);
}

vec3 water(vec2 uv) {
	vec2 count = vec2(5, 4);
	vec2 drift = vec2(sin(TAU * (uv.x + uv.y)), cos(TAU * (uv.x - uv.y)));
	drift += 0.32 * vec2(cos(TAU * (2.0 * uv.x - uv.y)), sin(TAU * (uv.x + 2.0 * uv.y)));
	vec2 cell = uv * count + drift * 0.22;
	float first = 8.0;
	float runner_up = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 neighbor = vec2(float(x), float(y));
			vec2 id = mod(floor(cell) + neighbor, count);
			vec2 center = neighbor + 0.23 + 0.54 * vec2(seed(id), seed(id + vec2(3, 7)));
			float dist = length(center - fract(cell));
			if (dist < first) { runner_up = first; first = dist; }
			else { runner_up = min(runner_up, dist); }
		}
	}
	float gap = runner_up - first;
	float refraction = pigment(uv);
	vec3 c = mix(DEEP, AQUA, 0.32 + 0.40 * first + 0.19 * refraction);
	c = mix(c, MINT, 0.58 * (1.0 - smoothstep(0.025, 0.13, gap)));
	float caustic = 1.0 - smoothstep(0.008, 0.041, gap);
	return mix(c, OPAL, caustic * (0.50 + 0.38 * refraction));
}

vec4 lens(vec2 p) {
	vec2 q = p - design_size * 0.5;
	float r = length(q);
	float angle = atan(q.y, q.x + 0.001);
	vec2 lug = vec2(abs(q.x) - 116.0, q.y);
	float axle = cut(lug, vec2(28, 12), 4.0);
	vec3 c = mix(BRONZE, COPPER, mask(axle + 2.5));
	c = mix(c, BRONZE, mask(r - 114.0));
	c = mix(c, BRASS, mask(r - 110.0));
	c = mix(c, COPPER, mask(r - 105.0));
	c = mix(c, mix(INK, BRONZE, 0.46), mask(r - 98.5));
	float spiral = angle + r * 0.022 + 0.47;
	vec3 crown = mix(IRIS, AQUA, smoothstep(-0.74, 0.82, cos(spiral)));
	float amber = smoothstep(0.58, 0.98, sin(angle - r * 0.035));
	crown = mix(crown, BRASS, 0.78 * amber * smoothstep(18.0, 66.0, r));
	float cord = r - 65.0 - 4.0 * cos(spiral) - 1.8 * sin(angle * 2.0);
	crown = mix(crown, LILAC, 0.46 * (1.0 - smoothstep(1.0, 6.8, abs(cord))));
	crown = mix(crown, MINT, 0.36 * band(r, 85.0, 1.35));
	crown = mix(crown, mix(OPAL, MINT, 0.4), 0.85 * (1.0 - smoothstep(3.0, 29.0, r)));
	c = mix(c, crown, mask(r - 95.0));
	float socket = cut(lug, vec2(11, 17), 5.0);
	c = mix(c, BRONZE, mask(socket));
	c = mix(c, COPPER, mask(socket + 2.0));
	c = stud(c, lug, 6.0);
	return vec4(c, mask(min(min(r - 114.0, axle), socket)));
}

vec4 ribbons(vec2 p, vec2 uv) {
	float phase = TAU * uv.x;
	float teal = p.y - (84.0 - 27.0 * sin(phase) + 4.0 * sin(2.0 * phase));
	float violet = p.y - (92.0 + 31.0 * sin(phase));
	float back_width = 28.0 + 4.0 * cos(phase);
	float front_width = 37.0 - 3.0 * cos(phase);
	float back = mask(abs(teal) - back_width);
	float front = mask(abs(violet) - front_width);
	vec3 cool = pane(mix(AQUA, MINT, 0.40 + 0.20 * cos(phase)), uv);
	cool = mix(cool, OPAL, 0.57 * band(abs(teal), back_width - 2.0, 1.5));
	float streak = violet + 13.0 * cos(phase);
	vec3 warm = mix(BLUE, IRIS, smoothstep(-33.0, -2.0, streak));
	warm = mix(warm, mix(BRASS, ORANGE, 0.62), smoothstep(3.0, 31.0, streak));
	warm = mix(warm, LILAC, 0.28 * band(streak, -4.0, 6.0));
	warm = mix(warm, cool, 0.31 * back);
	float joint = abs(wrap(p.x - 26.0 + violet * 0.26, 128.0));
	warm = mix(warm, mix(BRASS, LILAC, 0.42), 0.72 * mask(joint - 1.0));
	warm = mix(warm, mix(BRASS, OPAL, 0.40), 0.75 * band(abs(violet), front_width - 1.8, 1.4));
	return vec4(mix(cool, warm, front), max(back, front));
}

vec3 furnace_draw(vec2 uv) {
	float bend = 0.22 * sin(TAU * uv.x) + 0.115 * cos(TAU * (uv.x + uv.y));
	float path = uv.y + bend + 0.043 * sin(TAU * (2.0 * uv.x - uv.y));
	float heat = 0.5 + 0.5 * sin(TAU * 2.0 * path);
	vec3 c = mix(EMBER, ORANGE, 0.22 + 0.75 * heat);
	c = mix(c, HONEY, smoothstep(0.57, 0.95, heat));
	float filament = abs(wrap(path - 0.115 + 0.019 * sin(TAU * uv.x), 0.5));
	float draw_width = 0.013 + 0.008 * cos(TAU * (uv.y + uv.x));
	c = mix(c, HOT, 0.90 * (1.0 - smoothstep(draw_width * 0.38, draw_width * 1.75, filament)));
	float curl = abs(wrap(path - 0.285 - 0.012 * sin(TAU * (uv.x - uv.y)), 0.5));
	return mix(c, mix(HONEY, ORANGE, 0.34), 0.81 * (1.0 - smoothstep(0.002, 0.008, curl)));
}

void fragment() {
	vec2 p = UV * design_size;
	vec4 albedo = vec4(1.0);
	switch (role) {
		case 1: albedo.rgb = pavers(p, UV); break;
		case 2: albedo.rgb = curb(p, UV); break;
		case 3: albedo.rgb = option_b ? kiln_wall(p, UV) : arch_wall(p, UV); break;
		case 4: albedo.rgb = copper_cap(p, UV); break;
		case 5: albedo.rgb = frosted_glass(p, UV); break;
		case 6: albedo.rgb = gem_border(p, UV); break;
		case 7: albedo.rgb = ramp(p, UV); break;
		case 8: albedo.rgb = guard(p, UV); break;
		case 9: albedo.rgb = lancets(p, UV); break;
		case 10: albedo.rgb = water(UV); break;
		case 11: albedo = lens(p); break;
		case 12: albedo = ribbons(p, UV); break;
		case 13: albedo.rgb = furnace_draw(UV); break;
	}
	COLOR = albedo;
}
