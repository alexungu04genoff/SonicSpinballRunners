shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D burst : filter_nearest, repeat_disable;
uniform vec4 tint : source_color;
uniform int cel = 0;

void vertex() {
	// Keep the sheet upright in every camera and scale it with the live ball.
	float scale = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(vec4(scale, 0.0, 0.0, 0.0), vec4(0.0, scale, 0.0, 0.0),
		vec4(0.0, 0.0, scale, 0.0), MODELVIEW_MATRIX[3]);
}

void fragment() {
	vec4 pixel = texture(burst, vec2((UV.x + float(cel)) / 8.0, UV.y));
	if (pixel.a < 0.5) { discard; }
	float ink = pixel.r;
	vec3 soot = mix(vec3(0.065, 0.048, 0.085), tint.rgb, 0.18);
	vec3 color = mix(soot, tint.rgb * 0.48, step(0.30, ink));
	color = mix(color, tint.rgb, step(0.49, ink));
	color = mix(color, mix(tint.rgb, vec3(1.0, 0.80, 0.42), 0.60), step(0.69, ink));
	ALBEDO = mix(color, vec3(1.0, 0.96, 0.79), step(0.89, ink));
}
