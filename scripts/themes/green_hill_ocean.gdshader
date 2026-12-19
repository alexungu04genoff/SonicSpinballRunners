shader_type spatial;
// Process-local Theme Motion candidate; zero preserves current production.
uniform int motion_candidate = 0;
uniform float time_override = -1.0;
float theme_time() { return time_override >= 0.0 ? time_override : TIME; }
render_mode unshaded, cull_disabled;
// One opaque plane: three broad analytic bands, no textures or extra passes.
// Raw linear colors are converted from the Lab's sRGB picker on apply only.
uniform vec3 deep_color = vec3(0.009, 0.26, 0.32);
uniform vec3 wave_color = vec3(0.026, 0.47, 0.53);
uniform vec3 reflection_color = vec3(0.12, 0.62, 0.68);
uniform vec3 sun_color = vec3(0.50, 0.67, 0.56);
uniform vec3 fake_light_direction = vec3(-0.3, 1.0, 0.2);
uniform float sun_reflection_strength = 0.0;
uniform float sun_reflection_width = 0.18;
uniform float wave_speed = 1.0;
varying vec3 world_position;
void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
 vec2 p = world_position.xz;
 // B: a broad, slowly travelling tide beneath the existing smaller ripples.
 if (motion_candidate == 2) p.y += sin(p.x * 0.055 + theme_time() * 0.19) * 1.1;
 // Two currents cross at a shallow angle, breaking up long parallel stripes.
 if (motion_candidate == 0) p.y += .24 * sin(p.x*.62 + p.y*.19 + theme_time()*wave_speed*.17);
 float broad = sin(p.y * 0.85 + p.x * 0.21 + theme_time() * wave_speed * 0.24);
 float ripple = sin(p.y * 2.2 - p.x * 0.34 - theme_time() * wave_speed * 0.31 + broad * 0.65);
 float wave = 0.5 + broad * 0.30 + ripple * 0.20;
 vec3 water = mix(deep_color, wave_color, wave);
 float reflection = smoothstep(0.35, 0.95, ripple) * 0.40;
 water = mix(water, reflection_color, reflection);
 // A broad broken sun ribbon, deliberately subtle in the authored daytime look.
 float sun = pow(max(0.0, sin(p.x * 0.09 + p.y * 0.04)), 8.0);
 water = mix(water, sun_color, sun * smoothstep(0.45, 0.95, ripple) * 0.07);
 // A camera-relative glint path follows the same light direction as the sky.
 vec3 eye = normalize(CAMERA_POSITION_WORLD - world_position);
 vec2 light_heading = fake_light_direction.xz / max(length(fake_light_direction.xz), 0.001);
 vec2 eye_heading = eye.xz / max(length(eye.xz), 0.001);
 float alignment = max(0.0, dot(eye_heading, -light_heading));
 float ribbon = pow(alignment, 2.0 / max(sun_reflection_width * sun_reflection_width, 0.001));
 float broken_light = smoothstep(-0.3, 0.8, ripple) * (0.75 + broad * 0.25);
 float above_horizon = smoothstep(0.0, 0.04, fake_light_direction.y);
 water = mix(water, sun_color, clamp(ribbon * broken_light * sun_reflection_strength * above_horizon, 0.0, 1.0));
 // Compatibility writes sRGB directly; keep the new ocean's cyan comparable
 // to the former StandardMaterial without changing either renderer's defaults.
 if (OUTPUT_IS_SRGB) {
  water = mix(water * 12.92, 1.055 * pow(water, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), water));
 }
 ALBEDO = water;
}
