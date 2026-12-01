extends SceneTree
## Inspect the real slot factories and render every Crazy Gadget variant.
const Registry := preload("res://scripts/themes/theme_registry.gd")
const Layout := preload("res://scripts/themes/scenery_layout.gd")
const OUT := "res://test-results/crazy-gadget/catalog/"
var sizes := {}

func _initialize() -> void:
 run.call_deferred()

func count_faces(node: Node3D) -> int:
 var total := 0
 for part: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
  for i in part.mesh.get_surface_count():
   var a := part.mesh.surface_get_arrays(i)
   total += (a[Mesh.ARRAY_VERTEX].size() if a[Mesh.ARRAY_INDEX] == null else a[Mesh.ARRAY_INDEX].size()) / 3
 return total

func run() -> void:
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 var view := SubViewport.new()
 view.size = Vector2i(440,286)
 view.own_world_3d = true
 view.msaa_3d = Viewport.MSAA_4X
 view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var world := WorldEnvironment.new()
 world.environment = Environment.new()
 world.environment.background_mode = Environment.BG_COLOR
 world.environment.background_color = Color("243141")
 world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 world.environment.ambient_light_color = Color("d3def4")
 world.environment.ambient_light_energy = .66
 view.add_child(world)
 var key := DirectionalLight3D.new()
 key.rotation_degrees = Vector3(-49,-35,0)
 key.light_color = Color("fff0d6")
 key.light_energy = 1.0
 view.add_child(key)
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 view.add_child(camera)
 var presenter := preload("res://scripts/themes/themed_presentation.gd").new()
 for theme_id: String in ["ice_cap","aquarium_park","crazy_gadget"]:
  var theme := Registry.create(theme_id)
  var skin: RefCounted = theme.create_decor(presenter)
  var records := []
  for category: String in ["small","medium","large","landmark"]:
   var ids: Array = skin.variants_for({"slot_type":category,"placement_hint":"either"})
   for i in ids.size():
    var prop: Node3D = skin.instantiate_slot("catalog",{"slot_id":"review","slot_type":category,"placement_hint":"either","variant_mode":"fixed","variant_index":i})
    var bounds := Layout.group_bounds(prop)
    var dims := bounds.size
    var collision := prop.find_children("*","CollisionObject3D",true,false).size()+prop.find_children("*","CollisionObject2D",true,false).size()
    if collision or dims.length_squared() <= 0.0:
     push_error("Invalid visual model " + str(ids[i]))
     quit(1)
     return
    records.append({"id":ids[i],"category":category,"index":i+1,"width":dims.x,"depth":dims.z,"height":dims.y,"triangles":count_faces(prop)})
    if theme_id == "crazy_gadget" and DisplayServer.get_name() != "headless":
     view.add_child(prop)
     var center := bounds.get_center()
     camera.position = center+Vector3(.75,.68,1.35).normalized()*5.
     camera.look_at(center)
     camera.size = maxf(dims.y*.94+dims.z*.42+dims.x*.24, (dims.x+.55*dims.z)*.76)*1.24
     for frame in 3: await process_frame
     await RenderingServer.frame_post_draw
     if view.get_texture().get_image().save_png(OUT+str(ids[i])+".png") != OK:
      quit(1)
      return
    prop.free()
  sizes[theme_id] = records
 presenter.free()
 var file := FileAccess.open(OUT+"measurements.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(sizes,"  "))
 file.close()
 print("CATALOG_COMPLETE | ",sizes.crazy_gadget.size()," models")
 quit()
