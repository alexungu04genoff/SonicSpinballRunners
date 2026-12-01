shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying vec2 world_xz;
void vertex() {
	world_xz = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
void fragment() {
	float drift = 0.13*TIME;
	float bank = sin(world_xz.y*.52+sin(world_xz.x*.47+drift)*1.5+drift);
	float ripple = sin(world_xz.x*.62+world_xz.y*.34-drift);
	float density = smoothstep(-1.0,1.1,bank+.38*ripple);
	ALBEDO = mix(vec3(.045,.018,.035),vec3(.21,.068,.071),density);
	ALPHA = (.52+.39*density)*(1.0-smoothstep(16.0,37.0,length(world_xz-vec2(0,-4))));
}
