extends SceneTree
## Measure and photograph every real slot model with the theme's key and fill.
const CityTheme := preload("res://scripts/themes/crisis_city_theme.gd")
const Layout := preload("res://scripts/themes/scenery_layout.gd")
const OUT := "res://test-results/crisis-city/catalog/"
class Stage extends Node3D:
 var _world_environment: WorldEnvironment
 var _key_light: DirectionalLight3D

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 DirAccess.make_dir_recursive_absolute(OUT)
 var theme := CityTheme.new()
 var viewport := SubViewport.new()
 viewport.size = Vector2i(640,380)
 viewport.own_world_3d = true
 viewport.msaa_3d = Viewport.MSAA_4X
 root.add_child(viewport)
 var stage := Stage.new()
 viewport.add_child(stage)
 stage._world_environment = WorldEnvironment.new()
 stage._world_environment.environment = Environment.new()
 stage.add_child(stage._world_environment)
 stage._key_light = DirectionalLight3D.new()
 stage.add_child(stage._key_light)
 theme.configure_environment(stage)
 var env := stage._world_environment.environment
 var authored := preload("res://scripts/atmosphere/variants.gd").new().read("crisis_city")
 preload("res://scripts/atmosphere/runtime.gd").apply_properties(authored[0].values,env,stage._key_light)
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("252c35")
 env.fog_enabled = false
 env.ambient_light_energy = .84
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 stage.add_child(camera)
 camera.current = true
 var data := []
 for type: String in theme.kit.SIZES:
  for id: String in theme.kit.pools[type].surface:
   var prop := theme.kit.slot_model(type,id)
   stage.add_child(prop)
   var box := Layout.group_bounds(prop)
   var center := box.get_center()
   camera.size = maxf(box.size.y*1.28+box.size.z*.50,box.size.length()*.79)
   camera.position = center+Vector3(1.9,1.45,3.8)*box.size.length()
   camera.look_at(center)
   var triangles := 0
   for part: MeshInstance3D in prop.find_children("*","MeshInstance3D",true,false):
    triangles += part.mesh.get_faces().size()/3
   viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
   for frame in 4: await process_frame
   await RenderingServer.frame_post_draw
   if viewport.get_texture().get_image().save_png(OUT+id+".png") != OK:
    quit(1)
    return
   data.append({"id":id,"slot":type,"width":box.size.x,"height":box.size.y,"depth":box.size.z,"triangles":triangles})
   prop.free()
 var file := FileAccess.open(OUT+"models.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(data,"  "))
 print("CRISIS_CATALOG | ",data.size()," authored models")
 quit()
