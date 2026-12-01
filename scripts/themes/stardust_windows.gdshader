shader_type spatial;
#include "res://scripts/atmosphere/hue.gdshaderinc"

uniform sampler2D facade : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 window_light : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform bool is_roof = false;
uniform float skylight_strength = 0.0;
varying vec3 world_tile;
varying vec3 world_normal;

void vertex() {
 world_tile = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * vec3(0.39, -0.39, 0.39);
 world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
 vec3 panels;
 float slats;
 if (is_roof) {
  vec3 weights = abs(normalize(world_normal));
  weights /= max(dot(weights, vec3(1.0)), 0.00001);
  vec3 top = texture(facade, world_tile.xz).rgb;
  panels = top * weights.y + texture(facade, world_tile.xy).rgb * weights.z
                           + texture(facade, world_tile.zy * vec2(-1.0, 1.0)).rgb * weights.x;
  // The four painted bars in the upper-left grille form one bank of skylights.
  vec2 tile = fract(world_tile.xz);
  float grille = step(0.10, tile.x) * step(tile.x, 0.51) * step(0.10, tile.y) * step(tile.y, 0.32);
  float bank = step(0.30, fract(dot(floor(world_tile.xz), vec2(0.373, 0.619))));
  slats = smoothstep(0.10, 0.20, top.r) * grille * bank * max(normalize(world_normal).y, 0.0) * skylight_strength;
 } else {
  panels = texture(facade, UV).rgb;
  slats = smoothstep(0.19, 0.46, max(panels.r, panels.b));
 }
 ALBEDO = atmosphere_shift(panels * tint.rgb);
 ROUGHNESS = 0.90;
 // Atmosphere emission controls.
 EMISSION = atmosphere_emission_shift(window_light.rgb * slats);
}
