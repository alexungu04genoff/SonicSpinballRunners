shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/atmosphere/hue.gdshaderinc"

uniform sampler2D artwork : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D apertures : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float period = 0.62;

void fragment() {
	vec2 uv = vec2(UV.x * 0.48 / period, UV.y);
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float inset = 0.5 / float(textureSize(artwork, 0).y);
	uv.y = clamp(uv.y, inset, 1.0-inset);
	ALBEDO = atmosphere_shift(textureGrad(artwork,uv,dx,dy).rgb);
	EMISSION = vec3(1.0,0.17,0.018) * 2.8 * textureGrad(apertures,uv,dx,dy).r;
	ROUGHNESS = 0.79;
	SPECULAR = 0.25;
}
