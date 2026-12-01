shader_type spatial;
#include "res://scripts/atmosphere/hue.gdshaderinc"

varying vec2 pool;

void vertex() {
 pool = VERTEX.xz;
}

void fragment() {
 float shelf = smoothstep(1.40, 2.03, length(pool));
 float reflection = 0.5 + 0.5 * sin(pool.y * 8.0 + 1.7 * sin(pool.x * 2.5) + TIME * 0.33);
 vec3 water = mix(vec3(0.023, 0.135, 0.145), vec3(0.077, 0.235, 0.18), shelf);
 water += vec3(0.011, 0.020, 0.019) * smoothstep(0.77, 0.98, reflection);
 float radius = length(pool - vec2(0.48, -0.50));
 float ring = 1.0 - smoothstep(0.02, 0.05, abs(fract(radius * 1.8 - TIME * 0.24) - 0.5));
 water += vec3(0.085, 0.14, 0.12) * ring * (1.0 - smoothstep(0.16, 1.10, radius));
 ALBEDO = atmosphere_shift(water);
 ROUGHNESS = 0.60;
}
