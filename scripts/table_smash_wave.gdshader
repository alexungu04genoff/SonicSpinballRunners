shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color;
uniform float phase;
uniform float relative_ball_radius;

void vertex() {
	float angle = UV.x * TAU;
	float spread = smoothstep(0.0, 0.94, phase);
	float radius = mix(min(relative_ball_radius * 1.3, 0.15), 1.0, spread);
	// A slightly uneven front settles onto the actual perimeter as it lands.
	float ripple = sin(angle * 3.0 + 0.7) + 0.6 * sin(angle * 5.0 - 0.9);
	radius *= 1.0 - (1.6 + ripple) * 0.015 * (1.0 - spread);
	float width = min(radius * 0.64, relative_ball_radius * 1.9 + radius * 0.05);
	VERTEX.xz = normalize(VERTEX.xz) * (radius - width * (1.0 - UV.y));
}

void fragment() {
	float across = UV.y;
	float angle = UV.x * TAU;
	// A pale lip leads a wash of runner color. Short broken arcs peel off behind it.
	float lip = smoothstep(0.69, 0.86, across);
	float crest = smoothstep(0.29, 0.66, across) * (1.0 - smoothstep(0.93, 1.0, across));
	float arcs = smoothstep(-0.15, 0.45, sin(3.0 * angle) + 0.75 * cos(5.0 * angle + 0.6));
	float echo = arcs * smoothstep(0.025, 0.10, across) * (1.0 - smoothstep(0.13, 0.22, across));
	ALBEDO = mix(tint.rgb, vec3(1.0, 0.96, 0.86), 0.65 * lip + 0.25 * echo);
	ALPHA = max(0.84 * crest, 0.54 * echo) * (1.0 - smoothstep(0.61, 1.0, phase));
}
