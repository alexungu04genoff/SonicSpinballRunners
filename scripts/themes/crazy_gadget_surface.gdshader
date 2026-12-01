shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/atmosphere/hue.gdshaderinc"
#include "res://scripts/themes/rooftop_normal.gdshaderinc"

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D response_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 enamel : source_color = vec4(1.0);
uniform vec4 panel_color : source_color = vec4(1.0);
uniform vec4 panel_reference : source_color = vec4(1.0);
uniform vec4 insert_color : source_color = vec4(1.0);
uniform vec4 insert_reference : source_color = vec4(1.0);
uniform bool red_inserts = false;
uniform float block_glow = 0.0;
uniform float emission_scale = 1.0;
uniform vec2 period = vec2(1.0);
uniform int chart = 0;
varying vec3 world_position;
varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_position = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec2 uv = UV / period;
	if (chart == 0) { uv = world_position.xz / period; }
	if (chart == 1) { uv = vec2(UV.x, -UV.y) / period; }
	if (chart == 3) { uv = vec2(UV2.x, UV.y / period.y); }
	if (chart == 4) {
		vec3 n = abs(local_normal);
		uv = (n.y > 0.6 ? local_position.xz : (n.x > 0.6 ? local_position.zy * vec2(1.0,-1.0) : local_position.xy * vec2(1.0,-1.0))) + 0.5;
	}
	vec3 source = texture(albedo_texture, uv).rgb;
	vec3 plate = source;
	// Keep the authored plate at its reference color. Alternate paints inherit
	// stamped relief, light and dark marks from the same source texel.
	if (any(notEqual(panel_color.rgb, panel_reference.rgb)) || any(notEqual(insert_color.rgb, insert_reference.rgb))) {
		vec3 luma = vec3(0.2126, 0.7152, 0.0722);
		vec3 body = source + (panel_color.rgb - panel_reference.rgb) * dot(source,luma) / max(dot(panel_reference.rgb,luma),0.001);
		float mask = red_inserts ? smoothstep(0.035,0.22,source.r - max(source.g,source.b)) : 0.0;
		vec3 insert = source + (insert_color.rgb - insert_reference.rgb) * dot(source,luma) / max(dot(insert_reference.rgb,luma),0.001);
		plate = max(mix(body,insert,mask),vec3(0.0));
	}
	plate *= enamel.rgb;
	vec3 response = texture(response_texture, uv).rgb;
	ALBEDO = atmosphere_shift(plate);
	NORMAL = relief(VERTEX, NORMAL, uv, uv);
	ROUGHNESS = response.r;
	METALLIC = response.g;
	EMISSION = (ALBEDO * response.b * 0.38 + ALBEDO * block_glow) * emission_scale;
}
