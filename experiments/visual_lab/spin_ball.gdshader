shader_type spatial;
render_mode diffuse_burley;

// Directional surface blur keeps the rolled silhouette solid at every frame.
uniform vec4 fur_color : source_color = vec4(0.025, 0.20, 0.80, 1.0);
uniform int character_style = 0; // CharacterSpecials.CHARACTER_IDS order.
uniform float blur_amount : hint_range(0.0, 3.0) = 2.7;
uniform bool runners_model = false;
uniform bool use_shell_markings = false;
uniform bool psychokinesis = false;
uniform sampler2D runners_skin : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D runners_shell : source_color, repeat_enable, filter_linear_mipmap;
uniform float smear_mix : hint_range(0.0, 1.0) = 0.76;
// Standalone previews and transition shells keep their full painted exposure.
instance uniform float roll_exposure : hint_range(0.0, 1.0) = 1.0;
varying vec3 sphere_position;

void vertex() {
 sphere_position = VERTEX;
}

// Elliptical painted forms describe a tucked crouch on the spherical shell.
float form(vec3 direction, vec3 center, vec3 scale) {
 return 1.0 - smoothstep(0.65, 1.0, length((direction - normalize(center)) / scale));
}

vec3 curled_colors(vec3 d) {
 float angle = atan(d.z, d.y);
 float fur = sin(angle * 5.0 + d.x * 8.0) * 0.12;
 vec3 color = fur_color.rgb * (0.88 + fur);
 // Folded head sits above the knees; the dark crease separates face and body.
 float fold = form(d, vec3(0.0, 0.03, 1.0), vec3(0.63, 0.14, 0.35));
 color *= 1.0 - fold * 0.45;
 float muzzle = form(d, vec3(0.0, 0.28, 1.0), vec3(0.32, 0.15, 0.30));
 vec3 cream = (character_style == 1 || character_style == 4 || character_style == 6) ? vec3(0.80, 0.69, 0.43) : vec3(0.60, 0.34, 0.16);
 color = mix(color, cream, muzzle);
 for (int side = -1; side <= 1; side += 2) {
  float x = float(side);
  // Forearms tuck inward, with small fists above the large shoe toes.
  float arm = form(d, vec3(x * 0.59, 0.04, 0.9), vec3(0.14, 0.26, 0.32));
  color = mix(color, character_style == 0 ? cream : fur_color.rgb, arm);
  float glove = form(d, vec3(x * 0.33, -0.15, 1.0), vec3(0.19, 0.15, 0.24));
  color = mix(color, vec3(0.72, 0.69, 0.59), glove);
  float shoe = form(d, vec3(x * 0.47, -0.64, 0.85), vec3(0.40, 0.40, 0.48));
  vec3 shoe_color = character_style == 2 ? vec3(0.73, 0.43, 0.045) : (character_style == 4 ? vec3(0.72, 0.12, 0.42) : (character_style == 6 ? vec3(0.46, 0.16, 0.68) : vec3(0.92, 0.018, 0.025)));
  if (character_style == 7) shoe_color = vec3(0.89, 0.24, 0.035);
  if (character_style == 8) shoe_color = vec3(0.34, 0.23, 0.12);
  color = mix(color, shoe_color, shoe);
  // Narrow straps leave most of each shoe red; avoid a single white blob.
  float strap = shoe * (1.0 - smoothstep(0.02, 0.055, abs(d.y + 0.38)));
  vec3 strap_color = character_style == 2 ? vec3(0.045, 0.42, 0.065) : vec3(0.84, 0.78, 0.62);
  color = mix(color, strap_color, strap);
  if (character_style == 1) {
   float tail_tip = form(d, vec3(x * 0.48, -0.15, -1.0), vec3(0.24, 0.40, 0.35));
   color = mix(color, vec3(0.86, 0.74, 0.48), tail_tip);
  }
  if (character_style == 3) {
   float stripe = form(d, vec3(x * 0.52, 0.55, -0.55), vec3(0.14, 0.62, 0.65));
   color = mix(color, vec3(0.72, 0.012, 0.025), stripe);
   float cuff = glove * smoothstep(0.30, 0.45, abs(d.x));
   color = mix(color, vec3(0.80, 0.47, 0.035), cuff);
  }
  if (character_style == 4) {
   float wing = form(d, vec3(x * 0.55, 0.25, -0.8), vec3(0.22, 0.55, 0.45));
   color = mix(color, vec3(0.12, 0.10, 0.16), wing);
  }
  if (character_style == 5) {
   float dress = form(d, vec3(x * 0.35, -0.18, -0.9), vec3(0.48, 0.36, 0.32));
   color = mix(color, vec3(0.90, 0.08, 0.28), dress);
  }
  if (character_style == 6) {
   float cuff = glove * smoothstep(0.24, 0.42, abs(d.x));
   color = mix(color, vec3(0.94, 0.76, 0.22), cuff);
  }
  if (character_style == 7) {
   float ear_tip = form(d, vec3(x * 0.65, -0.22, -0.8), vec3(0.23, 0.42, 0.38));
   color = mix(color, vec3(0.89, 0.34, 0.08), ear_tip);
  }
  if (character_style == 8) {
   float stripe = form(d, vec3(x * 0.78, 0.38, -0.35), vec3(0.24, 0.20, 0.68));
   color = mix(color, vec3(0.13, 0.075, 0.19), stripe);
  }
 }
 return color;
}

vec3 painted_roll(vec3 direction) {
 if (roll_exposure <= 0.0) { return curled_colors(direction); }
 vec3 color = vec3(0.0);
 float weight_sum = 0.0;
 // Sample around the local roll axis: a soft exposure smear, not transparency.
 for (int i = -30; i <= 30; i++) {
  float offset = float(i) * 0.025 * blur_amount * roll_exposure;
  float weight = 1.0 - abs(float(i)) / 42.0;
  vec3 sample_direction = vec3(direction.x,
   direction.y * cos(offset) - direction.z * sin(offset),
   direction.y * sin(offset) + direction.z * cos(offset));
  color += curled_colors(sample_direction) * weight;
  weight_sum += weight;
 }
 // Retain some pose definition beneath the directional exposure smear.
 return mix(curled_colors(direction), color / weight_sum, 0.94);
}

vec2 roll_map_uv(vec3 direction) {
 return vec2(atan(direction.z, direction.y) / TAU + 0.5, acos(clamp(direction.x, -1.0, 1.0)) / PI);
}

vec3 textured_roll(vec3 direction, vec2 skin_uv) {
 vec3 sharp = texture(runners_skin, skin_uv).rgb;
 if (roll_exposure <= 0.0) { return sharp; }
 vec2 shell_uv = roll_map_uv(direction);
 vec2 step_uv = vec2(0.75 * blur_amount * roll_exposure / TAU, 0.0);
 vec3 smear = vec3(0.0);
 float weights = 0.0;
 for (int i = -16; i <= 16; i++) {
  float fraction = float(i) / 16.0;
  float weight = 1.0 - abs(fraction) * (30.0 / 42.0);
  smear += texture(runners_shell, shell_uv + fraction * step_uv).rgb * weight;
  weights += weight;
 }
 return mix(sharp, smear / weights, smear_mix * roll_exposure);
}

void fragment() {
 vec3 direction = normalize(sphere_position);
 if (runners_model) {
  ALBEDO = textured_roll(direction, UV);
 } else {
  ALBEDO = painted_roll(direction);
  if (use_shell_markings) {
   vec2 uv = roll_map_uv(direction);
   vec2 blur = vec2(0.015 * blur_amount * roll_exposure, 0.0);
   vec3 markings = 0.5 * texture(runners_shell, uv).rgb
                 + 0.25 * (texture(runners_shell, uv - blur).rgb + texture(runners_shell, uv + blur).rgb);
   ALBEDO = mix(ALBEDO, markings, 0.8);
  }
 }
 ROUGHNESS = 0.58;
 SPECULAR = 0.32;
 if (psychokinesis && !runners_model) {
  float rim = pow(1.0 - max(0.0, dot(NORMAL, VIEW)), 1.8);
  EMISSION = vec3(0.04, 1.0, 0.32) * rim * (0.55 + 1.1 * roll_exposure);
 }
}
