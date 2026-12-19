shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/atmosphere/hue.gdshaderinc"

uniform sampler2D artwork : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_panel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D coping : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int chart : hint_enum("Floor", "Border", "Wall", "Facade", "Tread", "Guard", "Loop side", "Bank") = 0;
uniform float period = 1.0;
// Low and high inks multiply the existing tile, retaining the painted motif.
uniform vec4 shadow_ink : source_color = vec4(1.0);
uniform vec4 light_ink : source_color = vec4(1.0);
uniform float finish = 0.76;
uniform float top_height = 0.325;
const float CAP_HEIGHT = 0.064;
const float WALL_PERIOD = 0.80;
varying vec3 world_position;

void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 strip(sampler2D image, vec2 uv) {
 vec2 dx = dFdx(uv);
 vec2 dy = dFdy(uv);
 uv.y = clamp(uv.y, 0.5 / float(textureSize(image, 0).y), 1.0 - 0.5 / float(textureSize(image, 0).y));
 return textureGrad(image, uv, dx, dy).rgb;
}

void fragment() {
 vec3 color;
 if (chart == 0) {
  color = texture(artwork, world_position.xz / period).rgb;
 } else if (chart == 1 || chart == 5) {
  color = strip(artwork, vec2(UV.x * 0.48 / period, UV.y));
 } else if (chart == 4) {
  color = strip(artwork, vec2(UV.y / period, UV2.x));
 } else if (chart == 6 || chart == 7) {
  color = strip(artwork, vec2(UV.x / period, chart == 6 ? UV.y : UV.y / 0.25));
 } else if (chart == 3 && world_position.y < 0.00001) {
  color = strip(artwork, vec2(UV.x / period, -world_position.y / 1.45));
 } else {
  // The merged exterior retains each upper wall's original contour coordinates.
  float down = top_height - world_position.y;
  if (down <= CAP_HEIGHT) {
   color = strip(coping, vec2(UV.x / (WALL_PERIOD * 0.5), down / CAP_HEIGHT));
  } else {
   color = strip(wall_panel, vec2(UV.x / WALL_PERIOD, (down - CAP_HEIGHT) / (top_height - CAP_HEIGHT)));
  }
 }
 if (chart == 0) {
  float value = dot(color, vec3(.24, .65, .11));
  color *= mix(shadow_ink.rgb, light_ink.rgb, smoothstep(.055, .60, value));
 }
 ALBEDO = atmosphere_shift(color);
 ROUGHNESS = finish;
 SPECULAR = mix(.36, .18, finish);
}
