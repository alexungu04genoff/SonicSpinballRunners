extends SceneTree
## Fixed orthographic scale per tier. Render actual placed-slot models and record bounds.
const Decor := preload("res://scripts/decor/chaos_island_decor.gd")
const Layout := preload("res://scripts/themes/scenery_layout.gd")
const OUT := "res://test-results/chaos-island/review/catalog/"
const HEIGHT := {"small":.59,"medium":1.20,"large":2.04,"landmark":3.25}

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 DirAccess.make_dir_recursive_absolute(OUT)
 var skin := Decor.new()
 var viewport := SubViewport.new()
 viewport.size = Vector2i(430,330)
 viewport.world_3d = World3D.new()
 viewport.msaa_3d = Viewport.MSAA_4X
 root.add_child(viewport)
 var env := Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("252a35")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("e1e4ef")
 env.ambient_light_energy = .66
 viewport.world_3d.environment = env
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-46,-32,0)
 sun.light_color = Color("ffe6ce")
 sun.light_energy = 1.18
 sun.shadow_enabled = true
 sun.directional_shadow_max_distance = 15
 viewport.add_child(sun)
 var floor_node := MeshInstance3D.new()
 var ground := PlaneMesh.new()
 ground.size = Vector2(30,30)
 var mat := StandardMaterial3D.new()
 mat.albedo_color = Color("535965")
 ground.material = mat
 floor_node.mesh = ground
 viewport.add_child(floor_node)
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 viewport.add_child(camera)
 camera.current=true
 var rows: Array[Dictionary] = []
 for tier: String in Decor.SLOTS:
  camera.size = HEIGHT[tier]
  for i in Decor.SLOTS[tier].size():
   var slot := {"slot_id":"catalog","slot_type":tier,"placement_hint":"either","variant_mode":"fixed","variant_index":i}
   var node := skin.instantiate_slot("chaos_island",slot)
   var id: String = Decor.SLOTS[tier][i]
   if node.get_meta("decor_variant")!=id or not node.find_children("*","CollisionObject3D",true,false).is_empty():
    push_error("Invalid slot "+id)
    quit(1)
    return
   viewport.add_child(node)
   var box := Layout.group_bounds(node)
   var target := Vector3(0,box.size.y*.46,0)
   camera.look_at_from_position(target+Vector3(1.7,1.52,3.8),target)
   viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
   for frame in 3: await process_frame
   await RenderingServer.frame_post_draw
   if viewport.get_texture().get_image().save_png(OUT+id+".png") != OK:
    quit(1)
    return
   rows.append({"tier":tier,"id":id,"slot":i,"width":box.size.x,"height":box.size.y,"depth":box.size.z,
    "cells_per_frame":camera.size})
   viewport.remove_child(node)
   node.free()
 var file := FileAccess.open(OUT+"slots.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(rows,"  "))
 print("CATALOG | ",rows.size()," authored models")
 quit()
