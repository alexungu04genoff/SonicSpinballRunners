// Shared screen rig for airborne beams and depth-aware floor illumination.
// No scene lights, shadows, geometry queries or per-lamp CPU updates.
uniform float searchlights;
uniform vec2 searchlights_motion = vec2(1.,0.);
uniform float searchlights_count = 4.;
uniform float searchlights_beam_width = .139626;
uniform float searchlights_beam_length = .95;
uniform float searchlights_sweep_angle = .436332;
uniform float searchlights_aim_angle = .785398;
uniform float searchlights_source_height = .10;
uniform float searchlights_edge_inset = .10;
uniform float searchlights_source_glow = 1.;
uniform float searchlights_hue = 0.;
uniform float searchlights_saturation = 1.;
uniform float searchlights_falloff = 1.;

void searchlight_layout(float index, float aspect, float t, out vec2 origin, out vec2 direction, out vec2 target) {
 float side = mod(index,2.)<1. ? 1. : -1.;
 float outside = max(searchlights_edge_inset,.04);
 // Stagger the landing spots across the course, not mirrored pairs sharing
 // a row. Stable seeds keep static lights still and preset changes repeatable.
 target = vec2((.5-side*.085+.025*(fract(index*.618034+.23)-.5))*aspect,
  mix(.23,.82,(index+.5)/max(searchlights_count,1.)));
 origin.x = (side>0. ? -outside : 1.+outside)*aspect;
 float angle = clamp(searchlights_aim_angle,.349066,1.396263);
 origin.y = target.y+abs(target.x-origin.x)/tan(angle)+(.10-searchlights_source_height);
 float sweep = sin(searchlights_sweep_angle);
 target += vec2(.11*aspect*sin(t*.48+index*1.73),.10*cos(t*.37+index*2.19))*sweep;
 direction = normalize(target-origin);
}
