shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/atmosphere/hue.gdshaderinc"

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cap_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// 0: world deck; 2: contour border; 3: full-width route deck; 4: mesh UV;
// 5: contour hull and cap; 6: route guard; 7: loop side; 8: ramp bank.
uniform int mapping = 0;
uniform vec2 repeat_size = vec2(1.0);
uniform float top_height = 0.325;
uniform float cap_height = 0.065;
uniform float cap_repeat = 0.52;
varying vec3 world_position;

void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 color_at(sampler2D image, vec2 uv, bool clamp_y) {
 vec2 dx = dFdx(uv), dy = dFdy(uv);
 if (clamp_y) uv.y = clamp(uv.y, 0.004, 0.996);
 return textureGrad(image, uv, dx, dy).rgb;
}

void fragment() {
 vec2 uv = UV / repeat_size;
 if (mapping == 0) uv = world_position.xz / repeat_size;
 if (mapping == 2 || mapping == 6) uv = vec2(UV.x * 0.48 / repeat_size.x, UV.y);
 if (mapping == 3) uv = vec2(clamp(UV2.x, 0.004, 0.996), UV.y / repeat_size.y);
 if (mapping == 5) uv = vec2(UV.x / repeat_size.x, (top_height - cap_height - world_position.y) / repeat_size.y);
 if (mapping == 7) uv = vec2(UV.x / repeat_size.x, UV.y);
 if (mapping == 8) uv = vec2(UV.x / repeat_size.x, UV.y / repeat_size.y);
 bool clamp_y = mapping == 2 || mapping == 5 || mapping == 6 || mapping == 7 || mapping == 8;
 vec3 color = color_at(albedo_texture, uv, clamp_y);
 if (mapping == 5 && world_position.y > top_height - cap_height) {
  vec2 cap_uv = vec2(UV.x / cap_repeat, (top_height - world_position.y) / cap_height);
  color = color_at(cap_texture, cap_uv, true);
 }
 // Gunmetal deck and red enamel share a pitch. Leave the hull trim clean.
 if (mapping == 0) {
  float enamel = smoothstep(.08, .28, color.r - color.b);
  color *= mix(vec3(.74, .82, .91), vec3(.96, .83, .68), enamel);
 }
 ALBEDO = atmosphere_shift(color);
 ROUGHNESS = mapping == 0 ? 0.61 : 0.75;
 METALLIC = 0.0;
 SPECULAR = 0.25;
}
