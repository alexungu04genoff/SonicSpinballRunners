shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Distant ocean remains visible between broad cloud patches and solid billows.
// Native lighting lets the Lab's sun, ambient fill and fog reach both layers.
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float cloud_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud_patch(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float cover = 0.0;
	// Neighboring rounded clusters cross cell boundaries; no corner-value tiles.
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 offset = vec2(float(x), float(y));
			vec2 seed = cell + offset;
			float r = cloud_hash(seed);
			vec2 center = vec2(r, cloud_hash(seed + vec2(23.7, 9.2))) * 0.6 + 0.2;
			vec2 q = f - offset - center;
			float angle = r * 6.283185;
			q = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * q;
			q /= vec2(0.36, 0.24) * (0.8 + r * 0.35);
			float middle = 1.0 - smoothstep(0.12, 1.0, dot(q, q));
			vec2 side_a = (q - vec2(0.65, 0.18)) / 0.72;
			vec2 side_b = (q + vec2(0.6, 0.15)) / 0.68;
			float sides = max(1.0 - smoothstep(0.12, 1.0, dot(side_a, side_a)),
			                 1.0 - smoothstep(0.12, 1.0, dot(side_b, side_b)));
			cover = max(cover, max(middle, sides));
		}
	}
	return cover;
}

void fragment() {
	float clouds = cloud_patch(world_xz * 0.075);
	float waves = 0.5 + 0.2 * sin(world_xz.x * 0.9 + sin(world_xz.y * 0.45))
	              + 0.15 * sin(world_xz.y * 1.8 + world_xz.x * 0.24)
	              + 0.1 * sin(world_xz.x * 3.2 + world_xz.y * 2.8);
	vec3 ocean = mix(vec3(0.015, 0.20, 0.32), vec3(0.022, 0.28, 0.40), waves);
	vec3 cloud_color = mix(vec3(0.58, 0.69, 0.79), vec3(0.87, 0.92, 0.96), clouds);
	ALBEDO = mix(ocean, cloud_color, clouds);
	ROUGHNESS = 1.0;
}
