extends SceneTree
## Matched Prototype views. Weather advances on its normal controllers while the ball is held.
const Fixture := preload("res://tests/prototype_appearance_fixture.gd")
const Options := preload("res://scripts/rendering_options.gd")
const Variants := preload("res://scripts/atmosphere/variants.gd")
const ACT := "res://data/acts/Experiments/atmosphere_review.tres"
const ROOT := "res://test-results/chaos-island/atmospheres/"
const IDS := ["default","red_mountain","lava_reef_2","flame_core","sulfur_veil","obsidian_eclipse"]
var out := ROOT
var fixture: RefCounted

func _initialize() -> void:
 Engine.time_scale = 0.
 run.call_deferred()

func run() -> void:
 var selection: Array = IDS.duplicate()
 var before := "--baseline" in OS.get_cmdline_user_args()
 var ground_before := "--before-ground" in OS.get_cmdline_user_args()
 if before:
  out += "baseline/"
  selection = ["default"]
 if ground_before:
  out += "ground-before/"
  selection = ["default","red_mountain","obsidian_eclipse"]
 for argument: String in OS.get_cmdline_user_args():
  if argument.begins_with("--only="): selection = Array(argument.trim_prefix("--only=").split(","))
 root.gui_disable_input = true
 root.size = Vector2i(1440,1000)
 var session := out+"session/"
 DirAccess.make_dir_recursive_absolute(session)
 Options.settings_path = session+"graphics.cfg"
 Options.set_pixel_profile(4,100)
 var variants := Variants.new()
 var records := variants.read("chaos_island")
 if not variants.error.is_empty():
  push_error(variants.error)
  quit(1)
  return
 for id: String in selection:
  fixture = Fixture.new()
  if not await fixture.open(self,ACT,"chaos_island",session,id,"production"):
   push_error(fixture.error)
   quit(1)
   return
  var record: Dictionary = fixture.game.active.plan.atmosphere
  if record.id != id or (id != "default" and record.enabled) or (not before and variants.chance(records,id) != (1. if id=="default" else 0.)):
   push_error("Unexpected atmosphere selection or rotation: "+id)
   quit(1)
   return
  var directory := out+id+"/"
  DirAccess.make_dir_recursive_absolute(directory)
  if not await capture(directory, before, ground_before):
   quit(1)
   return
  await fixture.close()
  paused = false
  print("VERIFIED ATMOSPHERE | ",id)
 quit()

func capture(directory: String, before: bool, ground_only: bool) -> bool:
 var game: Node = fixture.game
 var presentation: Node3D = game.presentation
 var camera: Camera3D = presentation.camera
 var layer: Node = game.backgrounds[game.active.plan.zone].layer
 game.hud.hide()
 var normal_zoom: float = presentation.camera_settings.zoom
 var receipt: Dictionary = fixture.receipt.duplicate(true)
 var controllers: Array[Node] = []
 for owner: Node in [game._composite_view.get_node_or_null("WeatherAir"),
    camera.get_node_or_null("WeatherSurface"),layer.camera.get_node_or_null("WeatherSurface")]:
  if owner != null and owner.visible:
   controllers.append(owner.get_node("WeatherFade"))
 for controller: Node in controllers:
  controller.clock = 3.8
  controller._process(0.)
 var views := {}
 for field: String in ["gameplay","ground","background"]:
  if ground_only and field!="ground": continue
  presentation.camera_settings.zoom = normal_zoom if field!="ground" else 1.65
  var at := Vector2(210,1190) if field=="gameplay" else Vector2(399,2230)
  if field=="background": at = Vector2(345,290)
  presentation.reset_camera(at)
  game._process(0.)
  if field=="background":
   var datum: Vector3 = layer.scenery.global_position+Vector3(3,0,9)
   camera.look_at_from_position(datum+Vector3(-5.4,3.8,20.2),datum+Vector3(1.35,1.35,-2.5))
   layer.follow(camera,game.view.size,1.)
  views[field] = fixture.state()
  if not await still(directory+field+".png"): return false
  if field=="ground" and receipt.atmosphere.id=="default":
   game.retro_filter.set_effects([])
   if not await still(directory+"ground-clean.png"): return false
   if not before and not await relief_comparison(game,directory): return false
   game.retro_filter.set_effects(game.retro_filter.settings.default_effects)
  if field=="gameplay" and not before:
   if not await motion(directory,controllers): return false
   for controller: Node in controllers:
    controller.clock = 3.8
    controller._process(0.)
 receipt["views"] = views
 if receipt.atmosphere.id=="default":
  var evidence: Array = fixture.texture_evidence()
  var ground_files := []
  for match_info: Dictionary in evidence:
   if match_info.source.get_file() in ["rope_basalt.png","rope_basalt_normal.png"]:
    ground_files.append(match_info)
  if ground_files.size()!=2 or not fixture.error.is_empty():
   push_error("Loaded ground differs from the source maps. "+fixture.error)
   return false
  receipt["ground_textures"] = ground_files
 receipt["weather_layers"] = []
 for controller: Node in controllers:
  receipt.weather_layers.append({"name":controller.get_parent().name,"strength":controller.current.duplicate(),"motion":controller.motion.duplicate()})
 if not fixture.authority_error().is_empty() or not fixture.still_current():
  push_error("Stale Prototype receipt "+directory)
  return false
 var file := FileAccess.open(directory+"receipt.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(receipt,"  "))
 return true

func still(path: String) -> bool:
 for frame in 6: await process_frame
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image().save_png(path)==OK

func relief_comparison(game: Node, directory: String) -> bool:
 # Change only the loaded session's private ground instances, then restore them.
 var original := {}
 for node: Node in game.find_children("*","MeshInstance3D",true,false):
  if node.mesh==null: continue
  for index in node.mesh.get_surface_count():
   var mat: Material = node.get_active_material(index)
   if not mat is ShaderMaterial or original.has(mat): continue
   if mat.get_shader_parameter("period")!=Vector2(2.65,2.65) or mat.get_shader_parameter("chart")!=0: continue
   original[mat] = mat.get_shader_parameter("relief_strength")
   mat.set_shader_parameter("relief_strength",0.)
 var saved := not original.is_empty() and await still(directory+"ground-clean-flat-normal.png")
 for mat: ShaderMaterial in original: mat.set_shader_parameter("relief_strength",original[mat])
 return saved

func motion(directory: String, controllers: Array[Node]) -> bool:
 var file := FileAccess.open(directory+"motion.mjpg",FileAccess.WRITE)
 if file==null or controllers.is_empty(): return false
 for frame in 48:
  for controller: Node in controllers: controller._process(1./8.)
  await process_frame
  await RenderingServer.frame_post_draw
  var image := root.get_texture().get_image()
  image.resize(576,400,Image.INTERPOLATE_BILINEAR)
  file.store_buffer(image.save_jpg_to_buffer(.93))
 file.close()
 return true
