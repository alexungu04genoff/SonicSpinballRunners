shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 tint : source_color;
uniform vec4 accent : source_color;
uniform float phase = 0.0;
uniform float travel = 0.0;
varying float along;

void vertex() {
	along = VERTEX.y * 0.5 + 0.5;
	float width = mix(2.15, 0.18, along);
	VERTEX.xz *= width;
	VERTEX.y = mix(-1.55, mix(6.0, 7.2, travel), along);
	NORMAL = normalize(vec3(NORMAL.x / width, NORMAL.y / 4.2, NORMAL.z / width));
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float rim = 1.0 - smoothstep(0.18, 0.56, facing);
	// Long flutes break into staggered, pointed licks toward the tail.
	float flute = cos(TAU * (UV.x * 7.0 + along * 0.26));
	float beat = cos(TAU * (along * 1.65 - phase * 3.2));
	float lick = smoothstep(0.25, 0.47, flute - along * 0.85 + beat * 0.24);
	float collar = 1.0 - smoothstep(0.008, 0.028, abs(along - 0.13 - flute * 0.018));
	float edge = rim * (1.0 - smoothstep(0.30, 0.88, along));
	float highlight = max(collar * rim, lick * smoothstep(0.55, 0.95, flute));
	ALBEDO = mix(tint.rgb, accent.rgb, lick * 0.8);
	ALBEDO = mix(ALBEDO, vec3(1.0), highlight * 0.52);
	ALPHA = (1.0 - smoothstep(0.70, 1.0, along))
		* clamp(edge * 0.90 + lick * 0.48 + collar * 0.42, 0.0, 0.94);
}
