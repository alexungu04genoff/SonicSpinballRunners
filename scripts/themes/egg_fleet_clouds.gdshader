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

float cloud_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(cloud_hash(cell), cloud_hash(cell + vec2(1, 0)), f.x),
	           mix(cloud_hash(cell + vec2(0, 1)), cloud_hash(cell + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = world_xz * 0.12;
	// Warp the smoothed lattice so broad cloud contours do not trace square cells.
	p += (vec2(cloud_noise(p * 0.65 + vec2(7.1, 13.4)),
	           cloud_noise(p * 0.65 + vec2(19.7, 3.2))) - 0.5) * 1.4;
	float n = cloud_noise(p) * 0.62 + cloud_noise(p * 2.1) * 0.26 + cloud_noise(p * 4.3) * 0.12;
	float clouds = smoothstep(0.52, 0.72, n);
	float waves = cloud_noise(world_xz * vec2(1.8, 3.4));
	vec3 ocean = mix(vec3(0.015, 0.16, 0.29), vec3(0.025, 0.34, 0.48), waves);
	vec3 cloud_color = mix(vec3(0.58, 0.69, 0.79), vec3(0.87, 0.92, 0.96), n);
	ALBEDO = mix(ocean, cloud_color, clouds);
	ROUGHNESS = 1.0;
}
