shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#define REFLECT_PUDDLES
#include "res://scripts/atmosphere/weather_surface.gdshaderinc"
