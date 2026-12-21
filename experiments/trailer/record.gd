extends SceneTree
## Fixed-rate recording of real Prototype sessions. Playtest Bro drives the
## ordinary virtual controller. No score, ball, collision or meter writes.
const Fixture = preload("res://tests/prototype_appearance_fixture.gd")
const Driver = preload("res://scripts/diagnostics/playtest_bro.gd")
const Config = preload("res://scripts/prototype/run_configuration.gd")
const Report = preload("res://tests/render_profile_support.gd")
const Options = preload("res://scripts/rendering_options.gd")
var base: String
var out: String
var game
var session
var player
var tick := 0
var events := []
var trace := []
var request: Dictionary
var scouting := false
var driving := false

# The seamless mode has an open exit instead of a Goal Ring. Give the input
# driver the coordinates of the opening without adding anything to the table.
class ExitAim extends Node:
 var live
 var transfer = null
 var finished := false
 var active: Dictionary:
  get:
   var a = live.active
   var doc = a.document
   var gap := Vector2((doc.exit_start_x + doc.exit_width * 0.5) * doc.cell_size, -50)
   var info = {"flippers":a.runtime.flippers, "objects":a.runtime.objects, "mechanics":a.runtime.mechanics,
    "goal_ring":{"center":a.plan.offset + gap}}
   return {"runtime":info, "plan":a.plan, "document":doc}
 func _get(property: StringName) -> Variant:
  return live.get(property)

var route_driver: ExitAim

# Preserve the in-game award numbers, multiplier, and corner HUD in the draft
# run. Its exit pointers and floating table captions crowd the lane close-up.
class TrailerPoints extends "res://scripts/prototype/score_overlay.gd":
 func _draw_goal(_goal: Node3D) -> void:
  pass
 func track_label(label: Label3D) -> void:
  label.hide()

# Use the standard Endless planner with a one-theme pool, as in Prototype.
# Each take gets the same shuffle, board seams and controller inputs.
class EndlessTake extends "res://scripts/endless/endless_game.gd":
 var film_theme: String
 var film_atmosphere: String
 func _default_run_seed() -> int:
  return 197
 func _stream_limit() -> int:
  # Keep the three connected Acts in memory. The next Zone's shader warmup
  # needs continuous draws, which are disabled during sparse capture.
  return 2
 func _next_planned_zone(documents: Array) -> Array[Dictionary]:
  return planner.next_zone(documents, [film_theme], {film_theme:film_atmosphere}, true)

# Keep the selected pool and sorted source order identical to the run setup.
# Only the seed differs between the two Ice Cap approaches.
class RouteTake extends "res://scripts/endless/endless_game.gd":
 const ZONES := ["green_hill","casino_night","ice_cap","rooftop_run",
  "aquarium_park","egg_fleet","stardust_speedway","tapestry_heights"]
 func _source_paths() -> Array:
  var paths := Plan.ROTATION_PATHS.duplicate()
  paths.sort()
  return paths
 func _next_planned_zone(documents: Array) -> Array[Dictionary]:
  var defaults := {}
  for zone in ZONES: defaults[zone] = "default"
  return planner.next_zone(documents, ZONES, defaults, true)

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 var args := OS.get_cmdline_user_args()
 base = args[0]
 if not OS.get_user_data_dir().replace("\\","/").begins_with(base + "/"):
  push_error("Use the isolated capture launcher.")
  quit(1)
  return
 scouting = DisplayServer.get_name() == "headless"
 if not scouting and root.current_screen == DisplayServer.get_primary_screen() and DisplayServer.get_screen_count() > 1:
  push_error("Open on the review display.")
  quit(1)
  return
 root.gui_disable_input = true
 root.content_scale_size = Vector2i(1600,900)
 Options.settings_path = base.path_join("camera.cfg")
 Options.set_pixel_profile(4,100)
 physics_frame.connect(drive)
 var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
 for job: Dictionary in jobs:
  request = job
  out = base.path_join(job.name)
  DirAccess.make_dir_recursive_absolute(out)
  print("OPEN ", job.name, " ", root.size, " ", Time.get_ticks_msec())
  if job.has("display"):
   if not await display_pass():
    quit(1)
    return
   continue
  if job.has("stream"):
   await stream_take()
   continue
  if job.has("tour"):
   await tour()
   continue
  if job.has("portraits"):
   await portraits()
   continue
  if job.has("reveal"):
   await roster()
   continue
  if not await film():
   quit(1)
   return
 quit()

func display_pass() -> bool:
 # Replay the locked camera plates through the game's display pipeline.
 # The CRT shader needs the delivery pixel grid, after the camera edits.
 var monitor := SubViewport.new()
 monitor.size = Vector2i(1920,1080)
 monitor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 root.add_child(monitor)
 var container := SubViewportContainer.new()
 monitor.add_child(container)
 container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var field := SubViewport.new()
 field.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 container.add_child(field)
 var source := TextureRect.new()
 source.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 source.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 field.add_child(source)
 source.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var retro := preload("res://scripts/retro/retro_filter.gd").new()
 monitor.add_child(retro)
 retro.attach(container,field)
 for i in 3: await process_frame
 print("DISPLAY ", retro.display_name(), " ", field.size, " -> ", monitor.size)
 var texture: ImageTexture
 var count := 0
 for frame: Array in request.display:
  var image := Image.load_from_file(base.path_join(frame[1]))
  if image == null or image.get_size() != Vector2i(1600,900): return false
  image.convert(Image.FORMAT_RGB8)
  image.generate_mipmaps()
  if texture == null:
   texture = ImageTexture.create_from_image(image)
   source.texture = texture
  else: texture.update(image)
  source.scale = Vector2.ONE * float(frame[2])
  source.position = Vector2(float(frame[3]),float(frame[4])) * Vector2(field.size) / Vector2(1600,900)
  await process_frame
  if count == 0:
   for i in 3: RenderingServer.force_draw(false,0.0)
  RenderingServer.force_draw(false,1.0/30)
  if monitor.get_texture().get_image().save_jpg(out.path_join("%05d.jpg" % int(frame[0])),0.985) != OK: return false
  count += 1
  if count % 200 == 0: print("DISPLAY ",count)
 print("TAKE display ", count)
 monitor.free()
 return true

func drive() -> void:
 if is_instance_valid(route_driver) and not paused:
  player.play(route_driver, 1.0 / Engine.physics_ticks_per_second)
  return
 if not driving or paused or game.finished: return
 player.play(game, 1.0 / Engine.physics_ticks_per_second)
 if request.has("steer"):
  var input: Array = request.steer
  if tick >= int(input[0]) and tick < int(input[1]):
   game.controls.virtual_steering = float(input[2])
 if request.get("special",false) and game.specials.ready_to_use() and game.specials.can_use():
  game.controls.special_requested.emit()

func cue(kind: String, data = "") -> void:
 events.append([tick, kind, data])

func awarded(item: Dictionary) -> void:
 cue("score", [item.kind, item.total, item.chain, item.buddy_bonuses, item.ability])

func observe_play() -> void:
 game.scorecraft.score_awarded.connect(awarded)
 game.ball.loop_changed.connect(func(riding: bool): cue("loop",riding))

func save_frame() -> void:
 var path := out.path_join("%05d.jpg" % tick)
 if root.get_texture().get_image().save_jpg(path,0.97) != OK: push_error("Failed " + path)

func draw_take() -> void:
 # Never freeze a fading ribbon in space. Keep the actual character, ground
 # marker and spin effect. Motion frames on either side retain the game trail.
 var clean := tick == int(request.get("plate",-1))
 var trail: Node3D = game.character.trail
 var shown := trail.visible
 if clean: trail.hide()
 RenderingServer.force_draw(false,1.0/30)
 if clean: trail.visible = shown

func stream_take() -> void:
 tick = 0
 trace = []
 events = []
 seed(18)
 var stage := Node.new()
 root.add_child(stage)
 game = EndlessTake.new()
 game.film_theme = request.theme
 game.film_atmosphere = request.get("variant","default")
 game.act_rotation = true
 game.opening_act_count = 3
 stage.add_child(game)
 # The library warms shaders using frame_post_draw. Supply those frames even
 # on minimized, selectively rendered takes before the camera starts moving.
 while not game.started:
  await process_frame
  if not scouting:
   # Fixed FPS is uncapped. Pace shader warmup on the review display
   # instead of submitting UI-only frames as fast as the CPU can run.
   OS.delay_msec(12)
   RenderingServer.force_draw(false,0.0)
 Report.disable_native_input(game)
 game.retro_filter.set_effects([])
 game.hud.hide()
 game.toggle_tour()
 game.tour_speed = 0.0
 for i in int(request.stream): game.jump_tour_boundary()
 var p = game.presentation
 p.camera_settings.zoom = float(request.get("zoom",1.14))
 p.reset_camera(p.tour_focus)
 for i in 12: await process_frame
 var initial = game.active
 var theme: String = initial.plan.theme
 var variant: String = initial.plan.atmosphere.id
 var title: String = initial.document.title
 var upcoming: String = game.resident[int(request.stream)+1].document.title
 game.toggle_tour()
 route_driver = ExitAim.new()
 route_driver.live = game
 player = Driver.new()
 player.start_attempt(int(request.get("attempt",2)),game.run_seed)
 observe_play()
 var strikes := 0
 var first := int(request.get("first",0))
 var glide := int(request.get("glide",0))
 var start_focus := Vector2.ZERO
 var start_eye := Vector3.ZERO
 var end_focus := Vector2.ZERO
 var flight := []
 for i in int(request.frames):
  tick = i
  await process_frame
  var a = game.active
  # Begin from the exact live camera on the matched hold. Travel across
  # the connected boards on one curve, independent of activation changes.
  if glide > 0 and tick >= first:
   if tick == first:
    start_focus = p.camera_focus
    start_eye = p.camera.position
    end_focus = game.resident[2].bounds().get_center()
    p.touring = true
   var u := clampf(float(tick-first)/glide,0.0,1.0)
   var eased := smoothstep(0.0,1.0,u)
   var lift := 0.62*pow(sin(PI*u),2.0) + 0.18*eased
   p.tour_focus = start_focus.lerp(end_focus,eased)
   var offset := start_eye - TablePresentation.map_point(start_focus)
   p.camera.position = start_eye + TablePresentation.map_point(p.tour_focus-start_focus) + offset*lift
   var board := 0
   for part in game.resident:
    if p.tour_focus.y < part.bounds().end.y: board = maxi(board,part.plan.sequence)
   flight.append([tick,board,p.camera.position.x,p.camera.position.y,p.camera.position.z])
  var hits := 0
  for pad in a.runtime.flippers: hits += pad.strikes
  if hits > strikes: cue("flipper",hits)
  strikes = hits
  var xy: Vector2 = game.ball.position - a.plan.offset
  var point: Vector2 = p.camera.unproject_position(game.character.spin_root.global_position)
  var lip: Vector2 = p.camera.unproject_position(Vector3(0,0,a.plan.offset.y*TablePresentation.SCALE))
  trace.append([i,xy.x,xy.y,game.score,game.rings_collected,game.special_meter,point.x,point.y,
   a.plan.sequence,game.ball_number,lip.y,game.ball.linear_velocity.length(),game.controls.virtual_steering,
   game.ball.steering_contribution,game.ball.linear_velocity.x])
  if not scouting and i >= first-4:
   draw_take()
   if i >= first: save_frame()
 route_driver.free()
 if glide > 0:
  var movement := FileAccess.open(out.path_join("movement.json"),FileAccess.WRITE)
  movement.store_string(JSON.stringify(flight))
  movement.close()
 var file := FileAccess.open(out.path_join("take.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify({"request":request,"trace":trace,"events":events,"variant":variant,
  "board":title,"next":upcoming,"theme":theme,"seed":game.run_seed}))
 file.close()
 print("TAKE ",request.name," ",title," -> ",upcoming," ",variant," ",trace.size())
 await game.prepare_to_close()
 stage.free()
 game = null

func film() -> bool:
 tick = 0
 events = []
 trace = []
 seed(18)
 Engine.time_scale = 0.0
 var fixture := Fixture.new()
 var theme: String = request.theme
 var variant_id: String = request.get("variant","default")
 var actor: String = request.get("actor","sonic")
 var path := "res://data/acts/Authored/Board %d.tres" % request.board
 if request.has("draft"):
  if not await open_run(fixture,actor): return false
 else:
  if not await fixture.open(self, path, theme, out, variant_id, "off", actor):
   push_error(fixture.error)
   return false
 session = fixture.session
 game = fixture.game
 if request.has("draft"):
  game.score_overlay.set_script(TrailerPoints)
  game.score_overlay.game = game
 observe_play()
 game.specials.special_activated.connect(func(id): cue("special", id))
 game.ball.launched.connect(func(_v): cue("launch"))
 game.hud.visible = request.get("hud",false)
 game.fps_label.hide()
 game.presentation.camera_settings.zoom = float(request.get("zoom",1.17))
 game.presentation.reset_camera(game.ball.position)
 game._process(0.0)
 for i in 6: await process_frame
 if request.has("morph"):
  if actor != "sage" or not await show_sage(): return false
 player = Driver.new()
 player.start_attempt(int(request.get("attempt",0)),18)
 game.controls.virtual_enabled = true
 game.controls.input_blocked = false
 game.set_physics_process(true)
 game.ball.freeze = false
 driving = true
 Engine.time_scale = 1.0
 paused = false
 var prev := 0
 var first := int(request.get("first",0))
 var last := int(request.frames)
 var sample := int(request.get("sample",1))
 var draft_frame := -1
 var pick := ""
 var saw_visitor := false
 while tick < last:
  await process_frame
  # Only the striped mesh is omitted for the trailer. The scored run keeps
  # its backstop collisions. The edit cuts away before either impact.
  if request.get("hide_exit_marker",false) and game.active.runtime.has("goal_backstop"):
   var backstop = game.active.runtime.goal_backstop
   if is_instance_valid(backstop.marker): backstop.marker.hide()
  # Observe the real Froggy interaction. The game places the visitor.
  if request.has("draft") and not saw_visitor and game.active_sequence == 1 and not game.drafting:
   var visitor = game.fishing_spot.visitor
   if is_instance_valid(visitor) and visitor.is_visible_in_tree():
    saw_visitor = true
    cue("visitor",[str(visitor.name),game.active.document.title])
  var sample_now := tick >= first and (tick-first) % sample == 0
  if not scouting:
   if "--sparse" in OS.get_cmdline_user_args():
    if sample_now or tick in [first-3,first-2,first-1]: draw_take()
   else:
    await RenderingServer.frame_post_draw
  if game.finished: break
  if game.drafting:
   if draft_frame >= 0 and session.state == "draft" and game.active_sequence > 0: break
   if draft_frame < 0:
    draft_frame = tick
    var hand: Array = game.buddies.draft_cards()
    print("DRAFT ",tick," ",hand.map(func(item):return [item.id,item.rarity]))
    if not hand.all(func(item):return item.rarity in ["Common","Rare"]): return false
    pick = request.draft
    if not hand.any(func(item): return item.id == pick): return false
    cue("draft",hand.map(func(item):return item.id))
    var card = session.overlay_root.find_child("Buddy_"+pick,true,false)
    var effect: RichTextLabel = card.find_child("BuddyEffect",true,false)
    cue("offer",effect.get_parsed_text())
    var other = session.overlay_root.find_child("Buddy_omochao",true,false)
    if other == null: return false
    cue("alternate",other.find_child("BuddyEffect",true,false).get_parsed_text())
    other.grab_focus()
   if tick == draft_frame + 12:
    session.overlay_root.find_child("Buddy_"+pick,true,false).grab_focus()
   if tick == draft_frame + 55:
    session._choose_buddy(pick)
    cue("pick",pick)
    player = Driver.new()
    player.start_attempt(0,18)
    game.hud.visible = request.get("hud",false)
    game.fps_label.hide()
  var hits := 0
  for f in game.active.runtime.flippers: hits += f.strikes
  if hits > prev: cue("flipper",hits)
  prev = hits
  var p: Vector2 = game.ball.position
  var cam: Camera3D = game.presentation.camera
  var pixel: Vector2 = cam.unproject_position(game.presentation.ball_visual.global_position)
  var spot: Vector2 = cam.unproject_position(Vector3(game.active.document.big_spot.x+game.active.plan.offset.x,0,game.active.document.big_spot.y+game.active.plan.offset.y)*TablePresentation.SCALE)
  trace.append([tick, p.x, p.y, game.score, game.rings_collected, game.special_meter, pixel.x, pixel.y, game.active_sequence, game.ball_number,spot.x,spot.y,game.controls.virtual_steering,game.ball.steering_contribution,game.ball.linear_velocity.x])
  if not scouting and sample_now: save_frame()
  tick += 1
 driving = false
 paused = true
 var result := {"request": request, "trace":trace,"events":events,"state":fixture.state(), "variant":game.active.plan.atmosphere.id}
 var file := FileAccess.open(out.path_join("take.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(result))
 file.close()
 print("TAKE ",request.name," ",tick," f | ",game.score," pts | ",game.rings_collected," rings | ",prev," strikes | ",Time.get_ticks_msec())
 await fixture.close()
 session = null
 game = null
 paused = false
 return true

func show_sage() -> bool:
 # Same table inspection technique as the Sage lab, on the running game's
 # own SagePresentation node. No crossfade, substitution or time scaling.
 var pose = game.character_pose
 var actor = pose.sage
 if not actor or not actor.animated or not paused: return false
 var camera: Camera3D = game.presentation.camera
 var original := camera.global_transform
 var original_size := camera.size
 var original_near := camera.near
 var axes := original.basis.orthonormalized()
 var anchor: Vector3 = game.character.spin_root.global_position
 var radius: float = pose.radius
 var close := Transform3D(axes, anchor + axes.z * radius * 14.0)
 var samples := []
 camera.near = radius * 0.05
 # The presenter normally reapplies the roll even when paused. Enter its
 # inspection mode for the shot so it yields to the actor's clip player.
 pose.inspect(true)
 pose.set_process(false)
 actor.show()
 actor.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * radius / actor.ball_radius), anchor)
 actor.play("Hover")
 var change := int(request.morph)
 for i in range(-4, 90):
  if i == change: actor.play(actor.BALL, true)
  var at := float(i - change if i >= change else i + 4) / 30.0
  actor.sample(at, -1.0, float(i + 4) / 30.0)
  actor.pose_on_table(axes, at)
  var pull := smoothstep(65.0, 89.0, float(i))
  var focus := close
  focus.origin += axes.y * radius * 0.58 * (1.0 - actor.assembly)
  focus.basis = axes * Basis(Vector3.UP, 0.16 * (1.0 - smoothstep(-4.0,42.0,float(i))))
  focus.origin += (focus.basis.z - axes.z) * radius * 14.0
  var height := radius * lerpf(4.65, 3.9, smoothstep(0.0, 45.0, float(i)))
  if camera.projection == Camera3D.PROJECTION_PERSPECTIVE:
   focus.origin += focus.basis.z * (0.5 * height / tan(deg_to_rad(camera.fov) * 0.5) - 14.0 * radius)
  else: camera.size = lerpf(height, original_size, pull)
  camera.global_transform = focus.interpolate_with(original,pull)
  await process_frame
  RenderingServer.force_draw(false, 1.0/30)
  if i >= 0:
   if root.get_texture().get_image().save_jpg(out.path_join("m%03d.jpg" % i),0.98) != OK: return false
   samples.append([i,actor.action,actor.assembly,actor.morph,actor.is_visible_in_tree()])
 camera.near = original_near
 camera.global_transform = original
 pose.inspect(false)
 pose.set_process(true)
 var logbook := FileAccess.open(out.path_join("morph.json"),FileAccess.WRITE)
 logbook.store_string(JSON.stringify(samples))
 logbook.close()
 return samples[0][1] == "Hover" and samples[change+5][3] and samples[89][2] == 1.0

func open_run(fixture, actor: String) -> bool:
 var choice: int = int(request.get("second_board",9))
 var cfg := Config.new(["res://data/acts/Authored/Board 1.tres","res://data/acts/Authored/Board 4.tres","res://data/acts/Authored/Board %d.tres" % choice])
 cfg.endless = true
 cfg.selected_theme_ids = [request.get("next_theme","casino_night"),request.theme]
 cfg.atmosphere_overrides = {request.theme:"default",cfg.selected_theme_ids[0]:"default"}
 var stage = Fixture.SCENE.instantiate()
 stage.settings_path = out.path_join("run.cfg")
 stage.archive_directory = out.path_join("archive")
 # Session preference loading must not replace the shot's fixed three-Act pool.
 stage.run_configuration = Config.new(cfg.selected_act_paths)
 stage.sound_enabled = false
 root.add_child(stage)
 await process_frame
 Engine.time_scale = 1.0
 await stage._start_configured_run(cfg,actor,false,int(request.get("seed",93)))
 var live = stage.game
 if not is_instance_valid(live): return false
 for i in 12000:
  if live.started: break
  await process_frame
 if not live.started: return false
 Report.disable_native_input(stage)
 live.retro_filter.set_effects([])
 stage.set_process(false)
 fixture.session = stage
 fixture.game = live
 paused = true
 return true

func tour() -> void:
 # Use the stock streaming mode and its built-in camera tour. Start recording
 # only once the next Zone is resident, to keep the connecting seam in view.
 var stage := Node.new()
 root.add_child(stage)
 events = []
 game = RouteTake.new()
 game.act_rotation = true
 stage.add_child(game)
 while not game.started:
  if not scouting: OS.delay_msec(12)
  await process_frame
 Report.disable_native_input(game)
 game.retro_filter.set_effects([])
 game.hud.hide()
 game.toggle_tour()
 game.tour_speed = 0.0
 while game.resident.size() < 5: await process_frame
 for i in int(request.get("jump",1)): game.jump_tour_boundary()
 var p = game.presentation
 p.camera_settings.zoom = float(request.get("zoom",0.79))
 p.reset_camera(p.tour_focus)
 for i in 12: await process_frame
 var shots := []
 var first_crossing := -1
 if request.has("play"):
  game.toggle_tour()
  route_driver = ExitAim.new()
  route_driver.live = game
  player = Driver.new()
  player.start_attempt(int(request.play),game.run_seed)
  observe_play()
 for i in int(request.frames):
  tick = i
  game.tour_speed = float(request.get("speed",295))
  await process_frame
  if not scouting: await RenderingServer.frame_post_draw
  var a = game.active
  var at: Vector2 = game.ball.position if request.has("play") else p.tour_focus
  shots.append([i, a.plan.zone, a.plan.act, a.plan.theme, a.document.title, at.x, at.y,game.loading_boundary])
  if not scouting and i >= int(request.get("first",0)): save_frame()
  if request.has("play") and a.plan.zone >= 1:
   if first_crossing < 0: first_crossing = tick
   if tick > first_crossing + int(request.get("tail",75)): break
 if is_instance_valid(route_driver):
  route_driver.free()
  var logbook := FileAccess.open(out.path_join("events.json"),FileAccess.WRITE)
  logbook.store_string(JSON.stringify(events))
  logbook.close()
 var file := FileAccess.open(out.path_join("route.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(shots))
 file.close()
 print("TAKE tour ",shots.front()," -> ",shots.back())
 await game.prepare_to_close()
 stage.free()
 game = null

func roster() -> void:
 # Create only the existing 21-button picker in the capture tree. Never
 # change the profile or unlocks. Hide entire headings until their first hit.
 var bg := ColorRect.new()
 bg.color = Color("0a1e39")
 bg.size = root.size
 root.add_child(bg)
 var guide := preload("res://scripts/prototype/roster_guide.gd").new(bg,CharacterSpecials.CHARACTERS.keys(),"sonic")
 bg.add_child(guide)
 guide.position = Vector2(102,218)
 guide.size = Vector2(1396, 480)
 guide.fit(900,1396,0)
 var reveals: Array = request.reveal
 var ids := {}
 for card: Button in guide.roster.get_children():
  ids[card.name] = card.icon
  card.add_theme_constant_override("icon_max_width",114)
  card.add_theme_font_size_override("font_size",54)
  card.add_theme_color_override("font_color",Color("8da6c3"))
  card.button_pressed = false
  card.icon = null
  card.text = "?"
 for heading in guide.teams:
  heading.visible = false
  var masked := Label.new()
  masked.name = "Masked"
  masked.text = "???"
  masked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  masked.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
  masked.add_theme_color_override("font_color",Color("8099b4"))
  masked.add_theme_font_size_override("font_size",21)
  guide.headings.add_child(masked)
  heading.set_meta("cover",masked)
 for h in guide.types + guide.teams: h.add_theme_font_size_override("font_size",22)
 for i in 6: await process_frame
 for tile: Button in guide.roster.get_children(): tile.focus_mode = Control.FOCUS_NONE
 for heading in guide.teams:
  var label = heading.get_meta("cover")
  label.position = heading.position
  label.size = heading.size
 var masks := []
 for i in reveals.size() + 1:
  if i:
   var id: String = reveals[i-1]
   var card: Button = guide.roster.get_node(id)
   card.icon = ids[id]
   card.text = ""
   card.button_pressed = true
   var team = guide.teams[card.get_index() % guide.roster.columns]
   # A portrait may be public while its team and remaining slots stay secret.
   if team.caption in request.headings:
    team.get_meta("cover").text = "TEAM " + team.caption.to_upper()
  masks.append(guide.teams.map(func(t): return t.get_meta("cover").text))
  for j in 3: await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out.path_join("%02d.png" % i))
 var proof := FileAccess.open(out.path_join("mask.json"),FileAccess.WRITE)
 proof.store_string(JSON.stringify({"reveal":reveals,"headers":masks,"slots":ids.size()}))
 proof.close()
 print("TAKE roster ",ids.size()," tiles, ",reveals.size()," revealed")
 bg.free()

func portraits() -> void:
 # Same idle rigs, camera and timeline as the animated character picker.
 var stage := Control.new()
 stage.size = Vector2(640,640)
 root.add_child(stage)
 var preview := preload("res://scripts/prototype/runner_preview.gd").new()
 stage.add_child(preview)
 for id: String in request.portraits:
  preview.select(id)
  while preview.active != id or preview.texture == null: await process_frame
  for i in int(request.frames):
   await process_frame
   await RenderingServer.frame_post_draw
   preview.stage.get_texture().get_image().save_png(out.path_join("%s%03d.png" % [id,i]))
  print("TAKE portrait ",id)
 stage.free()
