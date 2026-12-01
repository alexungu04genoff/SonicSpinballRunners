shader_type spatial;
render_mode unshaded;
uniform bool plume = false;
uniform vec4 shadow_tint : source_color = vec4(.53,.57,.65,1.);
uniform vec4 light_tint : source_color = vec4(.76,.77,.79,1.);
varying vec3 location;
varying vec3 face_normal;
void vertex() {
 location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float noise_field(vec2 p) {
 vec2 cell=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 vec4 h=fract(sin(dot(cell,vec2(23.19,77.13))+vec4(0.,23.19,77.13,100.32))*4375.98);
 return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
void fragment() {
 // Soft bands in the sea of ash recede beneath the cliffs. The same paint
 // softens the facets of the opaque smoke column without transparent layers.
 vec2 p=plume ? vec2(location.x+.48*location.z,location.y)*1.6 : location.xz*vec2(.13,.41);
 float drift=noise_field(p+.48*noise_field(p*.47));
 float flecks=noise_field(p*2.7+drift);
 float tone=plume ? .43+.18*face_normal.x+.14*face_normal.y+.23*drift+.08*flecks :
                    .17+.52*smoothstep(.22,.82,drift)+.09*flecks;
 ALBEDO=mix(shadow_tint.rgb,light_tint.rgb,clamp(tone,0.,1.));
}
