extends SceneTree
## Capture the production disk recipes using the existing canonical Prototype fixture.
const Fixture := preload("res://tests/prototype_appearance_fixture.gd")
const OUT := "res://test-results/crazy-gadget/review/"
const ACT := "res://data/acts/Experiments/atmosphere_review.tres"
var fixture := Fixture.new()
var frames := []
var output := OUT

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 var ordinary := "--ordinary" in OS.get_cmdline_user_args()
 var path := Fixture.DEFAULT_ACT if ordinary else ACT
 if not await fixture.open(self,path,"crazy_gadget",OUT,"default","production"):
  push_error(fixture.error)
  quit(1)
  return
 var game := fixture.game
 print("CAPTURE_SESSION ",game.active.plan," CAMERA ",game.presentation.camera_preset," ZOOM ",game.presentation.camera_settings.zoom," RETRO ",game.retro_filter.selected_effects)
 var zoom: float = game.presentation.camera_settings.zoom
 if ordinary:
  await shot("06-ordinary-act",game.ball.position,zoom)
 else:
  await shot("01-classic-court",game.ball.position,zoom)
  await shot("02-routing-court",Vector2(169,1011),zoom)
  await shot("03-traversal-court",Vector2(313,424),zoom)
  await shot("04-deck-and-guard",Vector2(219,485),2.40)
  await shot("08-gravity-yoke",Vector2(151,1420),zoom)
  await shot("09-barrier-bay",Vector2(538,1968),zoom)
  await shot("05-orbital-range",Vector2(102,1430),.60)
 var valid := fixture.still_current() and fixture.authority_error().is_empty()
 var maps := loaded_surface_maps(game)
 var expected := ["deck","upper","bulkhead","sill","ledge","module"]
 if not ordinary: expected.append_array(["tread","guard"])
 var maps_verified := expected.all(func(id): return maps.get(id,false))
 valid = valid and maps_verified
 var receipt := fixture.receipt.duplicate(true)
 receipt["loaded_structural_maps"] = maps
 receipt["frames"] = frames
 var path_out := OUT+("ordinary" if ordinary else "review")+"-receipt.json"
 var out := FileAccess.open(path_out,FileAccess.WRITE)
 out.store_string(JSON.stringify(receipt,"  "))
 out.close()
 print("CAPTURE_COMPLETE ",frames.size()," frames. Verified disk recipes and visible material families: ",valid)
 await fixture.close()
 quit(0 if valid else 1)

func shot(id: String, local_target: Vector2, zoom: float) -> void:
 var game := fixture.game
 var p: Node3D = game.presentation
 var at := local_target
 if id not in ["01-classic-court","06-ordinary-act"]:
  at += Vector2(game.active.plan.offset)
  game.ball.position = at
  game.ball.reset_physics_interpolation()
  p._process(0.0)
  game.character._process(0.0)
 p.camera_settings.zoom = zoom
 if id == "05-orbital-range":
  p.set_camera_follow(false)
  p.table_bounds = Rect2(-1250,930,1740,1020)
  p.overview_focus = Vector2(-380,1460)
  p.overview_zoom = 1.0
  game.hud.hide()
 p.reset_camera(at)
 game._process(0.0)
 for frame in 8: await process_frame
 await RenderingServer.frame_post_draw
 var shot_image := root.get_texture().get_image()
 if shot_image.save_png(output+id+".png") != OK:
  push_error("Could not save " + id)
  quit(1)
  return
 frames.append({"file":id+".png","ball":str(game.ball.position),"camera":p.camera_preset,"zoom":zoom,"resolution":str(shot_image.get_size())})

func loaded_surface_maps(game: Node) -> Dictionary:
 var seen := {}
 var maps := {}
 for branch: Node in [game.active.visual,game.active.background_visual,game.backgrounds[0].root]:
  for part: GeometryInstance3D in branch.find_children("*","GeometryInstance3D",true,false):
   var candidates: Array = [part.material_override]
   if part is MeshInstance3D and part.mesh:
    for i in part.mesh.get_surface_count(): candidates.append(part.get_active_material(i))
   elif part is MultiMeshInstance3D and part.multimesh and part.multimesh.mesh:
    var mesh: Mesh = part.multimesh.mesh
    for i in mesh.get_surface_count(): candidates.append(mesh.surface_get_material(i))
   for material: Material in candidates:
    if not material is ShaderMaterial or seen.has(material): continue
    seen[material] = true
    if not material.get_meta("preserve_baked_normal",false): continue
    var albedo := material.get_shader_parameter("albedo_texture") as Texture2D
    var normal := material.get_shader_parameter("relief_normal") as Texture2D
    var response := material.get_shader_parameter("response_texture") as Texture2D
    if albedo == null: continue
    var id := albedo.resource_path.get_file().get_basename()
    if maps.has(id): continue
    maps[id] = normal != null and response != null and normal.get_image().has_mipmaps() and response.get_image().has_mipmaps() and albedo.get_image().has_mipmaps()
 print("BAKED_MATERIALS ",maps)
 return maps
