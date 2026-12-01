// All functions disappear from Forward+/Mobile programs at preprocessing.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Process-local diagnostic override; never an authored atmosphere field.
uniform bool compatibility_color_response = true;
vec3 compatibility_to_linear(vec3 c) {
 c = max(c, vec3(0.0));
 return mix(c / 12.92, pow((c + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
vec3 compatibility_to_srgb(vec3 c) {
 c = max(c, vec3(0.0));
 return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - vec3(0.055), step(vec3(0.0031308), c));
}
float compatibility_overlay_alpha(vec3 linear_color, float alpha) {
 // Spatial transparency blends in the sRGB framebuffer on Compatibility.
 // Match a middle-grey receiver analytically instead of reading/copying the
 // screen. This preserves fades and adds no passes; other receivers are an
 // intentional approximation, particularly black silhouettes and white lamps.
 const float receiver = 0.18;
 const float receiver_srgb = 0.46135613;
 float paint = max(dot(linear_color, vec3(0.2126, 0.7152, 0.0722)), 0.0);
 vec3 encoded = compatibility_to_srgb(vec3(paint, mix(receiver, paint, alpha), 0.0));
 float difference = encoded.x - receiver_srgb;
 if (abs(difference) < 0.001) return alpha;
 return clamp((encoded.y - receiver_srgb) / difference, 0.0, 1.0);
}
#endif
