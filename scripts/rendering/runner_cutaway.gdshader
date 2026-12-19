shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D reveal : source_color, filter_linear, repeat_disable;
uniform sampler2D under_decor : source_color, filter_linear, repeat_disable;
uniform bool raised_decor;
uniform float upper_height;
uniform sampler2D footprint : filter_linear, repeat_disable;
uniform vec3 map_bounds;
uniform vec2 center;
uniform vec2 extent;
uniform float outer_radii;
uniform float front_distance;
uniform int dither_px : hint_range(0, 3, 1) = 2;
varying flat float front_depth;
varying flat float coverage;

void vertex() {
 vec2 position = center + (UV * 2.0 - 1.0) * extent;
 POSITION = vec4(position * 2.0 - 1.0, 1.0, 1.0);
 vec4 front = PROJECTION_MATRIX * vec4(0.0, 0.0, -front_distance, 1.0);
 front_depth = front.z / front.w;

 // Tilt the fixed 32-point disk by 22.5 degrees so a straight edge crosses
 // individual samples instead of a whole row. No pose pass or CPU readback.
 mat2 tilt = mat2(vec2(0.92388, 0.38268), vec2(-0.38268, 0.92388));
 vec2 spacing = extent / (6.0 * outer_radii);
 float hidden = 0.0;
 for (int y = -5; y <= 5; y += 2) {
  for (int x = -5; x <= 5; x += 2) {
   if (x * x + y * y > 36) { continue; }
   vec2 screen = center + (tilt * vec2(float(x), float(y))) * spacing;
   hidden += step(front_depth, textureLod(scene_depth, screen, 0.0).r);
  }
 }
 coverage = smoothstep(0.5, 0.8, hidden / 32.0);
 if (coverage == 0.0) { POSITION = vec4(0.0, 0.0, 1.0, 1.0); }
}

// The same seven stops drive cell density and opacity from their own minima.
float fade_progress(float distance_fraction) {
 const float FADE[7] = float[7](1.0, 1.0, 1.0, 2.0, 3.0, 5.0, 10.0);
 float position = distance_fraction * 6.0;
 int i = min(int(position), 5);
 float weight = mix(FADE[i], FADE[i + 1], position - float(i));
 return (weight - 1.0) / 9.0;
}

void fragment() {
 // Snap only the fade to square cells. Sample geometry at full precision.
 vec2 sample_uv = SCREEN_UV;
 float threshold = 0.0;
 if (dither_px > 0) {
  // At 50% coverage the square cells form a checkerboard.
  const int BAYER[64] = int[64](
    0,48,12,60, 3,51,15,63,
   32,16,44,28,35,19,47,31,
    8,56, 4,52,11,59, 7,55,
   40,24,36,20,43,27,39,23,
    2,50,14,62, 1,49,13,61,
   34,18,46,30,33,17,45,29,
   10,58, 6,54, 9,57, 5,53,
   42,26,38,22,41,25,37,21
  );
  ivec2 cell = ivec2(FRAGCOORD.xy) / dither_px;
  sample_uv = (vec2(cell) + 0.5) * float(dither_px) / VIEWPORT_SIZE;
  threshold = (float(BAYER[(cell.y % 8) * 8 + cell.x % 8]) + 0.5) / 64.0;
 }
 float d = length((sample_uv - center) / extent);
 // Forward+ uses reversed depth. Keep the floor and visible model untouched.
 float depth = textureLod(scene_depth, SCREEN_UV, 0.0).r;
 if (d >= 1.0 || depth <= front_depth) { discard; }
 // Trace this pixel to the deck (Y = 0). Keep the footprint of solid terrain.
 vec4 ray = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
 vec3 hit = (INV_VIEW_MATRIX * vec4(ray.xyz / ray.w, 1.0)).xyz;
 vec3 direction = PROJECTION_MATRIX[3].w == 0.0 ? hit - INV_VIEW_MATRIX[3].xyz : -INV_VIEW_MATRIX[2].xyz;
 vec2 point = hit.xz - direction.xz * hit.y / min(-0.00001, direction.y);
 float solid = textureLod(footprint, (point - map_bounds.xy) / map_bounds.z, 0.0).a;
 vec4 behind = textureLod(reveal, UV, 0.0);
 // On the solid side of the foot keep the upper floor. Include its surface
 // in the composite so the prop and its shadow fade together.
 if (raised_decor && solid > 0.0 && hit.y >= upper_height - 0.001) {
  behind = mix(behind, textureLod(under_decor, UV, 0.0), solid);
  solid = 0.0;
 }
 float progress = fade_progress(d);
 float density = mix(0.20, 1.0, progress);
 float opacity = mix(0.45, 1.0, progress);
 float terrain_cell = dither_px > 0 ? step(threshold, density) : 1.0;
 ALBEDO = behind.rgb;
 ALPHA = behind.a * coverage * (1.0 - solid) * (1.0 - terrain_cell * opacity);
}
