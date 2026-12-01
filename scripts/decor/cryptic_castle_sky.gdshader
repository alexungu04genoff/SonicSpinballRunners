shader_type sky;
uniform sampler2D storm : source_color, repeat_enable, filter_linear;
uniform vec3 ink_color = vec3(1.0);
uniform float ink_strength = 0.0;

void sky() {
	float bearing = atan(EYEDIR.x, -EYEDIR.z);
	float height_angle = asin(clamp(EYEDIR.y,-1.0,1.0));
	// Give the painted crescent the same angular scale as the court. The rest
	// of the dome uses the cloud-only left half of this same panorama.
	float front = clamp(bearing,-0.83,0.83);
	float longitude = 0.49 + front/1.82;
	if (abs(bearing)>0.83) {
		float remainder = (abs(bearing)-0.83)/(PI-0.83);
		longitude = mix(longitude, bearing>0.0 ? 1.24 : 0.24, remainder);
	}
	vec2 uv = vec2(longitude, clamp(0.67 - height_angle*2.00, 0.001, 0.999));
	vec3 painted = texture(storm, uv).rgb;
	painted = mix(painted, vec3(.039,.015,.029), smoothstep(.255,.39,height_angle));
	// Continue the lower cloud bank into the ravine, below its painted horizon.
	vec3 panorama = mix(painted, vec3(0.090,0.032,0.052), smoothstep(0.015,0.168,-height_angle));
	// Preserve the painted moon and cloud values when changing the sky's ink.
	float value = dot(panorama, vec3(0.2126, 0.7152, 0.0722));
	vec3 ink = ink_color / max(max(ink_color.r, max(ink_color.g, ink_color.b)), 0.001);
	COLOR = mix(panorama, value * ink, ink_strength);
}
