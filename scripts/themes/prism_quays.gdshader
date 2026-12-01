shader_type spatial;
#include "res://scripts/atmosphere/hue.gdshaderinc"

uniform sampler2D flagstones : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool furnace_bank = false;
varying vec2 dock;

void vertex() {
 dock = VERTEX.xz;
}

void fragment() {
 vec3 stone = texture(flagstones,dock * 0.46).rgb;
 float value = dot(stone,vec3(0.27,0.56,0.17));
 vec3 tint = furnace_bank ? vec3(0.20,0.115,0.096) : vec3(0.104,0.155,0.175);
 float course = mod(dock.y+0.38,4.0);
 float marker = (1.0-smoothstep(0.04,0.10,min(course,4.0-course))) * step(0.30,UV.x) * step(UV.x,1.48);
 float channel = 1.0-smoothstep(0.10,0.15,abs(UV.x-1.42));
 float metal = 1.0-smoothstep(0.022,0.06,abs(abs(UV.x-1.42)-0.073));
 // Stagger the fired brick on the hot bank. Cold-side flagstones have inset drain grilles.
 vec2 p = furnace_bank ? dock*vec2(0.61,1.05) : (dock+vec2(0.39,-0.27))*vec2(0.63,0.64);
 p.x += furnace_bank ? 0.5*mod(floor(p.y),2.0) : 0.0;
 vec2 cell = fract(p);
 vec2 edge = min(cell,1.0-cell);
 float mortar = 1.0-smoothstep(0.012,0.036,min(edge.x,edge.y));
 float firing = fract(dot(floor(p),vec2(0.291,0.617)));
 vec3 work = tint*(0.60+1.85*value)*(0.87+0.25*firing);
 work = mix(work,work*0.49,mortar);
 if (!furnace_bank && firing > 0.81) {
  vec2 grate = abs(cell-vec2(0.5))-vec2(0.30,0.22);
  float cover = 1.0-smoothstep(-0.02,0.015,max(grate.x,grate.y));
  float slats = smoothstep(0.36,0.68,cos(cell.y*81.0));
  work = mix(work,mix(vec3(0.04,0.073,0.08),vec3(0.16,0.20,0.20),slats),cover);
 }
 work = mix(work,vec3(0.037,0.067,0.076),channel);
 work = mix(work,vec3(0.25,0.18,0.115),max(metal,0.54*marker));
 ALBEDO = atmosphere_shift(work);
 ROUGHNESS = 0.85;
}
