extends "res://tests/act_game_fixture.gd"
## Exercise the shared Speed action with the actual Prototype presenter and body.
const Session = preload("res://scripts/prototype/session.gd")
const Document = preload("res://scripts/act_editor/act_geometry.gd")
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const Review = preload("res://scripts/diagnostics/shadow_review.gd")
const EXPECTED_BOOST_CYCLES := 2.8125

func run() -> void:
 Review.position_review_window(root)
 var directory := "res://test-results/target-boost/%d" % OS.get_process_id()
 DirAccess.make_dir_recursive_absolute(directory)
 var act := Document.new()
 act.title = "Target Boost Review"
 act.grid_size = Vector2i(20, 20)
 act.spawn_position = Vector2(500, 900)
 act.exit_start_x = 9
 act.exit_width = 2
 var bumper := Objects.make_placement("round_bumper")
 bumper.position = Vector2(500, 450)
 var panel := Objects.make_placement("dash_panel")
 panel.position = Vector2(220, 700)
 var loop := Objects.make_placement("sonic_loop")
 loop.position = Vector2(220, 580)
 loop.properties.direction = "clockwise"
 act.gameplay_objects = [bumper, panel, loop]
 var path := directory.path_join("target.tres")
 check(act.save_document(path) == OK, "Save test Act with one clear bumper")
 var session := Session.new()
 session.settings_path = directory.path_join("session.cfg")
 session.archive_directory = directory
 root.add_child(session)
 session.configure_act_test(path)
 await session._start_configured_run(session.run_configuration, "sonic", true, 18)
 game = session.game
 var deadline := Time.get_ticks_msec() + 90000
 while Time.get_ticks_msec() < deadline:
  if not is_instance_valid(game) or game.started or not game.last_source_error.is_empty(): break
  await process_frame
 check(is_instance_valid(game) and game.started, "Start actual Prototype")
 if is_instance_valid(game) and game.started:
  game.auto_launch_time = -1.0
  game.controls.virtual_enabled = true
  for id: String in CharacterSpecials.CHARACTER_IDS:
   await review_panel_and_loop(id, panel.position)
  for id: String in ["sonic", "shadow", "amy"]:
   await review_character(id, session)
 session.archive_attempted = true
 await session._close_run("review")
 session.free()
 print("RESULT | Target Boost | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func review_panel_and_loop(id: String, panel: Vector2) -> void:
 game.specials.select_character(id)
 var pose = game.combo_celebration.character_pose
 if pose.sage and not pose.sage.animated:
  check(pose.sage.ball_root.visible, "Sage keeps her procedural ball without the optional rig")
  return
 if not pose.motion_rig and not pose.sage:
  check("--require-runners-set" not in OS.get_cmdline_user_args(), id + " has local Boost art")
  return
 game.ball.teleport_to(panel + Vector2.DOWN * 65.0, Vector2.UP * 820.0)
 for i in 40:
  await frames(1)
  if pose.motion == &"dash_panel": break
 var player: AnimationPlayer = pose.sage.player if pose.sage else pose.motion_player
 var boost: String = "Boost Hover" if pose.sage else pose.Assets.BOOST[id]
 if pose.sage: pose._process(0.0)
 check(pose.motion == &"dash_panel" and player.current_animation == boost, id + " hits a dash panel and plays its own Boost")
 if pose.motion == &"dash_panel" and not pose.sage: check_stride_at_travel_speeds(pose, EXPECTED_BOOST_CYCLES)
 if pose.motion == &"dash_panel" and pose.sage:
  var anchor: Vector3 = pose.sage.rig.position
  var stable := true
  for tick in ceili(player.current_animation_length * 60.0):
   pose._process(1.0 / 60.0)
   stable = stable and anchor.is_equal_approx(pose.sage.rig.position)
  check(stable, "Sage holds the Boost Hover anchor for a complete cycle")
  check(is_equal_approx(player.current_animation_position, fposmod(pose.sage.elapsed * 1.25, player.current_animation_length)), "Sage samples Boost Hover at 1.25x")
 for i in 100:
  if game.ball.in_loop: break
  await frames(1)
 check(game.ball.in_loop and pose.motion == &"loop" and player.current_animation == boost, id + " carries its Boost into the Loop")
 var entry_tick := Engine.get_physics_frames()
 if pose.motion == &"loop" and not pose.sage:
  check_stride_at_travel_speeds(pose, 3.125)
 for i in 360:
  if not game.ball.in_loop: break
  await frames(1)
 check(absi(Engine.get_physics_frames() - entry_tick - 2 * Engine.physics_ticks_per_second) <= 1, id + " completes a Loop in two seconds")
 if pose.sage: pose._process(0.0)
 var rolling: bool = pose.sage.action == pose.sage.BALL if pose.sage else game.character.rolling_mesh.visible
 check(not game.ball.in_loop and pose.motion == &"" and rolling, id + " returns to the ball on release")

func check_stride_at_travel_speeds(pose: Node, cadence: float) -> void:
 var player: AnimationPlayer = pose.motion_player
 var local_anchor: Vector3 = pose.motion_rig.get_child(0).position
 var ball: PlaygroundBall = game.ball
 var velocity := ball.linear_velocity
 var track_speed := ball.track_speed
 var position := player.current_animation_position
 var length := player.current_animation_length
 for speed: float in [-1200.0, 0.0, 120.0, 1800.0]:
  ball.linear_velocity = Vector2.RIGHT * speed
  ball.track_speed = speed
  var phase := player.current_animation_position / length
  pose._process(0.125)
  check(local_anchor.is_equal_approx(pose.motion_rig.get_child(0).position), pose.character + " keeps a fixed rig anchor through the Boost stride")
  var expected := fposmod(phase + 0.125 * cadence, 1.0)
  check(is_equal_approx(player.current_animation_position / length, expected), "%s %s advances at %s strides/s at %d px/s" % [pose.character, pose.motion, cadence, speed])
 ball.linear_velocity = velocity
 ball.track_speed = track_speed
 player.seek(position, true)
 pose._process(0.0)

func review_character(id: String, session: Node) -> void:
 var specials: CharacterSpecials = game.specials
 var pose = game.combo_celebration.character_pose
 specials.select_character(id)
 var target: Node2D = game.playfield.bumpers.front()
 target.position = Vector2(500, 450)
 game.ball.teleport_to(target.position + Vector2(-145, 100))
 await frames(4)
 game.presentation.camera_settings.zoom = 2.0
 game.presentation.reset_camera(game.ball.position)
 game.special_meter = specials.definition.meter_capacity
 var before: int = game.score
 check(specials.activate() and specials.pending_target == target, id + " boosts toward the selected bumper")
 var planted: Vector2 = specials.windup_origin
 check(is_equal_approx(specials.windup_remaining, 0.5), id + " begins with a half-second sprint")
 await frames(3)
 var rig: Node3D = pose.motion_rig
 if "--require-runners-set" in OS.get_cmdline_user_args(): check(rig != null, id + " has its original Runners rig")
 if rig:
  check(pose.motion == &"target_boost" and pose.motion_player.current_animation == pose.Assets.BOOST[id] and rig.is_visible_in_tree() and not game.character.rolling_mesh.visible, id + " uncurls into its own Boost clip")
  check(game.character.boost_wake.is_visible_in_tree(), id + " has its colored wake with the animated runner")
  check_stride_at_travel_speeds(pose, 2.0 * EXPECTED_BOOST_CYCLES)
  var original: Vector2 = specials.homing_direction
  target.position += Vector2(-55, 140)
  await frames(4)
  check(original.dot(specials.homing_direction) < 0.9, "Guidance updates the lock angle when the objective moves")
  var countdown: float = specials.windup_remaining
  session._open_spin_lab()
  var windup_player: AnimationPlayer = session.spin_lab.player
  check(is_equal_approx(windup_player.get_playing_speed() / windup_player.current_animation_length, 2.0 * EXPECTED_BOOST_CYCLES), "F8 previews the fast planted stride")
  await frames(3)
  check(specials.windup_remaining == countdown, "Pause holds the planted sprint")
  session._resume_spin_lab()
  var stayed_planted := true
  for tick in 80:
   if specials.windup_remaining <= 0.0: break
   stayed_planted = stayed_planted and game.ball.position.distance_to(planted) < 0.2
   await frames(1)
  check(stayed_planted and specials.windup_remaining == 0.0 and specials.pending_target == target, id + " stays planted and releases toward its live lock")
  check_stride_at_travel_speeds(pose, EXPECTED_BOOST_CYCLES)
  var camera: Camera3D = game.presentation.camera
  var at := rig.global_position
  for preset: int in game.PLAY_CAMERAS:
   game.select_play_camera(preset)
   pose._process(0.0)
   var origin := camera.unproject_position(at)
   var projected := camera.unproject_position(at + TablePresentation.map_point(specials.homing_direction)) - origin
   var nose := camera.unproject_position(at + rig.global_basis.z.normalized()) - origin
   check(projected.normalized().dot(nose.normalized()) > 0.995 and rig.global_basis.y.normalized().is_equal_approx(Vector3.UP), id + " stays perpendicular to the table and faces the target in camera %d" % preset)
  var floor_y: float = game.character.spin_root.global_position.y - pose.radius
  check(is_equal_approx(rig.get_child(0).global_position.y, floor_y), id + "'s stride uses the table surface as its floor")
  if DisplayServer.get_name() != "headless":
   await RenderingServer.frame_post_draw
   check(root.get_texture().get_image().save_png("res://test-results/target-boost/%s.png" % id) == OK, "Capture active " + id + " boost")
  session._open_spin_lab()
  var lab = session.spin_lab
  check(lab.active_clip == pose.Assets.BOOST[id] and lab.pivot.global_basis.orthonormalized().is_equal_approx(rig.global_basis.orthonormalized()) and is_equal_approx(lab.sliders.boost.value, 1.25) and is_equal_approx(lab.player.get_playing_speed() / lab.player.current_animation_length, EXPECTED_BOOST_CYCLES), "F8 opens at the same heading and shared stride rate as gameplay")
  var phase: float = lab.player.current_animation_position
  lab.sliders.boost.value = 2.0
  lab._process(0.05)
  check(is_equal_approx(lab.player.current_animation_position, fposmod(phase + 0.05 * 4.5 * lab.player.current_animation_length, lab.player.current_animation_length)), "Boost speed changes the actual preview stride without restarting the clip")
  session._resume_spin_lab()
  check(is_equal_approx(pose.motion_player.get_playing_speed() / pose.motion_player.current_animation_length, 4.5), "Resume applies the selected stride rate")
  pose.apply_settings(pose.settings.duplicate(), 1.25)
 else:
  check(game.character.boost_wake.is_visible_in_tree(), id + " has a directional boost with painted assets")
 for i in 230:
  if specials.homing_remaining <= 0.0: break
  await frames(1)
 var team_bonus := specials.definition.team.score_bonus("bumper", 500)
 check(game.scorecraft.last_award.normal_total == 500 and game.scorecraft.last_award.team_bonus == team_bonus, id + " earns one normal Boost award plus its Team bonus")
 check(game.score == before + 500 + team_bonus and pose.motion == &"" and game.character.rolling_mesh.visible, id + " curls on physical contact and cashes out once")
 game.ball.teleport_to(target.position + Vector2(160, -80))
 await frames(4)
 game.special_meter = specials.definition.meter_capacity
 # Exercise the normal painted-ball path on machines with the optional art installed.
 pose.motion_rig = null
 check(specials.activate(), id + " starts a second boost")
 await frames(2)
 var wake: MeshInstance3D = game.character.boost_wake
 var aim := Vector3(specials.homing_direction.x, 0.0, specials.homing_direction.y)
 check(wake.is_visible_in_tree() and wake.global_basis.y.normalized().dot(aim) < -0.99, id + " leaves a painted boost streak directly behind the shot")
 specials.clear_homing("Blocked")
 pose.motion_rig = rig
 check(pose.motion == &"" and game.character.rolling_mesh.visible and not game.character.boost_wake.visible, id + " curls immediately on cancellation")
