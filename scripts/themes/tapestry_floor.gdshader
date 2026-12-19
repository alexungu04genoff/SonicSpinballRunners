shader_type spatial;
#include "res://scripts/atmosphere/hue.gdshaderinc"

uniform sampler2D artwork : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flower : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D inlay_layout : hint_default_black, filter_nearest, repeat_disable;
uniform vec2 first_panel = vec2(0.0);
uniform float panel_width = 0.75;

void fragment() {
	// The floor mesh supplies Act-local metres. Streaming a translated Act carries its inlay with it.
	vec2 panel = (UV - first_panel) / panel_width;
	vec2 dx = dFdx(panel);
	vec2 dy = dFdy(panel);
	ivec2 cell = ivec2(floor(panel * 0.5));
	ivec2 layout_size = textureSize(inlay_layout, 0);
	bool inside = all(greaterThanEqual(cell, ivec2(0))) && all(lessThan(cell, layout_size));
	vec3 seat = texelFetch(inlay_layout, clamp(cell, ivec2(0), layout_size - 1), 0).rgb;
	// RG stores the chosen centre in sixteenths of one panel, aligned to the basketweave.
	vec2 motif = panel - vec2(cell) * 2.0 - round(seat.rg * 255.0) / 16.0 + 0.5;
	bool patterned = inside && seat.b > 0.5 && all(greaterThanEqual(motif, vec2(0.0))) && all(lessThan(motif, vec2(1.0)));
	// Let the flax show through the coloured inlay at the existing weave scale.
	vec3 dye = textureGrad(artwork, panel, dx, dy).rgb;
	// Leave the centre rosettes at their authored seats and separate the flax
	// from the more saturated silk on the raised balconies.
	dye *= vec3(.94, .88, .81);
	if (patterned) dye = mix(dye, textureGrad(flower, motif, dx, dy).rgb, .52);
	ALBEDO = atmosphere_shift(dye);
	ROUGHNESS = 0.94;
	SPECULAR = 0.18;
}
