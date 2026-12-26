shader_type spatial;

// The small SVGs are masks, sampled as data. Black is the chassis, white
// is the marking ink. Red, green and blue select rubber, trim and face.
uniform sampler2D ink_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 base : source_color;
uniform vec4 mark : source_color;
uniform vec4 rubber : source_color;
uniform vec4 trim : source_color;
uniform vec4 face : source_color;
uniform vec2 strip = vec2(1.0, 0.0);
uniform float emission_energy = 0.0;
uniform float signal_energy = 0.0;

void fragment() {
 vec4 mask = texture(ink_mask, vec2(UV.x, UV.y * strip.x + strip.y));
 if (mask.a < 0.45) {
  discard;
 }
 float white = min(mask.r, min(mask.g, mask.b));
 vec3 inks = mask.rgb - vec3(white);
 float black = max(0.0, 1.0 - white - dot(inks, vec3(1.0)));
 ALBEDO = base.rgb * black + mark.rgb * white
        + rubber.rgb * inks.r + trim.rgb * inks.g + face.rgb * inks.b;
 ROUGHNESS = 0.4;
 // Light the printed symbols independently of the active reel's full-face flash.
 vec3 signals = mark.rgb * white * 0.40 + trim.rgb * inks.g * 0.72 + rubber.rgb * inks.r * 0.32;
 EMISSION = ALBEDO * emission_energy + signals * signal_energy;
}
