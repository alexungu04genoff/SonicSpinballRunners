shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D body_texture : source_color, filter_linear_mipmap;
uniform sampler2D gold_texture : source_color, filter_linear, repeat_disable;
uniform bool color_feathers = false;
uniform vec3 feather_color : source_color = vec3(1.0);
uniform bool rainbow = false;
varying vec2 reflection_uv;
varying vec3 reflection;
varying float feather_height;

void vertex() {
	vec3 view_normal = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	reflection_uv = vec2(0.5 + view_normal.x * 0.5, 0.5 - view_normal.y * 0.5);
	// Body and Wing share a local Z axis from the tail to the crest.
	feather_height = VERTEX.z + VERTEX.x * 0.42;
}

vec3 rainbow_tint(float h) {
	vec3 tint = mix(vec3(0.64, 0.10, 1.0), vec3(0.02, 0.28, 1.0), smoothstep(0.01, 0.13, h));
	tint = mix(tint, vec3(0.02, 0.86, 0.41), smoothstep(0.13, 0.24, h));
	tint = mix(tint, vec3(1.0, 0.82, 0.025), smoothstep(0.24, 0.34, h));
	return mix(tint, vec3(1.0, 0.045, 0.16), smoothstep(0.34, 0.45, h));
}

void fragment() {
	vec4 body = texture(body_texture, UV);
	ALBEDO = 2.0 * body.rgb;
	reflection = 2.0 * body.a * texture(gold_texture, reflection_uv).rgb;
	// The beak has its own UV island on the 256 px Runners animal atlas.
	vec2 texel = UV * 256.0;
	bool beak = texel.x > 142.5 && texel.y > 40.0 && texel.y < 54.0;
	bool pupil = texel.x > 88.0 && texel.x < 92.0 && texel.y > 25.0 && texel.y < 33.0;
	if (color_feathers && !beak && !pupil) {
		// The blue channel separates the pale eye and bib markings from ochre feathers.
		vec3 linear_body = OUTPUT_IS_SRGB ? pow(body.rgb, vec3(2.2)) : body.rgb;
		float mask = 1.0;
		if (texel.x < 99.0 && texel.y > 14.0 && texel.y < 76.0) {
			mask = (1.0 - smoothstep(0.0, 0.06, linear_body.b)) * smoothstep(0.006, 0.026, linear_body.r);
		}
		vec3 tint = rainbow ? rainbow_tint(feather_height) : feather_color;
		if (rainbow && OUTPUT_IS_SRGB) {
			tint = pow(tint, vec3(1.0 / 2.2));
		}
		// Preserve the painted shading and a soft, color-neutral glint.
		float shade = 0.16 + 0.84 * linear_body.r / 0.28;
		ALBEDO = mix(ALBEDO, tint * (OUTPUT_IS_SRGB ? sqrt(shade) : shade), mask);
		reflection = mix(reflection, vec3(0.09 * reflection.r), mask);
	}
}

void light() {
	float response = clamp(0.5 + 0.5 * dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += response * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += response * ATTENUATION * reflection;
}
