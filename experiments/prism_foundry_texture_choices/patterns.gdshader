shader_type canvas_item;
render_mode unshaded;

uniform int role = 1;
uniform bool option_b = false;
uniform vec2 design_size = vec2(320.0);

// Pigment swatches. The furnace, the cold channel and the glass each have a separate range.
const vec3 INK      = vec3(35, 44, 64) / 255.0;
const vec3 SLATE    = vec3(86, 107, 136) / 255.0;
const vec3 ASH      = vec3(144, 145, 159) / 255.0;
const vec3 OPAL     = vec3(202, 221, 212) / 255.0;
const vec3 BRONZE   = vec3(113, 67, 55) / 255.0;
const vec3 COPPER   = vec3(196, 123, 75) / 255.0;
const vec3 BRASS    = vec3(231, 173, 95) / 255.0;
const vec3 DEEP     = vec3(36, 110, 132) / 255.0;
const vec3 AQUA     = vec3(50, 176, 187) / 255.0;
const vec3 SEAFOAM  = vec3(124, 219, 205) / 255.0;
const vec3 INDIGO   = vec3(71, 77, 146) / 255.0;
const vec3 VIOLET   = vec3(131, 96, 187) / 255.0;
const vec3 LILAC    = vec3(177, 144, 211) / 255.0;
const vec3 EMBER    = vec3(188, 64, 34) / 255.0;
const vec3 ORANGE   = vec3(240, 114, 39) / 255.0;
const vec3 HONEY    = vec3(255, 180, 62) / 255.0;
const vec3 HOT      = vec3(255, 222, 127) / 255.0;

float fill(float sdf) { return 1.0 - smoothstep(-0.55, 0.55, sdf); }
float band(float x, float center, float width) { return fill(abs(x - center) - width); }
float wrap(float x, float period) { return mod(x + 0.5 * period, period) - 0.5 * period; }
float disc(vec2 p, float radius) { return fill(length(p) - radius); }
float hash_cell(vec2 id) { return fract(sin(dot(id, vec2(41.37, 17.53))) * 1736.53); }

float cut_box(vec2 p, vec2 half_size, float corner) {
	vec2 d = abs(p) - half_size;
	return fill(max(max(d.x, d.y), (d.x + d.y + corner) * 0.7071));
}

vec3 metal_rib(vec3 base, float distance_to_center, float half_width) {
	base = mix(base, BRONZE, fill(distance_to_center - half_width - 1.15));
	base = mix(base, COPPER, fill(distance_to_center - half_width));
	return mix(base, BRASS, fill(distance_to_center - half_width * 0.42));
}

// An intentionally broad wash per batch of stone. The material has no cast-light direction.
vec3 batch(vec3 pigment, vec2 p) {
	vec2 uv = p / design_size;
	return pigment * (1.0 + 0.016 * cos(TAU * (uv.x + uv.y)) + 0.012 * sin(TAU * (2.0 * uv.x - uv.y)));
}

vec3 masonry(vec2 p, vec2 count, vec3 base, vec3 joint) {
	vec2 block = design_size / count;
	float row = floor(p.y / block.y);
	p.x += mod(row, 2.0) * block.x * 0.5;
	vec2 edge = abs(mod(p + block * 0.5, block) - block * 0.5);
	float gap = min(edge.x, edge.y);
	vec2 id = mod(floor(p / block), count);
	vec3 face = batch(base + (hash_cell(id) - 0.5) * 0.075, p);
	return mix(joint, face, smoothstep(0.65, 2.2, gap));
}

vec3 glass(vec3 pigment, vec2 uv) {
	// Broad internal color changes in drawn glass, sized to a whole pane.
	float flow = cos(TAU * (uv.y + 0.19 * sin(uv.x * TAU)));
	float fold = 0.5 + 0.5 * cos(TAU * (uv.x - uv.y));
	return mix(pigment * (0.95 + 0.055 * flow), OPAL, 0.09 * fold * fold);
}

vec3 lower_floor(vec2 p) {
	if (!option_b) {
		vec3 c = masonry(p, vec2(2, 4), SLATE, mix(SLATE, INK, 0.55));
		// Paired quarter-circles join with matching tangents in the neighboring slab.
		float sweep = min(abs(length(p) - 160.0), abs(length(design_size - p) - 160.0));
		c = mix(c, mix(SLATE, BRONZE, 0.62), fill(sweep - 11.8));
		c = mix(c, mix(BRASS, ASH, 0.30), fill(sweep - 10.3));
		float tint = 0.5 + 0.5 * cos(TAU * (p.x + p.y) / 320.0);
		vec3 glass_inlay = glass(mix(mix(SLATE, AQUA, 0.56), SEAFOAM, 0.40 * tint), p / design_size);
		c = mix(c, glass_inlay, fill(sweep - 8.0));
		float seam = abs(wrap(p.x - p.y, 160.0)) * 0.7071;
		return mix(c, mix(COPPER, SLATE, 0.36), fill(seam - 1.2) * fill(sweep - 8.5));
	}
	vec2 at_corner = abs(mod(p + 80.0, 160.0) - 80.0);
	vec2 cell = floor(p / 160.0);
	float clipped = at_corner.x + at_corner.y;
	float joint = min(at_corner.x, at_corner.y);
	vec3 flag = batch(mix(SLATE, ASH, 0.10 + 0.22 * hash_cell(cell)), p);
	vec3 c = mix(mix(SLATE, INK, 0.42), flag, smoothstep(0.85, 2.4, joint));
	c = mix(c, mix(INK, SLATE, 0.4), fill((clipped - 39.0) * 0.7071));
	c = mix(c, mix(DEEP, SLATE, 0.67), fill((clipped - 36.0) * 0.7071));
	c = mix(c, mix(BRASS, SLATE, 0.40), fill((clipped - 10.0) * 0.7071));
	return mix(c, mix(COPPER, SLATE, 0.58), fill((clipped - 6.2) * 0.7071));
}

vec3 curb(vec2 p) {
	float across = abs(p.y - 40.0);
	if (!option_b) {
		float x = wrap(p.x - 64.0, 128.0);
		vec3 c = mix(BRONZE, COPPER, fill(across - 34.0));
		c = mix(c, INK, fill(across - 22.0));
		vec3 enamel = glass(mix(AQUA, SEAFOAM, 0.24), p / vec2(128, 80));
		enamel = mix(enamel, DEEP, 0.29 * step(0.0, p.y - 40.0 - x * 0.45));
		c = mix(c, enamel, fill(across - 17.0));
		c = metal_rib(c, abs(across - 22.0), 2.1);
		c = mix(c, BRONZE, cut_box(vec2(x, p.y - 40.0), vec2(11, 34), 5.0));
		c = mix(c, BRASS, cut_box(vec2(x, p.y - 40.0), vec2(7.7, 31.0), 4.0));
		return mix(c, COPPER, cut_box(vec2(x, p.y - 40.0), vec2(4, 25), 3.0));
	}
	vec3 c = mix(BRONZE, batch(COPPER, p), fill(across - 30.0));
	float scarf = abs(wrap(p.x + clamp(p.y - 40.0, -22.0, 22.0) * 0.43, 96.0));
	c = mix(c, BRONZE, fill(scarf - 1.45));
	c = mix(c, BRASS, band(across, 25.0, 1.5));
	float lozenge = abs(wrap(p.x - 36.0, 96.0)) + 1.65 * across;
	c = mix(c, BRONZE, fill(lozenge - 18.0));
	return mix(c, mix(DEEP, AQUA, 0.52), fill(lozenge - 13.0));
}

vec3 structural_wall(vec2 p) {
	if (!option_b) {
		vec3 c = masonry(p, vec2(3, 4), ASH, mix(SLATE, ASH, 0.53));
		vec2 pier = vec2(wrap(p.x - 96.0, 192.0), min(p.y - 125.0, 0.0));
		float r = length(pier);
		float wedge = atan(pier.y, pier.x + 0.001);
		vec3 stone = batch(mix(ASH, OPAL, 0.15 + 0.11 * cos(9.0 * wedge)), p);
		c = mix(c, mix(SLATE, ASH, 0.4), fill(r - 88.0));
		c = mix(c, stone, fill(r - 85.0));
		float voussoir = abs(sin(9.0 * (wedge + PI * 0.5) + PI * 0.5)) * r / 9.0;
		c = mix(c, mix(SLATE, ASH, 0.55), fill(voussoir - 1.3) * fill(r - 85.0) * step(p.y, 125.0));
		c = mix(c, mix(SLATE, BRONZE, 0.42), fill(r - 66.0));
		c = mix(c, masonry(p + vec2(24, 0), vec2(3, 4), mix(ASH, SLATE, 0.36), SLATE), fill(r - 62.0));
		return mix(c, mix(ASH, OPAL, 0.23), band(p.y, 177.0, 5.0));
	}
	vec3 brick = mix(ASH, BRONZE, 0.29);
	vec3 c = masonry(p, vec2(4, 6), brick, mix(INK, brick, 0.59));
	float x = wrap(p.x - 96.0, 192.0);
	c = mix(c, mix(COPPER, BRONZE, 0.62), band(p.y, 142.0, 9.0));
	c = mix(c, BRASS, band(p.y, 136.5, 1.5));
	c = mix(c, INK, cut_box(vec2(x, p.y - 85.0), vec2(25, 70), 12.0));
	c = mix(c, COPPER, cut_box(vec2(x, p.y - 85.0), vec2(22, 67), 11.0));
	c = mix(c, mix(COPPER, BRONZE, 0.78), cut_box(vec2(x, p.y - 85.0), vec2(15, 58), 8.0));
	c = mix(c, EMBER, cut_box(vec2(x, p.y - 85.0), vec2(6.6, 39), 5.0));
	return mix(c, HONEY, cut_box(vec2(x, p.y - 85.0), vec2(3.0, 33), 2.5));
}

vec3 wall_cap(vec2 p) {
	if (!option_b) {
		float x = abs(wrap(p.x - 32.0, 192.0));
		vec3 c = mix(BRONZE, COPPER, band(p.y, 31.0, 24.0));
		c = mix(c, mix(COPPER, BRASS, 0.52), band(p.y, 16.0, 7.0));
		c = mix(c, mix(BRONZE, INK, 0.46), band(p.y, 46.0, 3.7));
		c = mix(c, BRASS, band(p.y, 55.0, 2.5));
		c = mix(c, BRONZE, fill(x - 1.45) * band(p.y, 31.0, 24.0));
		return mix(c, mix(COPPER, BRASS, 0.3), band(p.y, 66.0, 3.0));
	}
	float x = wrap(p.x - 32.0, 128.0);
	float shoulder = clamp(p.y - 39.0, 0.0, 18.0);
	vec3 c = mix(mix(ASH, SLATE, 0.42), batch(mix(OPAL, ASH, 0.53), p), band(p.y, 20.0, 18.0));
	c = mix(c, mix(ASH, OPAL, 0.19), band(p.y, 46.0, 7.0));
	c = mix(c, mix(DEEP, SLATE, 0.56), band(p.y, 62.0, 3.0));
	return mix(c, mix(SLATE, ASH, 0.45), fill(abs(x + shoulder * 0.65) - 1.6));
}

vec3 upper_floor(vec2 p) {
	if (!option_b) {
		vec2 rotated = vec2(p.x + p.y, p.x - p.y);
		vec2 id = floor(rotated / 160.0);
		float hue = hash_cell(mod(vec2(id.x + id.y, id.x - id.y), 4.0));
		vec2 lines = abs(mod(rotated + 80.0, 160.0) - 80.0) * 0.7071;
		vec3 c = glass(mix(mix(SEAFOAM, ASH, 0.36), OPAL, 0.28 + 0.32 * hue), p / 160.0);
		float gap = min(lines.x, lines.y);
		c = mix(c, mix(DEEP, ASH, 0.40), fill(gap - 1.8));
		return mix(c, mix(OPAL, BRASS, 0.36), fill(gap - 0.7));
	}
	vec3 c = masonry(p, vec2(2, 4), mix(ASH, OPAL, 0.67), mix(ASH, SLATE, 0.35));
	float course = floor(p.y / 80.0);
	vec2 key = vec2(wrap(p.x + 80.0 * mod(course, 2.0), 160.0), wrap(p.y - 40.0, 80.0));
	float pinch = 5.0 + 0.29 * abs(key.x);
	float join = max(abs(key.x) - 22.0, abs(key.y) - pinch);
	c = mix(c, mix(BRONZE, ASH, 0.45), fill(join));
	c = mix(c, mix(AQUA, OPAL, 0.30), fill(join + 2.3));
	return mix(c, mix(OPAL, BRASS, 0.35), band(key.x, 0.0, 1.6) * fill(join + 2.0));
}

vec3 upper_border(vec2 p) {
	float across = abs(p.y - 36.0);
	if (!option_b) {
		vec3 c = glass(mix(DEEP, AQUA, 0.46), p / vec2(96, 72));
		vec2 arch = vec2(wrap(p.x - 48.0, 96.0), min(p.y - 65.0, 0.0));
		float r = length(arch);
		c = mix(c, glass(SEAFOAM, p / vec2(96, 72)), fill(r - 43.0));
		c = metal_rib(c, abs(r - 43.0), 2.7);
		c = mix(c, COPPER, fill(p.y - 4.0));
		return mix(c, BRONZE, fill(68.0 - p.y));
	}
	vec2 q = vec2(wrap(p.x - 32.0, 64.0), p.y - 36.0);
	float cut = abs(q.x) / 32.0 + abs(q.y) / 21.0;
	float piece = mod(floor(p.x / 64.0), 2.0);
	vec3 c = mix(SLATE, BRONZE, 0.47);
	c = mix(c, BRASS, fill((cut - 1.0) * 17.5));
	vec3 enamel = piece < 0.5 ? mix(HONEY, COPPER, 0.3) : VIOLET;
	c = mix(c, glass(enamel, p / vec2(128, 72)), fill((cut - 0.79) * 17.5));
	c = mix(c, COPPER, band(across, 27.0, 4.0));
	return mix(c, BRASS, band(across, 29.5, 1.0));
}

vec3 ramp_deck(vec2 p) {
	float lane = abs(p.y - 112.0);
	if (!option_b) {
		float seam = abs(wrap(p.x - 80.0, 160.0));
		float panel = mod(floor((p.x + 80.0) / 160.0), 2.0);
		vec3 pigment = mix(INDIGO, VIOLET, 0.45 + 0.18 * cos(TAU * p.y / 224.0) + 0.12 * panel);
		vec3 c = glass(pigment, p / design_size);
		float stria = p.y - 100.0 - 31.0 * sin(TAU * p.x / 320.0);
		c = mix(c, LILAC, 0.21 * (1.0 - smoothstep(7.0, 18.0, abs(stria))));
		float shoulder = step(83.0, lane);
		c = mix(c, LILAC, 0.24 * shoulder);
		c = mix(c, mix(INK, INDIGO, 0.40), fill(seam - 1.55));
		c = mix(c, mix(INDIGO, INK, 0.45), band(p.y, 112.0, 0.95));
		c = mix(c, BRONZE, band(lane, 78.0, 3.2));
		c = mix(c, BRASS, band(lane, 78.0, 1.85));
		return mix(c, VIOLET, band(lane, 96.0, 1.5));
	}
	float run = p.x - 0.72 * lane;
	float across_joint = abs(wrap(run, 80.0)) / 1.23;
	float key = mod(floor(run / 80.0), 2.0);
	vec3 c = glass(mix(mix(DEEP, SLATE, 0.35), AQUA, 0.30 + 0.20 * key), p / design_size);
	c = mix(c, mix(SEAFOAM, SLATE, 0.46), band(abs(wrap(run - 40.0, 160.0)), 0.0, 8.0));
	c = mix(c, mix(SLATE, INK, 0.43), fill(min(across_joint, lane) - 1.5));
	return mix(c, mix(COPPER, BRASS, 0.43), band(lane, 104.0, 2.5));
}

vec3 railguard(vec2 p) {
	float across = abs(p.y - 44.0);
	if (!option_b) {
		vec2 q = vec2(wrap(p.x - 48.0, 96.0), p.y - 44.0);
		vec3 c = mix(BRONZE, COPPER, fill(across - 34.0));
		float other = mod(floor(p.x / 96.0), 2.0);
		c = mix(c, INK, disc(q, 36.0));
		c = mix(c, BRASS, disc(q, 33.5));
		c = mix(c, glass(mix(AQUA, VIOLET, other * 0.83), p / vec2(96, 88)), disc(q, 28.5));
		c = mix(c, SEAFOAM, 0.39 * disc(q, 28.0) * fill((q.x + q.y * 1.1 + 6.0) / 1.49));
		return mix(c, mix(COPPER, BRASS, 0.56), band(across, 40.0, 2.6));
	}
	float x = abs(wrap(p.x - 48.0, 128.0));
	vec3 c = mix(INK, DEEP, fill(across - 35.0));
	c = mix(c, glass(mix(INDIGO, AQUA, 0.65), p / vec2(128, 88)), fill(across - 28.0));
	c = mix(c, SEAFOAM, band(p.y, 37.0, 6.0));
	c = mix(c, mix(INDIGO, VIOLET, 0.40), band(p.y, 59.0, 4.0));
	c = mix(c, BRONZE, cut_box(vec2(x, across), vec2(14, 42), 6.0));
	c = mix(c, COPPER, cut_box(vec2(x, across), vec2(11, 39), 5.0));
	return mix(c, BRASS, band(x, 8.0, 1.5) * fill(across - 35.0));
}

vec3 facade(vec2 p) {
	vec3 c = masonry(p, vec2(5, 6), mix(ASH, SLATE, 0.42), mix(SLATE, INK, 0.29));
	if (!option_b) {
		float bay = floor(p.x / 192.0);
		vec2 q = vec2(wrap(p.x - 96.0, 192.0), p.y - 117.0);
		float opening = max(length(vec2(abs(q.x) + 43.0, min(q.y, 0.0))) - 108.0, p.y - 164.0);
		c = mix(c, BRONZE, fill(opening - 11.0));
		c = mix(c, COPPER, fill(opening - 8.0));
		c = mix(c, BRASS, fill(opening - 3.0));
		vec2 diamond = vec2(q.x + (p.y - 91.0) * 0.72, q.x - (p.y - 91.0) * 0.72);
		vec2 pane_id = floor((diamond + 22.0) / 44.0);
		float tint = mod(2.0 * pane_id.x + pane_id.y + bay, 5.0);
		vec3 pane = mix(AQUA, SEAFOAM, 0.55);
		if (tint < 1.0) { pane = VIOLET; }
		else if (tint < 2.0) { pane = mix(INDIGO, AQUA, 0.40); }
		else if (tint < 3.0) { pane = mix(AQUA, OPAL, 0.53); }
		if (abs(q.x) + 0.72 * abs(p.y - 91.0) < 22.0) { pane = mix(BRASS, HOT, 0.52); }
		vec2 local = fract((diamond + 22.0) / 44.0);
		float facet = smoothstep(0.58, 0.63, local.x - 0.52 * local.y);
		pane = mix(pane, OPAL, 0.20 * facet);
		vec2 lead = abs(mod(diamond + 44.0, 44.0) - 22.0) / 1.23;
		pane = metal_rib(glass(pane, p / vec2(96, 130)), min(lead.x, lead.y), 1.35);
		c = mix(c, pane, fill(opening + 1.0));
		float pier = abs(wrap(p.x, 192.0));
		c = mix(c, BRONZE, fill(pier - 9.0) * band(p.y, 93.0, 74.0));
		c = mix(c, COPPER, fill(pier - 5.0) * band(p.y, 93.0, 74.0));
		c = mix(c, BRASS, fill(pier - 15.0) * band(p.y, 119.0, 3.8));
		return mix(c, mix(COPPER, BRASS, 0.33), band(p.y, 175.0, 3.5));
	}
	vec2 q = p - vec2(192, 122);
	float portal = max(length(vec2(q.x, min(q.y, 0.0))) - 71.0, p.y - 164.0);
	c = mix(c, mix(SLATE, INK, 0.47), fill(portal - 22.0));
	c = mix(c, BRONZE, fill(portal - 17.0));
	c = mix(c, COPPER, fill(portal - 13.0));
	c = metal_rib(c, abs(portal - 6.0), 2.1);
	float fan = atan(q.y, q.x + 0.001);
	vec3 firing = mix(HONEY, ORANGE, 0.42 + 0.32 * sin(fan * 6.0 + 0.55));
	firing = mix(firing, HOT, 0.53 * smoothstep(0.0, 38.0, q.y));
	float bars = q.y < 0.0 ? abs(sin(6.0 * fan)) * length(q) / 6.0 : abs(wrap(q.x, 23.6));
	firing = metal_rib(firing, min(bars, abs(q.y)), 2.9);
	c = mix(c, firing, fill(portal + 1.7));
	c = mix(c, BRASS, fill(portal + 1.0) * disc(q, 9.0));
	// Each flank carries a separate refractory inspection port and cast lintel.
	vec2 port = vec2(abs(q.x) - 136.0, p.y - 104.0);
	c = mix(c, mix(INK, BRONZE, 0.40), cut_box(port, vec2(18, 47), 12.0));
	c = mix(c, COPPER, cut_box(port, vec2(14, 43), 9.0));
	c = mix(c, EMBER, cut_box(port, vec2(9, 36), 7.0));
	c = mix(c, HONEY, cut_box(port, vec2(4, 33), 3.0));
	c = mix(c, BRONZE, band(p.y, 172.0, 5.0));
	return mix(c, BRASS, band(p.y, 169.0, 1.7));
}

vec3 cooling_channel(vec2 p) {
	vec2 uv = p / design_size;
	if (!option_b) {
		float bend = 5.4 * sin(TAU * uv.x) + 1.8 * sin(TAU * 3.0 * uv.x);
		float depth = mod(p.y + bend, 96.0);
		float stream = abs(wrap(p.x + 3.4 * sin(TAU * uv.y) + 3.0 * sin(TAU * uv.x), 40.0));
		float sheets = 0.5 + 0.5 * cos(TAU * (uv.x * 4.0 - 0.12 * sin(TAU * uv.y)));
		vec3 c = mix(DEEP, AQUA, 0.32 + 0.31 * sheets + 0.23 * smoothstep(8.0, 63.0, depth));
		c = mix(c, SEAFOAM, band(depth, 7.0, 3.5) * (0.50 + 0.40 * sheets));
		float chute = (1.0 - smoothstep(4.0, 7.5, stream)) * (1.0 - smoothstep(23.0, 68.0, depth));
		c = mix(c, SEAFOAM, 0.81 * chute * smoothstep(3.0, 10.0, depth));
		c = mix(c, mix(SEAFOAM, OPAL, 0.66), band(depth, 11.0, 1.4) * smoothstep(0.1, 0.65, sheets));
		return mix(c, mix(DEEP, INK, 0.20), band(depth, 93.0, 2.5));
	}
	vec2 grid = vec2(4, 3);
	vec2 drift = 0.13 * vec2(sin(TAU * (uv.x + uv.y)), cos(TAU * (uv.x - uv.y)));
	vec2 at = uv * grid + drift;
	vec2 tile = floor(at);
	float first = 8.0;
	float next = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 neighbor = vec2(float(x), float(y));
			vec2 id = mod(tile + neighbor, grid);
			vec2 jitter = vec2(hash_cell(id), hash_cell(id + vec2(11, 23)));
			vec2 site = neighbor + 0.24 + 0.52 * jitter;
			float d = length(fract(at) - site);
			if (d < first) { next = first; first = d; }
			else { next = min(next, d); }
		}
	}
	float gap = next - first;
	vec3 c = mix(DEEP, AQUA, 0.21 + 0.63 * smoothstep(0.05, 0.75, first));
	c = mix(c, SEAFOAM, 0.69 * (1.0 - smoothstep(0.045, 0.16, gap)));
	float caustic = 1.0 - smoothstep(0.009, 0.048, gap);
	return mix(c, mix(SEAFOAM, OPAL, 0.76), caustic * (0.49 + 0.41 * cos(TAU * (uv.x + uv.y))));
}

float octagon(vec2 p) {
	vec2 a = abs(p);
	return max(max(a.x, a.y), (a.x + a.y) * 0.7071);
}

vec3 optics(vec2 p) {
	vec2 q = p - 0.5 * design_size;
	vec3 c = mix(INK, SLATE, 0.19);
	float reach = abs(q.x);
	c = mix(c, BRONZE, band(q.y, 0.0, 8.0) * fill(reach - 116.0));
	c = mix(c, COPPER, band(q.y, 0.0, 3.8) * fill(reach - 113.0));
	if (!option_b) {
		float r = length(q);
		float angle = atan(q.y, q.x + 0.001);
		c = mix(c, BRONZE, disc(q, 87.0));
		c = mix(c, BRASS, disc(q, 83.0));
		c = mix(c, COPPER, disc(q, 79.0));
		c = mix(c, INK, disc(q, 75.0));
		float turn = cos(angle + 0.028 * r + 0.4);
		vec3 optic = mix(VIOLET, AQUA, smoothstep(-0.74, 0.72, turn));
		float amber_cord = smoothstep(0.63, 0.97, sin(angle - 0.047 * r));
		optic = mix(optic, BRASS, 0.74 * amber_cord * smoothstep(12.0, 61.0, r));
		optic = mix(optic, OPAL, 0.48 * (1.0 - smoothstep(0.0, 48.0, r)));
		optic = mix(optic, LILAC, 0.53 * (1.0 - smoothstep(1.0, 6.0, abs(r - 47.0 - 6.0 * turn))));
		optic = mix(optic, SEAFOAM, 0.39 * band(r, 65.0, 1.8));
		optic = mix(optic, mix(SEAFOAM, OPAL, 0.5), 1.0 - smoothstep(0.0, 8.0, r));
		c = mix(c, optic, disc(q, 71.0));
		c = mix(c, COPPER, cut_box(vec2(reach - 85.0, q.y), vec2(12, 13), 5.0));
		return mix(c, BRASS, disc(vec2(reach - 85.0, q.y), 5.0));
	}
	float r = octagon(q);
	c = mix(c, BRONZE, fill(r - 85.0));
	c = mix(c, COPPER, fill(r - 81.0));
	c = mix(c, BRASS, fill(r - 75.0));
	c = mix(c, INK, fill(r - 72.0));
	float ang = atan(q.y, q.x + 0.001);
	float sector = floor((ang + PI + PI / 8.0) / (PI / 4.0));
	vec3 pane = mix(INDIGO, SEAFOAM, 0.23 + 0.48 * (0.5 + 0.5 * cos(sector * PI / 4.0)));
	float step_r = mod(r, 15.0) / 15.0;
	pane = mix(pane, OPAL, 0.10 + 0.27 * step_r);
	pane = mix(pane, DEEP, 0.48 * band(step_r * 15.0, 1.7, 1.3));
	pane = mix(pane, mix(HOT, OPAL, 0.57), fill(r - 11.0));
	return mix(c, pane, fill(r - 69.0));
}

vec3 translucent_structure(vec2 p) {
	vec2 uv = p / design_size;
	float wave = sin(TAU * uv.x);
	vec3 c = mix(INK, SLATE, 0.28);
	if (!option_b) {
		float distance_a = p.y - (57.0 - wave * 20.0);
		float distance_b = p.y - (63.0 + wave * 21.0);
		vec3 far_glass = glass(mix(AQUA, SEAFOAM, 0.50), uv);
		c = mix(c, far_glass, band(distance_a, 0.0, 24.0));
		c = mix(c, mix(OPAL, SEAFOAM, 0.68), band(abs(distance_a), 23.0, 1.8));
		float streak = distance_b + 10.0 * cos(TAU * uv.x);
		vec3 color = mix(INDIGO, VIOLET, smoothstep(-31.0, 5.0, streak));
		color = mix(color, mix(BRASS, ORANGE, 0.49), smoothstep(1.0, 26.0, streak));
		color = mix(color, LILAC, 0.30 * band(streak, -2.0, 7.0));
		vec3 overlap = mix(color, c, 0.26 * band(distance_a, 0.0, 22.0));
		c = mix(c, glass(overlap, uv), band(distance_b, 0.0, 29.0));
		float join = abs(wrap(p.x + 0.28 * distance_b, 96.0));
		c = mix(c, mix(VIOLET, BRASS, 0.34), fill(join - 0.95) * band(distance_b, 0.0, 28.0));
		return mix(c, mix(BRASS, LILAC, 0.43), band(abs(distance_b), 28.0, 1.25));
	}
	float x = abs(wrap(p.x - 32.0, 192.0));
	float across = abs(p.y - 64.0);
	float sleeve = smoothstep(17.0, 36.0, x);
	float radius = 39.0 + 8.0 * sleeve;
	c = mix(c, DEEP, fill(across - radius));
	vec3 vessel = glass(mix(AQUA, OPAL, 0.32), uv);
	vessel = mix(vessel, SEAFOAM, 0.57 * smoothstep(9.0, 28.0, across));
	c = mix(c, vessel, fill(across - radius + 3.0));
	float thread = p.y - 65.0 - 6.0 * wave;
	c = mix(c, mix(COPPER, ORANGE, 0.52), band(thread, 0.0, 13.0));
	c = mix(c, HONEY, band(thread, 1.5, 6.2));
	c = mix(c, OPAL, band(across, radius - 7.0, 1.4));
	c = mix(c, BRONZE, cut_box(vec2(x, across), vec2(12, 54), 5.0));
	c = mix(c, COPPER, cut_box(vec2(x, across), vec2(9, 50), 4.0));
	return mix(c, BRASS, band(x, 6.5, 1.4) * fill(across - 48.0));
}

vec3 molten_glass(vec2 p) {
	vec2 uv = p / design_size;
	if (!option_b) {
		float bend = 0.24 * sin(TAU * uv.x) + 0.10 * cos(TAU * (uv.x + uv.y));
		float t = uv.y + bend + 0.045 * sin(TAU * (2.0 * uv.x - uv.y));
		float current = 0.5 + 0.5 * sin(TAU * 2.0 * t);
		vec3 c = mix(EMBER, ORANGE, 0.18 + 0.78 * current);
		c = mix(c, HONEY, smoothstep(0.57, 0.94, current));
		float thread = abs(wrap(t + 0.025 * sin(TAU * uv.x) - 0.12, 0.5));
		c = mix(c, HOT, (1.0 - smoothstep(0.009, 0.029, thread)) * (0.62 + 0.26 * cos(TAU * uv.x)));
		return mix(c, mix(ORANGE, HONEY, 0.60), (1.0 - smoothstep(0.002, 0.010, abs(wrap(t - 0.29, 0.5)))) * 0.75);
	}
	// Wind the incoming filaments around the gather. They meet the next tile
	// as ordinary flowing strands beyond the stirring radius.
	vec2 q = (p - 0.5 * design_size) / vec2(1.45, 1.0);
	float turn = 6.7 * (1.0 - smoothstep(4.0, 93.0, length(q)));
	vec2 turned = vec2(q.x * cos(turn) - q.y * sin(turn), q.x * sin(turn) + q.y * cos(turn));
	vec2 flow = turned * vec2(1.45, 1.0) / design_size;
	float t = flow.y * 2.0 + 0.13 * cos(TAU * flow.x) + 0.06 * sin(TAU * (flow.x + flow.y));
	float current = 0.5 + 0.5 * cos(TAU * (t - 0.1));
	vec3 c = mix(mix(EMBER, ORANGE, 0.35), HONEY, smoothstep(0.06, 0.87, current));
	float thread = abs(wrap(t - 0.08, 1.0));
	c = mix(c, HOT, 0.88 * (1.0 - smoothstep(0.027, 0.084, thread)));
	return mix(c, mix(ORANGE, HOT, 0.65), 0.76 * (1.0 - smoothstep(0.006, 0.024, abs(wrap(t + 0.39, 1.0)))));
}

void fragment() {
	vec2 p = UV * design_size;
	vec3 pigment;
	switch (role) {
		case 1: pigment = lower_floor(p); break;
		case 2: pigment = curb(p); break;
		case 3: pigment = structural_wall(p); break;
		case 4: pigment = wall_cap(p); break;
		case 5: pigment = upper_floor(p); break;
		case 6: pigment = upper_border(p); break;
		case 7: pigment = ramp_deck(p); break;
		case 8: pigment = railguard(p); break;
		case 9: pigment = facade(p); break;
		case 10: pigment = cooling_channel(p); break;
		case 11: pigment = optics(p); break;
		case 12: pigment = translucent_structure(p); break;
		default: pigment = molten_glass(p); break;
	}
	COLOR = vec4(pigment, 1.0);
}
