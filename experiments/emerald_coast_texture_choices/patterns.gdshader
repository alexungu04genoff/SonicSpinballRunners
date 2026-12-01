shader_type canvas_item;
render_mode unshaded;

uniform int role = 1;
uniform int choice = 0;

#include "res://experiments/emerald_coast_texture_choices/brushes.gdshaderinc"

void fragment() {
	vec2 p = fract(UV);
	vec3 c;
	if (role==12) { c=horizon(p,choice); }
	else if (role==5) { c=upper_grass(p,choice); }
	else if (choice==2) { c=coast_c(p,role); }
	else { c=coast(p,role,choice==1); }
	COLOR = vec4(clamp(c,vec3(0.0),vec3(1.0)),1.0);
}

