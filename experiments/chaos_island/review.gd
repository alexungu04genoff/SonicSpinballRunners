extends SceneTree
## Production review from the same disk-backed fixture used for canonical captures.
const Fixture := preload("res://tests/prototype_appearance_fixture.gd")
const Options := preload("res://scripts/rendering_options.gd")
const REVIEW_ACT := "res://data/acts/Experiments/atmosphere_review.tres"
const ORDINARY_ACT := "res://data/acts/Authored/First Try Smooth Decor.tres"
const OUT := "res://test-results/chaos-island/review/"
const SESSION := "res://test-results/chaos-island/session/"
var records: Array[Dictionary] = []

func _initialize() -> void:
 Engine.time_scale = 0.
 run.call_deferred()

func run() -> void:
 root.gui_disable_input = true
 root.size = Vector2i(1440,1000)
 DirAccess.make_dir_recursive_absolute(OUT)
 DirAccess.make_dir_recursive_absolute(SESSION)
 Options.settings_path = SESSION+"graphics.cfg"
 Options.set_pixel_profile(4,100)
 for act: String in [REVIEW_ACT,ORDINARY_ACT]:
  var fixture := Fixture.new()
  if not await fixture.open(self,act,"chaos_island",SESSION,"default","production"):
   push_error(fixture.error)
   await fixture.close()
   quit(1)
   return
  var game := fixture.game
  var p: Node3D = game.presentation
  var camera: Camera3D = p.camera
  var normal_zoom: float = p.camera_settings.zoom
  var old_hud: bool = game.hud.visible
  game.hud.hide()
  var views := [{"name":"ordinary-act","at":game.ball.position}]
  if act==REVIEW_ACT:
   views = [{"name":"lower","at":Vector2(512,2255)},{"name":"middle","at":Vector2(210,1190)},
    {"name":"upper","at":Vector2(340,280)},{"name":"material-detail","at":Vector2(365,270),"zoom":2.2},
    {"name":"caldera","at":Vector2(345,290),"landscape":true}]
  for view: Dictionary in views:
   p.camera_settings.zoom = view.get("zoom",normal_zoom)
   p.reset_camera(view.at)
   game._process(0.)
   if view.has("landscape"):
    # This one view surveys the actual shared backdrop from outside the flippers.
    var layer: Node = game.backgrounds[game.active.plan.zone].layer
    var datum: Vector3 = layer.scenery.global_position+Vector3(3,0,9)
    camera.look_at_from_position(datum+Vector3(-5.4,3.8,20.2),datum+Vector3(1.35,1.35,-2.5))
    layer.follow(camera,game.view.size,1.)
   for i in 12: await process_frame
   await RenderingServer.frame_post_draw
   var path: String = OUT+view.name+".png"
   if root.get_texture().get_image().save_png(path)!=OK:
    push_error("Could not save "+path)
    quit(1)
    return
   var record := fixture.receipt.duplicate(true)
   record["image"] = view.name+".png"
   record["state"] = fixture.state()
   records.append(record)
   print("CAPTURE ",view.name," | ",record.state.camera_transform)
  game.hud.visible = old_hud
  p.camera_settings.zoom = normal_zoom
  p.reset_camera(game.ball.position)
  var matches := fixture.texture_evidence()
  var loaded_ids := []
  for match_info: Dictionary in matches: loaded_ids.append(str(match_info.source).get_file())
  var required := ["rope_basalt","vault_paving","cut_masonry","ash_binding","ledge_coping","column_face"]
  if act==REVIEW_ACT: required.append_array(["rail_ceramic","contact_guard"])
  var expected := ["weathered_stone.png"]
  for id: String in required:
   expected.append(id+".png")
   expected.append(id+"_normal.png")
   if id in ["rail_ceramic","contact_guard"]: expected.append(id+"_response.png")
  var complete := expected.all(func(path: String): return path in loaded_ids)
  print("CURRENT TEXTURES ",loaded_ids)
  records.back()["matched_textures"] = loaded_ids
  if not fixture.still_current() or not fixture.authority_error().is_empty() or not fixture.error.is_empty() or not complete:
   push_error("Invalid capture receipt: "+fixture.error)
   quit(1)
   return
  await fixture.close()
 var receipt := FileAccess.open(OUT+"captures.json",FileAccess.WRITE)
 receipt.store_string(JSON.stringify(records,"  "))
 quit()
