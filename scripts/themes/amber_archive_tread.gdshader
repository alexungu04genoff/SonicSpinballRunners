shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/atmosphere/hue.gdshaderinc"

uniform sampler2D artwork : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float period = 1.55;

void fragment() {
	// 7B has two longitudinal runners. Map its complete width onto every bank and loop.
	vec2 uv = vec2(UV2.x, UV.y / period);
	float inset = 0.5 / float(textureSize(artwork, 0).x);
	vec2 sample_uv = vec2(clamp(uv.x, inset, 1.0 - inset), uv.y);
	ALBEDO = atmosphere_shift(textureGrad(artwork, sample_uv, dFdx(uv), dFdy(uv)).rgb);
	ROUGHNESS = 0.84;
	SPECULAR = 0.21;
}
