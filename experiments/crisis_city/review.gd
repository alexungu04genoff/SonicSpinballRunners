extends SceneTree
## Capture the two baked Acts through the production Prototype session and compositor.
const Fixture := preload("res://tests/prototype_appearance_fixture.gd")
const OUT := "res://test-results/crisis-city/review/"
const REVIEW := "res://data/acts/Experiments/atmosphere_review.tres"
const ORDINARY := "res://data/acts/Authored/First Try Smooth Decor.tres"

func _initialize() -> void:
 Engine.time_scale = 0.0
 run.call_deferred()

func run() -> void:
 var screen := root.current_screen
 print("REVIEW_DISPLAY | screen=",screen," primary=",DisplayServer.get_primary_screen()," origin=",DisplayServer.screen_get_position(screen))
 if screen == DisplayServer.get_primary_screen() and DisplayServer.get_screen_count()>1:
  push_error("The review window must launch on the secondary display.")
  quit(1)
  return
 var output := OUT
 var preview_path := ""
 for arg in OS.get_cmdline_user_args():
  if not arg.begins_with("--lighting-reference="): continue
  var label := arg.trim_prefix("--lighting-reference=")
  var cfg := ConfigFile.new()
  if label not in ["previous","red","balance-original","midpoint-darker"] or cfg.load("res://experiments/crisis_city/review_lighting/"+label+".cfg") != OK:
   push_error("Missing lighting reference: "+label)
   quit(1)
   return
  var snapshot := preload("res://scripts/atmosphere/playtest_snapshot.gd").save_preview({
   "theme":"crisis_city", "name":label, "values":cfg.get_value("default","values",{})})
  if not snapshot.error.is_empty():
   push_error(snapshot.error)
   quit(1)
   return
  preview_path = snapshot.path
  output = "res://test-results/crisis-city/lighting-references/"+label+"/"
 DirAccess.make_dir_recursive_absolute(output)
 var options := preload("res://scripts/rendering_options.gd")
 options.settings_path = output.path_join("graphics.cfg")
 options.set_pixel_profile(4,100)
 var frames := []
 for path in [REVIEW,ORDINARY]:
  var fixture := Fixture.new()
  if not await fixture.open(self,path,"crisis_city",output,"default","production","sonic",preview_path):
   push_error(fixture.error)
   await fixture.close()
   quit(1)
   return
  var game := fixture.game
  var p: Node3D = game.presentation
  var bounds: Rect2 = game.active.document.terrain_bounds()
  var spawn: Vector2 = game.ball.position
  print("COURT | ",path," bounds=",bounds," spawn=",spawn," offset=",game.active.plan.offset)
  if is_instance_valid(game.ball.launch_tube):
   game.ball.launch_tube.detach()
   game.ball.freeze = true
   game._update_hud(0)
  # Use actual ring placements as on-course camera and ball anchors.
  var ring_points := PackedVector2Array()
  for rec: Dictionary in RingField.document_records(game.active.document,"review"):
   if not rec.has("rail_id"):
    ring_points.append(rec.position+Vector2(game.active.plan.offset))
  var shots: Array = [["06-ordinary",spawn,1.0,TablePresentation.CameraPreset.REAL_PINBALL]]
  if path == REVIEW:
   shots = []
   var standard := TablePresentation.CameraPreset.REAL_PINBALL
   var wide := TablePresentation.CameraPreset.WIDE_PINBALL
   for spec in [["01-lower",Vector2(385,2210),1.0,standard],
    ["02-middle",Vector2(175,1240),1.0,wide],["03-upper",Vector2(320,270),1.08,standard],
    ["04-material",Vector2(205,1950),1.75,standard],["05-city",Vector2(300,1060),.6,wide]]:
    var desired: Vector2 = spec[1]+Vector2(game.active.plan.offset)
    var target := desired
    var best := INF
    for ring in ring_points:
     if ring.distance_squared_to(desired)<best:
      best = ring.distance_squared_to(desired)
      target = ring
    shots.append([spec[0],target+Vector2(0,12),spec[2],spec[3]])
  for shot in shots:
   game.ball.position = shot[1]
   p.set_camera_preset(shot[3])
   p.camera_settings.zoom = shot[2]
   p.set_camera_follow(true)
   if shot[0]=="04-material":
    p.set_camera_follow(false)
    p.overview_focus = Vector2(365,528)
    p.overview_zoom = 11.0
   if shot[0]=="05-city":
    p.set_camera_follow(false)
    p.overview_focus = Vector2(bounds.get_center().x,bounds.size.y*.49)
    p.overview_zoom = 1.14
   p.reset_camera(game.ball.position)
   p._process(0.0)
   if shot[0]=="05-city":
    var focus: Vector3 = p.map_point(p.overview_focus)
    p.camera.position = focus + Vector3(-5.3,4.35,9.7)
    p.camera.look_at(focus+Vector3(1.8,-.25,-3.3),Vector3.UP)
    p.camera.fov = 69.0
   game._process(0.0)
   for i in 12: await process_frame
   await RenderingServer.frame_post_draw
   var result := root.get_texture().get_image().save_png(output+shot[0]+".png")
   if result != OK:
    push_error("Could not save " + str(shot[0]))
    quit(1)
    return
   var record := fixture.receipt.duplicate(true)
   record["image"] = shot[0]+".png"
   record["camera_target"] = str(game.ball.position)
   record["zoom"] = shot[2]
   record["camera"] = "City inspection" if shot[0]=="05-city" else ("Material inspection" if shot[0]=="04-material" else "Production follow")
   frames.append(record)
   print("FRAME | ",shot[0]," | ",game.ball.position," | zoom=",shot[2])
  await fixture.close()
  paused = false
 var manifest := FileAccess.open(output+"manifest.json",FileAccess.WRITE)
 manifest.store_string(JSON.stringify(frames,"  "))
 print("CRISIS_REVIEW_COMPLETE | ",frames.size()," Prototype frames")
 quit()
