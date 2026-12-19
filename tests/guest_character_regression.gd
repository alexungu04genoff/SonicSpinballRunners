extends SceneTree
## Real menu, fresh runs, shared Specials, presentation switches and retry snapshots.
const Session = preload("res://scripts/prototype/session.gd")
const Art = preload("res://scripts/prototype/menu_style.gd")
const IDS := ["metal_sonic", "emerl", "chaos", "eggman"]
const ACT := "res://data/acts/Experiments/Lockbox.tres"
var session: Control
var failures := 0
var checks := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if ok: print("PASS | ", label)
 else: failures += 1; push_error("FAIL | " + label)

func run() -> void:
 session = Session.new()
 session.settings_path = "res://test-results/guest-roster/session.cfg"
 session.archive_directory = "res://test-results/guest-roster/telemetry"
 session.sound_enabled = false
 session.run_configuration = Session.Run.RunPlan.Configuration.new([ACT])
 session.run_configuration.single_act_test = true
 session.run_configuration.zone_count = 1
 session.run_configuration.selected_theme_ids = ["green_hill"]
 DirAccess.make_dir_recursive_absolute("res://test-results/guest-roster")
 root.add_child(session)
 var portraits := "--portraits" in OS.get_cmdline_user_args()
 var capture := "--capture" in OS.get_cmdline_user_args()
 for id: String in IDS:
  var button: Button = session.overlay_root.find_child(id, true, false)
  check(button != null, "Runner menu includes " + id)
  if not button: continue
  button.button_pressed = true
  button.pressed.emit()
  check(session.selected_character == id, "Menu selects " + id)
  session.run_configuration.single_act_test = false
  session._save_settings()
  session.run_configuration.single_act_test = true
  var saved := ConfigFile.new()
  saved.load(session.settings_path)
  check(saved.get_value("player", "character", "") == id, "Selection persists " + id)
  if not portraits: check(Art.face(id) != null, "Menu portrait loads " + id)
  await session._start_configured_run(session.run_configuration, id, true, 314)
  var deadline := Time.get_ticks_msec() + 90000
  while not session.game.started and session.game.last_source_error.is_empty() and Time.get_ticks_msec() < deadline:
   await process_frame
  var game: Node = session.game
  check(game.started, "Fresh Prototype run starts " + id)
  if not game.started: break
  game.set_physics_process(false)
  game.specials.set_physics_process(false)
  game.scorecraft.set_physics_process(false)
  game.ball.freeze = true
  game.ball.serve_pending = false
  game.ball._teleport_pending = false
  game.auto_launch_time = -1.0
  var pose: Node = game.combo_celebration.character_pose
  if "--portraits-only" in OS.get_cmdline_user_args():
   for guest_id: String in IDS:
    game.specials.select_character(guest_id)
    pose.start_trick(0.4)
    await portrait(guest_id, game)
   session.archive_attempted = true
   await session._close_run("portrait-capture")
   session.free()
   print("PORTRAITS_COMPLETE | four native character portraits")
   quit()
   return
  check(game.character_id == id and game.tuning.base == game.specials.definition.profile and game.scorecraft.team == game.specials.definition.team, "Fresh run resolves Type and Team " + id)
  check((pose.runners_roll != null and pose.motion_player != null) if id == "metal_sonic" else (pose.guest != null and pose.guest.animated), "Native character visual loads " + id)
  check(game.character.find_children("*", "CollisionObject3D", true, false).is_empty(), "Character visual has no gameplay collisions " + id)
  var position_before: Vector2 = game.ball.position
  var velocity_before: Vector2 = game.ball.linear_velocity
  for i in 12: pose._process(1.0 / 60.0)
  check(game.ball.position == position_before and game.ball.linear_velocity == velocity_before, "Animation preserves authoritative Ball " + id)
  game.combo_celebration.consider(id, 2, 100)
  check(pose.guest.victory_hold > 0.0 if pose.guest else pose.visible, "Combo uses native character pose " + id)
  if portraits: await portrait(id, game)
  pose.restore_ball()
  await special(id, game)
  pose._on_traversal_launch(&"spring", Vector2(30, -300))
  pose._process(0.1)
  check(pose.motion == &"spring", "Spring selects character animation " + id)
  pose._stop_motion()
  if capture and DisplayServer.get_name() != "headless":
   game.presentation.reset_camera(game.ball.position)
   for frame in 6: await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://test-results/guest-roster/%s-gameplay.png" % id)
  game._start_transfer(true)
  check(is_instance_valid(game.transfer.proxy) and (game.transfer.guest_visual != null if pose.guest else game.transfer.upright_roll != null), "Retry carries native character visual " + id)
  game.transfer._process(game.transfer.DURATION)
  await process_frame
  check(not is_instance_valid(game.transfer) and game.character.visible and game.character_id == id, "Retry restores selected character " + id)
  # Selection changes in the shared presenter must hide cached custom actors.
  game.specials.select_character("sonic")
  check(pose.guest == null and pose.runners_roll != null and game.character.rolling_mesh.visible, "Switch back restores Sonic " + id)
  game.specials.select_character(id)
  check(pose.character == id and (pose.guest.visible if pose.guest else is_instance_valid(pose.runners_roll) and pose.runners_roll.visible), "Switch back restores guest " + id)
  session.archive_attempted = true
  await session._close_run("guest-regression")
  session._show_menu()
 if capture and DisplayServer.get_name() != "headless":
  for frame in 6: await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://test-results/guest-roster/selection.png")
 session.free()
 print("RESULT | Selectable guests | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func special(id: String, game: Node) -> void:
 var power: bool = game.specials.definition.character_type == "power"
 # An isolated target makes the shared Speed activation deterministic.
 game.ball.teleport_to(Vector2(8000, 8000), Vector2.ZERO)
 var target := StaticBody2D.new()
 var shape := CollisionShape2D.new()
 var circle := CircleShape2D.new()
 circle.radius = 25.0
 shape.shape = circle
 target.add_child(shape)
 game.add_child(target)
 target.position = Vector2(8120, 8000)
 game.playfield._add_bumper(target, 25.0)
 await physics_frame
 game.ball.serve_pending = false
 game.ball._teleport_pending = false
 game.ball.on_ramp = false
 game.loading_act = false
 game.respawn_time = -1.0
 game.special_meter = 100.0
 var activated: bool = game.specials.activate()
 check(activated and is_zero_approx(game.special_meter), "Shared Special activates and spends meter " + id)
 var pose: Node = game.combo_celebration.character_pose
 if activated:
  if power: game.specials._advance_smash(1.1)
  pose._process(0.1)
  check(pose.motion == &"target_boost" or power, "Special selects native presentation " + id)
 game.specials.reset(false, "Guest regression")
 game.playfield.bumpers.erase(target)
 target.free()
 game.ball.teleport_to(game.active.spawn(), Vector2.ZERO)
 game.ball.serve_pending = false

func portrait(id: String, game: Node) -> void:
 if DisplayServer.get_name() == "headless": return
 var pose: Node = game.combo_celebration.character_pose
 var viewport := SubViewport.new()
 viewport.size = Vector2i(288, 288)
 viewport.own_world_3d = true
 viewport.transparent_bg = true
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 var art: Node3D
 if pose.guest:
  if id == "eggman":
   pose.restore_ball()
   pose.guest.yaw = 0.0
   pose.guest.pitch = 0.0
   pose.guest.bank = 0.0
  pose.guest.advance_on_ball(pose, 0.12)
  art = pose.guest_snapshot()
 else:
  var mesh := MeshInstance3D.new()
  mesh.mesh = pose.tricks[0]
  mesh.scale = Vector3.ONE * pose.radius
  art = mesh
 viewport.add_child(art)
 var environment := WorldEnvironment.new()
 environment.environment = Environment.new()
 environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.environment.ambient_light_color = Color.WHITE
 environment.environment.ambient_light_energy = 0.65
 viewport.add_child(environment)
 var light := DirectionalLight3D.new()
 light.rotation_degrees = Vector3(-35, -30, 0)
 light.light_energy = 1.4
 viewport.add_child(light)
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = pose.radius * 4.5
 viewport.add_child(camera)
 camera.position = Vector3(0, pose.radius * (3.3 if id == "eggman" else 1.1), pose.radius * 6.0)
 var focus := 1.05 if id == "chaos" else (0.6 if id == "eggman" else 0.3)
 camera.look_at(Vector3(0, pose.radius * focus, 0))
 for frame in 5: await process_frame
 await RenderingServer.frame_post_draw
 DirAccess.make_dir_recursive_absolute("res://assets/ui/runners/guests")
 viewport.get_texture().get_image().save_png("res://assets/ui/runners/guests/%s.png" % id)
 viewport.free()
