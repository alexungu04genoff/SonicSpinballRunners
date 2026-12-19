shader_type canvas_item;
render_mode unshaded;

// Match the four-pixel ink edge on the 384px portrait sheet.
vec4 outlined(sampler2D source, vec2 uv) {
 vec4 body = texture(source, uv);
 float coverage = body.a;
 for (int i = 0; i < 12; i++) {
  float angle = float(i) * TAU / 12.0;
  coverage = max(coverage, texture(source, uv + vec2(cos(angle), sin(angle)) / 96.0).a);
 }
 vec3 ink = vec3(0.027, 0.055, 0.129);
 return vec4(mix(ink, body.rgb, body.a), coverage);
}

void fragment() {
 // Viewport textures have no mipmaps. Filter across a screen pixel on the
 // small Results and narrow setup cards so fine edges stay smooth in motion.
 vec2 pixel = fwidth(UV);
 if (pixel.x > 2.0 * TEXTURE_PIXEL_SIZE.x) {
  vec2 a = pixel * vec2(0.375, 0.125);
  vec2 b = pixel * vec2(-0.125, 0.375);
  COLOR = 0.25 * (outlined(TEXTURE, UV + a) + outlined(TEXTURE, UV - a)
      + outlined(TEXTURE, UV + b) + outlined(TEXTURE, UV - b));
 } else {
  COLOR = outlined(TEXTURE, UV);
 }
}
