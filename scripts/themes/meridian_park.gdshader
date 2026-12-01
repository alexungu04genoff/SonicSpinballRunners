shader_type spatial;
#include "res://scripts/atmosphere/hue.gdshaderinc"

uniform sampler2D planting : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pavers : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 park;

void vertex() {
 park = VERTEX.xz;
}

void fragment() {
 float meadow = sin(park.x * 0.64 + park.y * 0.28 + 1.8 * sin(park.y * 0.22))
              + 0.48 * cos(park.y * 0.78 - park.x * 0.36);
 vec3 fern = texture(planting, park * 0.33).rgb;
 vec3 lawn = mix(vec3(0.034, 0.079, 0.056), vec3(0.086, 0.145, 0.075), smoothstep(-0.7, 0.9, meadow));
 lawn += fern * 0.19;
 float axis = abs(park.x);
 float row = park.x < 0.0 ? -2.0 : 7.5;
 float along = mod(park.y - row + 7.0, 14.0) - 7.0;
 float phase = mod(floor((park.y - row + 7.0) / 14.0), 3.0);
 float center = park.x < 0.0 ? -5.85 - 0.42 * phase : 5.5 + 0.25 * phase;
 float radius = length(vec2(park.x - center, along));
 float radius_walk = 4.12 - 0.42 * step(1.5, phase);
 float sweep = abs(radius - radius_walk) - 0.24;
 float path = min(min(axis - 0.49, sweep), max(abs(along) - 0.32, axis - abs(center)));
 float mowing = 1.0 - smoothstep(0.14, 0.23, abs(radius - radius_walk - 0.63));
 lawn = mix(lawn, lawn * 0.65, 0.70 * mowing);
 vec3 paving = texture(pavers, park * 0.66).rgb * vec3(0.39, 0.36, 0.25);
 vec3 color = mix(lawn, paving, 1.0 - smoothstep(-0.025, 0.035, path));
 float inlay = 1.0 - smoothstep(0.035, 0.07, axis);
 color = mix(color, vec3(0.29, 0.20, 0.086), inlay);
 ALBEDO = atmosphere_shift(color);
 ROUGHNESS = 0.93;
}
