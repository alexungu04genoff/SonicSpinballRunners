shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color;
uniform float phase;
uniform bool palm = false;

void vertex() {
 if (!palm) {
  VERTEX += NORMAL * 0.008;
 }
}

void fragment() {
 float pulse = 0.5 + 0.5 * sin(phase * 7.2);
 float energy;
 if (palm) {
  vec2 p = UV * 2.0 - 1.0;
  float radius = length(p);
  float ring = abs(radius - (0.50 + pulse * 0.09));
  float arc = 0.55 + 0.45 * cos(atan(p.y, p.x) * 3.0 - phase * 6.0);
  energy = 0.67 * pow(max(1.0 - radius, 0.0), 1.8);
  energy += arc * (1.0 - smoothstep(0.0, 0.065, ring));
 } else {
  float edge = 1.0 - max(0.0, dot(normalize(NORMAL), VIEW));
  energy = 0.075 + (0.94 + 0.3 * pulse) * pow(edge, 2.2);
 }
 ALBEDO = tint.rgb;
 ALPHA = clamp(energy, 0.0, 1.0);
}
