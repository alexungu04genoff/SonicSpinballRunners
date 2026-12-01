shader_type canvas_item;
render_mode unshaded;

// Original color studies. Strip U follows the track. All lengths are in tile pixels.
uniform int role = 1;
uniform bool option_b = false;

const vec3 INK = vec3(0.073, 0.086, 0.134);
const vec3 NAVY = vec3(0.126, 0.158, 0.252);
const vec3 INDIGO = vec3(0.214, 0.259, 0.388);
const vec3 SLATE = vec3(0.302, 0.359, 0.465);
const vec3 PLUM = vec3(0.279, 0.191, 0.348);
const vec3 VIOLET = vec3(0.486, 0.350, 0.595);
const vec3 LILAC = vec3(0.727, 0.590, 0.763);
const vec3 PINK = vec3(0.976, 0.577, 0.754);
const vec3 DEEP_GREEN = vec3(0.096, 0.209, 0.224);
const vec3 ENAMEL = vec3(0.145, 0.355, 0.333);
const vec3 JADE = vec3(0.246, 0.504, 0.433);
const vec3 MINT = vec3(0.552, 0.858, 0.775);
const vec3 BRONZE = vec3(0.440, 0.279, 0.179);
const vec3 BRASS = vec3(0.764, 0.489, 0.199);
const vec3 GOLD = vec3(0.920, 0.700, 0.350);
const vec3 PALE = vec3(0.942, 0.851, 0.682);
const vec3 SILVER = vec3(0.641, 0.686, 0.707);

float fill(float distance_to_edge) {
	return 1.0 - smoothstep(-0.55, 0.55, distance_to_edge);
}

float band(float x, float center, float half_width) {
	return fill(abs(x - center) - half_width);
}

float centered_repeat(float x, float pitch) {
	return mod(x + pitch * 0.5, pitch) - pitch * 0.5;
}

float plate(vec2 p, vec2 center, vec2 half_size, float cut) {
	vec2 d = abs(p - center) - half_size;
	return fill(max(max(d.x, d.y), (d.x + d.y + cut) * 0.7071));
}

float bar(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 axis = b - a;
	float along = clamp(dot(p - a, axis) / dot(axis, axis), 0.0, 1.0);
	return fill(length(p - a - along * axis) - radius);
}

float ferrule(float x, float center, float pitch, float half_width) {
	return band(centered_repeat(x - center, pitch), 0.0, half_width);
}

vec3 bottom_floor(vec2 uv) {
	vec2 p = uv * 256.0;
	if (!option_b) {
		vec2 tile = vec2(mod(p.x + floor(p.y / 128.0) * 128.0, 256.0), mod(p.y, 128.0));
		vec3 c = mix(NAVY, INDIGO, plate(tile, vec2(128, 64), vec2(126, 62), 12.0));
		c = mix(c, mix(INDIGO, SLATE, 0.37), plate(tile, vec2(128, 64), vec2(120, 56), 10.0));
		vec2 corners = abs(tile - vec2(128, 64));
		float key = plate(corners, vec2(98, 46), vec2(11, 2.3), 1.6);
		c = mix(c, mix(BRONZE, GOLD, 0.35), key);
		return mix(c, INDIGO, plate(corners, vec2(85, 46), vec2(2, 2.3), 0.0));
	}
	vec2 tile = mod(p, 128.0);
	if (mod(floor(p.x / 128.0) + floor(p.y / 128.0), 2.0) > 0.5) {
		tile = vec2(128.0) - tile;
	}
	vec3 c = mix(DEEP_GREEN, mix(ENAMEL, INDIGO, 0.27), plate(tile, vec2(64), vec2(63), 3.0));
	float radius = length(tile - vec2(4, 124));
	float fan = max(max(band(radius, 37.0, 1.4), band(radius, 53.0, 1.4)), band(radius, 69.0, 1.4));
	fan *= fill(max(tile.x - 103.0, 19.0 - tile.y));
	return mix(c, mix(ENAMEL, JADE, 0.44), fan);
}

vec3 ground_border(vec2 p) {
	if (!option_b) {
		vec3 c = mix(BRONZE, GOLD, band(p.y, 28.0, 23.0));
		c = mix(c, BRASS, band(p.y, 49.0, 3.0));
		c = mix(c, INDIGO, band(p.y, 58.0, 3.2));
		float x = mod(p.x, 96.0);
		float slots = plate(vec2(mod(x, 12.0), p.y), vec2(6, 28), vec2(2.6, 9.0), 1.6);
		c = mix(c, BRONZE, slots * step(x, 34.0));
		return mix(c, BRONZE, band(centered_repeat(p.x + 4.0, 96.0), 0.0, 1.4));
	}
	vec2 tile = vec2(mod(p.x, 128.0), p.y);
	vec3 c = mix(DEEP_GREEN, ENAMEL, band(p.y, 32.0, 27.0));
	c = mix(c, INK, plate(tile, vec2(64, 32), vec2(53, 19), 7.0));
	c = mix(c, vec3(0.966, 0.656, 0.295), plate(tile, vec2(64, 32), vec2(48, 14), 5.0));
	c = mix(c, vec3(1.0, 0.835, 0.481), plate(tile, vec2(64, 31), vec2(44, 8), 3.0));
	float mullions = band(abs(tile.x - 64.0), 18.0, 2.0) * band(tile.y, 32.0, 14.0);
	return mix(c, BRONZE, mullions);
}

// Distance to two parallel pipes joined by a round return at the right.
float return_bend(vec2 p, float run, float radius) {
	if (p.x > 0.0) { return abs(length(p) - radius); }
	return length(vec2(max(-p.x - run, 0.0), abs(p.y) - radius));
}

vec3 wall(vec2 p) {
	if (!option_b) {
		vec3 c = mix(NAVY, INDIGO, plate(p, vec2(192, 72), vec2(189, 68), 8.0));
		c = mix(c, NAVY, plate(p, vec2(300, 72), vec2(51, 56), 9.0));
		float vents = plate(p, vec2(322, 74), vec2(13, 30), 3.0) * band(centered_repeat(p.y, 10.0), 0.0, 2.4);
		c = mix(c, SLATE, vents);
		float pipe = return_bend(p - vec2(234, 72), 207.0, 34.0);
		c = mix(c, BRONZE, fill(pipe - 11.0));
		c = mix(c, BRASS, fill(pipe - 8.0));
		float saddles = band(abs(p.y - 72.0), 34.0, 12.0) * max(band(p.x, 35.0, 5.0), band(p.x, 181.0, 5.0));
		return mix(c, GOLD, saddles);
	}
	vec3 c = mix(INK, DEEP_GREEN, band(p.y, 72.0, 54.0));
	c = mix(c, ENAMEL, max(band(p.y, 53.0, 3.0), band(p.y, 90.0, 3.0)));
	float x = abs(centered_repeat(p.x, 192.0));
	float diagonal = bar(vec2(x, p.y), vec2(0, 119), vec2(96, 25), 6.0);
	c = mix(c, VIOLET, diagonal);
	c = mix(c, PLUM, band(centered_repeat(p.x, 96.0), 0.0, 4.0));
	c = mix(c, VIOLET, max(band(p.y, 18.0, 9.0), band(p.y, 126.0, 9.0)));
	c = mix(c, LILAC, max(band(p.y, 8.0, 2.0), band(p.y, 136.0, 2.0)));
	float gusset = plate(vec2(centered_repeat(p.x, 96.0), abs(p.y - 72.0)), vec2(0, 53), vec2(11, 10), 4.0);
	c = mix(c, mix(PLUM, VIOLET, 0.5), gusset);
	return mix(c, GOLD, band(centered_repeat(p.x, 96.0), 0.0, 2.0) * band(abs(p.y - 72.0), 53.0, 2.0));
}

vec3 ledge(vec2 p) {
	if (!option_b) {
		vec3 c = mix(BRONZE, BRASS, band(p.y, 21.0, 20.0));
		c = mix(c, GOLD, band(p.y, 8.0, 5.0));
		c = mix(c, NAVY, band(p.y, 51.0, 8.0));
		vec2 tile = vec2(centered_repeat(p.x, 128.0), p.y);
		c = mix(c, BRONZE, plate(tile, vec2(0, 32), vec2(18, 30), 8.0));
		c = mix(c, GOLD, plate(tile, vec2(0, 30), vec2(13, 25), 6.0));
		return mix(c, BRONZE, band(tile.x, 0.0, 1.5) * band(p.y, 32.0, 22.0));
	}
	float x = mod(p.x, 96.0);
	float joint = centered_repeat(x - mix(8.0, 23.0, smoothstep(20.0, 39.0, p.y)), 96.0);
	vec3 c = mix(PLUM, VIOLET, band(p.y, 20.0, 18.0));
	c = mix(c, mix(PLUM, VIOLET, 0.5), band(p.y, 45.0, 8.0));
	c = mix(c, mix(INK, PLUM, 0.6), band(joint, 0.0, 2.2));
	return mix(c, LILAC, band(p.y, 58.0, 2.0));
}

vec3 upper_floor(vec2 uv) {
	vec2 p = uv * 256.0;
	if (!option_b) {
		vec2 tile = vec2(mod(p.x + 64.0 * floor(p.y / 64.0), 128.0), mod(p.y, 64.0));
		vec3 pewter = vec3(0.546, 0.510, 0.470);
		vec3 c = mix(mix(SLATE, BRONZE, 0.44), pewter, plate(tile, vec2(64, 32), vec2(62.5, 30.5), 4.0));
		float grooves = max(band(tile.y, 12.0, 1.4), band(tile.y, 18.0, 1.4));
		c = mix(c, mix(pewter, BRONZE, 0.46), grooves * plate(tile, vec2(52, 16), vec2(38, 6), 3.0));
		return mix(c, mix(pewter, GOLD, 0.38), plate(tile, vec2(109, 44), vec2(7, 3), 2.0));
	}
	vec3 c = mix(PLUM, mix(PLUM, VIOLET, 0.53), plate(p, vec2(128), vec2(125), 16.0));
	vec2 hatch = vec2(128, 128);
	c = mix(c, mix(NAVY, PLUM, 0.76), plate(p, hatch, vec2(97, 77), 25.0));
	c = mix(c, mix(VIOLET, SLATE, 0.46), plate(p, hatch, vec2(93, 73), 24.0));
	float handle = plate(p, vec2(128, 175), vec2(18, 3.8), 2.5);
	c = mix(c, PLUM, handle);
	vec2 corners = abs(p - hatch);
	return mix(c, mix(LILAC, SLATE, 0.6), plate(corners, vec2(88, 44), vec2(1.8, 8), 1.0));
}

vec3 upper_border(vec2 p) {
	if (!option_b) {
		float pitch = 24.0;
		float key = floor(mod(p.x, 192.0) / pitch);
		vec3 c = mix(BRONZE, PALE, band(p.y, 33.0, 23.0));
		c = mix(c, BRONZE, ferrule(p.x, 0.0, pitch, 1.2) * band(p.y, 33.0, 24.0));
		float short_key = float(key != 0.0 && key != 3.0 && key != 7.0);
		float inset = plate(vec2(mod(p.x, pitch), p.y), vec2(5, 21), vec2(4, 13), 1.0);
		c = mix(c, INDIGO, inset * short_key);
		return mix(c, GOLD, max(band(p.y, 6.0, 3.0), band(p.y, 59.0, 2.5)));
	}
	vec3 c = mix(PLUM, VIOLET, band(p.y, 32.0, 27.0));
	c = mix(c, NAVY, band(p.y, 32.0, 15.0));
	c = mix(c, MINT, band(abs(p.y - 32.0), 9.0, 2.3));
	vec2 tile = vec2(centered_repeat(p.x, 128.0), p.y);
	c = mix(c, VIOLET, plate(tile, vec2(0, 32), vec2(12, 20), 6.0));
	return mix(c, LILAC, plate(tile, vec2(0, 32), vec2(4, 4), 2.0));
}

vec3 ramp(vec2 p) {
	float across = abs(p.y - 128.0);
	if (!option_b) {
		vec3 c = mix(INDIGO, SLATE, band(across, 0.0, 96.0));
		c = mix(c, mix(INDIGO, SLATE, 0.22), ferrule(p.x, 40.0, 128.0, 1.9));
		c = mix(c, NAVY, band(across, 76.0, 9.0));
		c = mix(c, GOLD, band(across, 76.0, 3.8));
		return mix(c, BRASS, band(across, 92.0, 1.8));
	}
	vec2 tile = vec2(centered_repeat(p.x, 64.0), across);
	vec3 c = mix(DEEP_GREEN, ENAMEL, band(across, 0.0, 110.0));
	c = mix(c, mix(ENAMEL, JADE, 0.56), plate(tile, vec2(0, 0), vec2(23, 96), 10.0));
	float grooves = band(abs(tile.x), 15.0, 1.4) * band(across, 53.0, 32.0);
	c = mix(c, ENAMEL, grooves);
	return mix(c, mix(ENAMEL, MINT, 0.52), band(across, 119.0, 2.2));
}

vec3 rail(vec2 p) {
	if (!option_b) {
		vec3 c = mix(NAVY, BRASS, band(p.y, 32.0, 24.0));
		c = mix(c, GOLD, band(p.y, 24.0, 8.0));
		c = mix(c, BRONZE, ferrule(p.x, 0.0, 128.0, 14.0) * band(p.y, 32.0, 30.0));
		c = mix(c, SILVER, ferrule(p.x, 0.0, 128.0, 11.0) * band(p.y, 32.0, 27.0));
		return mix(c, SLATE, ferrule(p.x, 0.0, 128.0, 2.0) * band(p.y, 32.0, 27.0));
	}
	float axis = abs(p.y - 32.0);
	vec3 c = mix(INK, ENAMEL, band(axis, 15.0, 12.0));
	c = mix(c, JADE, band(axis, 18.0, 3.0));
	vec2 tile = vec2(centered_repeat(p.x, 96.0), p.y);
	c = mix(c, PLUM, plate(tile, vec2(0, 32), vec2(12, 32), 5.0));
	c = mix(c, VIOLET, plate(tile, vec2(0, 32), vec2(8, 29), 4.0));
	return mix(c, GOLD, plate(tile, vec2(0, 32), vec2(3.2, 3.2), 1.8));
}

float arch(vec2 p, float half_width, float bottom) {
	float crown = length(vec2(p.x, min(p.y, 0.0))) - half_width;
	return fill(max(crown, p.y - bottom));
}

vec3 facade(vec2 p) {
	if (!option_b) {
		vec2 window = vec2(centered_repeat(p.x - 96.0, 192.0), p.y - 84.0);
		vec3 c = mix(NAVY, INDIGO, band(p.y, 87.0, 78.0));
		c = mix(c, mix(BRONZE, BRASS, 0.64), arch(window, 61.0, 61.0));
		c = mix(c, INK, arch(window, 53.0, 54.0));
		float pane = arch(window, 46.0, 47.0);
		c = mix(c, mix(BRASS, GOLD, 0.45), pane);
		float fan = max(band(window.x, 0.0, 2.4), band(abs(window.x) + window.y, 0.0, 3.2) * step(window.y, 0.0));
		float frame = max(fan, max(band(window.y, 0.0, 3.5), band(window.y, 24.0, 2.5)));
		c = mix(c, BRONZE, pane * frame);
		c = mix(c, SLATE, band(abs(window.x), 81.0, 3.0) * band(p.y, 86.0, 66.0));
		return mix(c, BRASS, max(band(p.y, 14.0, 2.5), band(p.y, 158.0, 4.5)));
	}
	vec3 c = PLUM;
	vec2 block = vec2(centered_repeat(p.x - 96.0, 192.0), p.y);
	c = mix(c, mix(INK, PLUM, 0.48), plate(block, vec2(0, 99), vec2(83, 68), 10.0));
	c = mix(c, mix(PLUM, VIOLET, 0.74), plate(block, vec2(-17, 88), vec2(49, 77), 6.0));
	c = mix(c, PLUM, plate(block, vec2(-17, 87), vec2(40, 61), 3.0));
	float windows = band(centered_repeat(p.y - 40.0, 18.0), 0.0, 2.8);
	c = mix(c, LILAC, windows * plate(block, vec2(-17, 86), vec2(33, 54), 1.0));
	c = mix(c, PINK, plate(block, vec2(50, 84), vec2(4, 32), 2.0));
	return mix(c, VIOLET, band(p.y, 161.0, 3.0));
}

// Glass only. The post study gives caps, cages and sockets separate metal surfaces.
vec3 glass(vec2 uv) {
	if (!option_b) {
		float flute = 0.5 + 0.5 * cos(uv.x * TAU * 8.0);
		vec3 opal = mix(vec3(0.990, 0.848, 0.570), vec3(1.0, 0.965, 0.813), smoothstep(0.06, 0.73, flute));
		return mix(opal, vec3(1.0, 0.910, 0.708), 0.28 * band(uv.y * 64.0, 54.0, 3.0));
	}
	float rib = 0.5 + 0.5 * cos(uv.y * TAU * 5.0);
	vec3 honey = mix(vec3(0.921, 0.548, 0.218), vec3(1.0, 0.827, 0.434), smoothstep(0.02, 0.48, rib));
	return mix(honey, vec3(1.0, 0.892, 0.571), 0.36 * (0.5 + 0.5 * cos(uv.x * TAU * 4.0)));
}

vec3 instruments(vec2 p) {
	if (!option_b) {
		vec3 c = mix(NAVY, INDIGO, band(p.y, 77.0, 61.0));
		float pipe_id = floor(p.x / 48.0);
		float x = centered_repeat(p.x - 24.0, 48.0);
		float top = 17.0 + 13.0 * abs(3.5 - pipe_id);
		c = mix(c, BRASS, band(x, 0.0, 13.0) * step(top, p.y));
		c = mix(c, GOLD, band(x, 0.0, 17.0) * band(p.y, top, 4.0));
		float mouth = plate(vec2(x, p.y), vec2(0, top + 16.0), vec2(8.5, 5), 3.0);
		c = mix(c, BRONZE, mouth);
		c = mix(c, PALE, band(x, 0.0, 15.0) * band(p.y, 107.0, 3.0));
		return mix(c, BRONZE, band(p.y, 134.0, 5.0));
	}
	vec3 c = mix(DEEP_GREEN, ENAMEL, plate(p, vec2(192, 72), vec2(185, 65), 14.0));
	float return_pipe = return_bend(vec2(114.0 - p.x, p.y - 92.0), 116.0, 17.0);
	c = mix(c, BRONZE, fill(return_pipe - 7.0));
	c = mix(c, BRASS, fill(return_pipe - 4.5));
	c = mix(c, GOLD, bar(p, vec2(60, 75), vec2(227, 75), 4.5));
	c = mix(c, PALE, plate(p, vec2(57, 75), vec2(5, 7.5), 2.0));
	float key_x = centered_repeat(p.x - 146.0, 23.0);
	float valves = band(p.x, 169.0, 34.0);
	c = mix(c, GOLD, valves * band(key_x, 0.0, 5.0) * band(p.y, 74.0, 26.0));
	c = mix(c, BRASS, valves * band(key_x, 0.0, 2.5) * band(p.y, 43.0, 6.0));
	c = mix(c, PALE, valves * band(key_x, 0.0, 7.0) * band(p.y, 36.0, 2.3));
	float flare = clamp((p.x - 209.0) / 106.0, 0.0, 1.0);
	float horn = band(p.y, 75.0, 4.5 + 32.0 * flare * flare * flare) * band(p.x, 262.0, 53.0);
	c = mix(c, GOLD, horn);
	float mouth = length((p - vec2(315, 75)) / vec2(0.30, 1.0));
	c = mix(c, BRASS, fill(mouth - 37.0));
	c = mix(c, BRONZE, fill(mouth - 32.5));
	c = mix(c, mix(INK, BRONZE, 0.48), fill(mouth - 19.0));
	float lugs = plate(abs(p - vec2(192, 72)), vec2(165, 48), vec2(3.5), 2.0);
	return mix(c, JADE, lugs);
}

float skyline_height(float id) {
	return fract(sin(id * 71.73 + 9.2) * 1887.8);
}

vec3 skyline(vec2 uv) {
	vec2 p = uv * vec2(512, 176);
	float phase = uv.x * TAU;
	if (!option_b) {
		vec3 c = mix(vec3(0.071, 0.085, 0.218), vec3(0.340, 0.285, 0.525), uv.y);
		vec2 stars = p / 32.0;
		vec2 cell = floor(stars);
		float seed = skyline_height(mod(cell.x, 16.0) + cell.y * 16.0);
		vec2 d = (fract(stars) - vec2(0.19 + seed * 0.59, 0.22 + fract(seed * 19.0) * 0.51)) * 32.0;
		float star = fill(abs(d.x) + abs(d.y) - 1.0 - seed * 0.9);
		if (seed > 0.74) { star = max(star, max(band(d.x, 0.0, 0.62) * band(d.y, 0.0, 3.5), band(d.y, 0.0, 0.62) * band(d.x, 0.0, 2.6))); }
		c = mix(c, mix(LILAC, MINT, seed), star * step(0.34, seed));
		float id = floor(p.x / 32.0);
		float x = centered_repeat(p.x - 16.0, 32.0);
		float tower = skyline_height(id + 17.0);
		float top = 99.0 + 24.0 * tower;
		float width = 8.0 + 6.0 * tower;
		c = mix(c, INDIGO, band(x, 0.0, width) * fill(top - p.y));
		c = mix(c, INDIGO, band(x, 0.0, width * 0.68) * fill(top - 6.0 - p.y));
		float crown = band(x, 0.0, width * 0.38) * fill(top - 12.0 - p.y);
		c = mix(c, INDIGO, crown);
		c = mix(c, mix(INDIGO, MINT, 0.38), band(x, 0.0, width - 3.0) * band(p.y, top + 8.0, 1.1));
		if (id == 3.0 || id == 10.0) {
			float dome = length((vec2(x, p.y) - vec2(0, top - 7.0)) * vec2(1.0, 1.55));
			c = mix(c, mix(VIOLET, NAVY, 0.52), fill(dome - 8.8));
			c = mix(c, LILAC, band(x, 0.0, 0.75) * band(p.y, top - 16.0, 4.0));
		}
		float arch_top = 143.0 + 2.0 * sin(phase * 2.0);
		c = mix(c, NAVY, band(p.y, arch_top, 2.8));
		float viaduct = fill(arch_top + 1.0 - p.y) * (1.0 - arch(vec2(centered_repeat(p.x, 64.0), p.y - 174.0), 27.0, 25.0));
		return mix(c, NAVY, viaduct);
	}
	vec3 c = mix(vec3(0.127, 0.057, 0.142), vec3(0.674, 0.252, 0.287), pow(uv.y, 0.82));
	float cloud = p.y - 22.0 - 8.0 * sin(phase) - 4.0 * sin(phase * 3.0 + 0.7) - 5.0 * max(0.0, sin(phase * 5.0));
	c = mix(c, vec3(0.289, 0.113, 0.197), 0.66 * smoothstep(0.0, 9.0, cloud) * (1.0 - smoothstep(13.0, 25.0, cloud)));
	cloud = p.y - 63.0 - 6.0 * sin(phase * 2.0 + 1.0) - 5.0 * sin(phase);
	c = mix(c, vec3(0.638, 0.256, 0.295), 0.58 * (1.0 - smoothstep(2.0, 13.0, abs(cloud))));
	for (int layer = 0; layer < 2; layer++) {
		float pitch = layer == 0 ? 32.0 : 64.0;
		float shifted = p.x + (layer == 0 ? 11.0 : 0.0);
		float id = mod(floor(shifted / pitch), 512.0 / pitch);
		float x = centered_repeat(shifted - pitch * 0.5, pitch);
		float seed = skyline_height(id + float(layer) * 22.0);
		bool landmark = layer == 1 && (id == 2.0 || id == 5.0);
		float top = (layer == 0 ? 92.0 : 75.0) + seed * 49.0;
		if (landmark) { top = id == 5.0 ? 35.0 : 51.0; }
		float roof = top + (abs(x) > pitch * 0.21 ? 9.0 : 0.0) + (abs(x) > pitch * 0.36 ? 21.0 : 0.0);
		vec3 body = layer == 0 ? vec3(0.351, 0.170, 0.270) : vec3(0.197, 0.115, 0.209);
		c = mix(c, body, fill(roof - p.y) * band(x, 0.0, pitch * (0.32 + seed * 0.15)));
		if (layer == 1) {
			c = mix(c, body, band(x, 2.0, 0.8) * band(p.y, top - 4.0, 5.0));
			float windows = band(x, 1.0, 12.0) * max(band(p.y, top + 14.0, 1.2), band(p.y, top + 20.0, 1.2));
			c = mix(c, mix(body, PINK, 0.60), windows);
			if (landmark) {
				c = mix(c, mix(body, LILAC, 0.45), band(abs(x + 2.0), 3.0, 0.9) * band(p.y, top + 54.0, 21.0));
				c = mix(c, mix(body, PINK, 0.68), band(x, 2.0, 1.1) * band(p.y, top - 9.0, 1.0));
			}
		}
	}
	float bridge = 150.0 - 5.0 * sin(phase) - 5.0 * sin(phase * 2.0);
	c = mix(c, mix(INK, PLUM, 0.42), band(p.y, bridge, 3.0));
	return c;
}

void fragment() {
	vec3 c;
	vec2 strip = UV * vec2(384, 64);
	if (role == 1) { c = bottom_floor(UV); }
	else if (role == 2) { c = ground_border(strip); }
	else if (role == 3) { c = wall(UV * vec2(384, 144)); }
	else if (role == 4) { c = ledge(strip); }
	else if (role == 5) { c = upper_floor(UV); }
	else if (role == 6) { c = upper_border(strip); }
	else if (role == 7) { c = ramp(UV * 256.0); }
	else if (role == 8) { c = rail(strip); }
	else if (role == 9) { c = facade(UV * vec2(384, 176)); }
	else if (role == 10) { c = glass(UV); }
	else if (role == 11) { c = instruments(UV * vec2(384, 144)); }
	else { c = skyline(UV); }
	COLOR = vec4(c, 1.0);
}
