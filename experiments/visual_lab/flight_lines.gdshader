shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color;
uniform float phase;
uniform float strength;

// Plane UV runs from the leading edge (local +Z) back along the slipstream.
float ribbon(float x, float t, float lane, float offset) {
	float cycle = fract(phase * 2.2 + offset);
	float start = cycle * 0.45;
	float u = (t - start) / 0.54;
	float taper = max(0.0, 1.0 - abs(u * 2.0 - 1.0));
	float center = lane + 0.19 * sin(3.8 * t) + 0.13 * t;
	float width = 0.050 * taper;
	float coverage = 1.0 - smoothstep(width, width + max(fwidth(x), 0.006), abs(x - center));
	return coverage * smoothstep(0.0, 0.12, taper)
		* smoothstep(0.0, 0.12, cycle) * (1.0 - smoothstep(0.85, 1.0, cycle));
}

void fragment() {
	float side = UV.x * 2.0 - 1.0;
	float x = abs(side);
	float t = 1.0 - UV.y;
	float offset = side > 0.0 ? 0.32 : 0.0;
	float outer = ribbon(x, t, 0.58, offset);
	float inner = ribbon(x, t, 0.28, offset + 0.58);
	ALBEDO = mix(tint.rgb, vec3(1.0), 0.55 * inner);
	ALPHA = max(outer, inner) * strength;
}
