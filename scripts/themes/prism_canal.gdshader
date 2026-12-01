shader_type spatial;
#include "res://scripts/atmosphere/hue.gdshaderinc"

uniform sampler2D cooling_glass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 river;

void vertex() {
 river = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
 vec2 drift = vec2(0.045 * sin(river.y * 0.9 + TIME * 0.5), TIME * 0.046);
 vec3 ripples = texture(cooling_glass, river * vec2(0.28, 0.16) + drift).rgb;
 float bank = smoothstep(0.48, 0.99, abs(UV.x * 2.0 - 1.0));
 ALBEDO = atmosphere_shift(ripples * mix(vec3(0.23, 0.42, 0.47), vec3(0.34, 0.62, 0.62), bank));
 ROUGHNESS = 0.69;
 SPECULAR = 0.28;
}
