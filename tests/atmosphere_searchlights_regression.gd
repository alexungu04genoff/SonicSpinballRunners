extends SceneTree
## Searchlights use the shared weather schema, motion clock and fade lifecycle.
const Weather := preload("res://scripts/atmosphere/weather.gd")
const Fields := preload("res://scripts/atmosphere/fields.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(label)

func run() -> void:
 var view := SubViewport.new()
 root.add_child(view)
 Weather.apply_air(view,{},true,true)
 check(view.get_node_or_null("WeatherAir") == null,"Disabled by default without allocating a layer")
 var values := {"weather/searchlights":0.8,"weather/searchlights/count":6.0,
  "weather/searchlights/beam_width":12.0,"weather/searchlights/speed":0.75,
  "weather/searchlights/fade_seconds":2.0,"weather/searchlights/opacity":0.5}
 var camera := Camera3D.new()
 var backdrop := Camera3D.new()
 view.add_child(camera)
 view.add_child(backdrop)
 Weather.apply_surface(camera,{},true)
 check(camera.get_child_count() == 0,"Disabled floor lighting allocates no layer")
 Weather.apply_surface(camera,values,true)
 Weather.apply_surface(backdrop,values,true,false)
 check(backdrop.get_child_count() == 0,"Searchlights never illuminate the scenery camera")
 var floor_light = camera.get_node("WeatherSurface")
 check(is_equal_approx(floor_light.material_override.get_shader_parameter("searchlights"),0.4),
  "Light reaches the playable surface with strength and opacity")
 var with_clouds := values.duplicate()
 with_clouds["weather/clouds"] = 0.3
 Weather.apply_surface(backdrop,with_clouds,true,false)
 var background_material = backdrop.get_node("WeatherSurface").material_override
 check(is_equal_approx(background_material.get_shader_parameter("clouds"),0.3)
  and background_material.get_shader_parameter("searchlights") in [null,0.0],
  "Background cloud shadows still work without floor-light spill")
 check(view.find_children("*","Light3D",true,false).is_empty(),"Weather creates no real-time lights")
 check(Fields.valid_values("ice_cap",values),"Shared schema accepts searchlight controls")
 var invalid := values.duplicate()
 invalid["weather/searchlights/count"] = 7.0
 check(not Fields.valid_values("ice_cap",invalid),"Lamp count is bounded")
 invalid = values.duplicate()
 invalid["weather/searchlights/aim_angle"] = -10.0
 check(not Fields.valid_values("ice_cap",invalid),"Editor rejects outward aiming")
 var config := ConfigFile.new()
 config.set_value("preview","values",values)
 var loaded := ConfigFile.new()
 check(loaded.parse(config.encode_to_text()) == OK and loaded.get_value("preview","values") == values,
  "Controls survive ConfigFile serialization")
 Weather.apply_air(view,values,true,true)
 var air = view.get_node("WeatherAir")
 var fade = air.get_node("WeatherFade")
 check(air.visible and is_equal_approx(air.material.get_shader_parameter("searchlights"),0.4),
  "Strength and opacity reach the visible layer")
 check(is_equal_approx(air.material.get_shader_parameter("searchlights_beam_width"),deg_to_rad(12.0)),
  "Editor degrees reach the shader as radians")
 fade.clock = 10.0
 var prior: Vector2 = fade.motion.searchlights
 values["weather/searchlights/speed"] = 0.0
 Weather.apply_air(view,values,true,true)
 Weather.apply_surface(camera,values,true)
 var floor_fade = floor_light.get_node("WeatherFade")
 check(not floor_fade.is_processing(),"Static floor lights do no frame processing")
 check(floor_light.material_override.get_shader_parameter("searchlights_beam_width") == air.material.get_shader_parameter("searchlights_beam_width"),
  "Air and floor use the same beam controls")
 var frozen: Vector2 = fade.motion.searchlights
 check(is_equal_approx(frozen.y,10.0*prior.x+prior.y) and frozen.x == 0.0 and not fade.is_processing(),
  "Zero speed freezes the current phase without a jump or idle processing")
 values["weather/searchlights/speed"] = 1.5
 Weather.apply_air(view,values,true,true)
 var resumed: Vector2 = fade.motion.searchlights
 check(is_equal_approx(10.0*resumed.x+resumed.y,frozen.y),"Resuming preserves phase")
 var blended := Weather.mix_values({},values,0.5)
 check(is_equal_approx(blended["weather/searchlights/count"],5.0),"Zone blends use the default lamp count")
 Weather.apply_air(view,{},true,false)
 Weather.apply_surface(camera,{},false)
 floor_fade._process(2.0)
 check(not floor_light.visible and not floor_fade.is_processing(),"Floor fade-out stops rendering and processing")
 check(air.visible and fade.pending.has("searchlights"),"Leaving a Zone starts the saved fade-out")
 fade._process(2.0)
 check(not air.visible and not fade.is_processing(),"Fade-out hides the layer and stops processing")
 view.free()
 print("SEARCHLIGHTS: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
