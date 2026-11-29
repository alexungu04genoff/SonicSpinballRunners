extends SceneTree
## Exercise the editor's --act launch through the real Prototype session.
## Run with: -- --act res://data/acts/Experiments/Lockbox.tres
const Session = preload("res://scripts/prototype/session.gd")
var checks := 0
var failures := 0
var session: Control

func _initialize() -> void: run.call_deferred()

func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else: failures += 1; push_error("FAIL | " + label)

func wait_started() -> bool:
 var deadline := Time.get_ticks_msec() + 120000
 while Time.get_ticks_msec() < deadline:
  if is_instance_valid(session.game):
   if session.game.started: return true
   if not session.game.last_source_error.is_empty(): return false
  await process_frame
 return false

func run() -> void:
 if "--act" not in OS.get_cmdline_user_args():
  push_error("Pass -- --act res://data/acts/Experiments/Lockbox.tres")
  quit(1)
  return
 root.size = Vector2i(1280, 900)
 session = Session.new()
 session.settings_path = "user://act-test-regression-%d.cfg" % Time.get_ticks_usec()
 session.archive_directory = "user://act-test-regression-telemetry"
 root.add_child(session)
 var started := await wait_started()
 check(started, "Editor --act starts the saved Act in Prototype without pre-baking")
 if started:
  var game: Node = session.game
  game.set_physics_process(false)
  game.ball.freeze = true
  game.auto_launch_time = -1.0
  var goal: Node3D = game.active.runtime.goal_ring
  var backstop: StaticBody2D = game.active.runtime.get("goal_backstop")
  if game.active.document.exit_width > 0:
   await physics_frame
   var center: Vector2 = game.active.plan.offset + Vector2((game.active.document.exit_start_x + game.active.document.exit_width * 0.5) * game.active.document.cell_size, 0.0)
   var query := PhysicsRayQueryParameters2D.create(center + Vector2.DOWN * 4.0, center + Vector2.UP * 4.0, 1)
   var hit: Dictionary = game.ball.get_world_2d().direct_space_state.intersect_ray(query)
   check(is_instance_valid(backstop) and hit.get("collider") == backstop, "A physical backstop spans the solo Act's exit connector")
   game._detach_launch_tube()
   game.ball.freeze = false
   game.ball.teleport_to(center + Vector2.DOWN * (game.ball.radius + 18.0), Vector2.UP * 400.0)
   var bounced := false
   for tick in 30:
    await physics_frame
    if game.ball.linear_velocity.y > 80.0 and game.ball.position.distance_to(center) < game.ball.radius + 18.0:
     bounced = true
     break
   check(bounced and not game.finished, "An early upward shot rebounds back into the solo table")
   game.ball.freeze = true
  check(game.run_plan.size() == 1 and game.resident.size() == 1 and game.practice_mode, "One-Act Practice uses only the requested source")
  # Exercise a nondefault authored value without rewriting the experimental source.
  game.active.document.authored_difficulty = 4
  var partial: Dictionary = game._act_result(false).telemetry
  check(partial.authored_difficulty == game.active.document.authored_difficulty and partial.authored_difficulty_label == game.active.document.difficulty_label() and partial.act_fingerprint == game.active.document.fingerprint(), "Partial Act telemetry captures authored difficulty and exact document revision")
  check(goal.is_visible_in_tree() and goal.center == game.active.document.goal_center() and not goal.unlocked, "Authored Goal is rendered at its saved position and starts locked")
  game._observe_authored_motion(goal.center, goal.center)
  check(not game.finished, "Goal cannot complete before the Prototype score target")
  game.ball.serve_pending = false
  game.active.runtime.mechanics.mechanic_score.emit(&"wall_switch", "act_test_award", game.act_score_target)
  check(game.act_score_target == 1000 and goal.unlocked, "Prototype scoring unlocks the gold Goal at 1,000 points")
  if is_instance_valid(backstop):
   check(backstop.collision_layer == 1 and not backstop.unlocked, "Lighting the solo Goal keeps the exit backstop solid")
  if DisplayServer.get_name() != "headless":
   game.ball.position = goal.center + Vector2(0, 60)
   game.presentation.reset_camera(game.ball.position)
   for frame in 30: await process_frame
   await RenderingServer.frame_post_draw
   DirAccess.make_dir_recursive_absolute("res://test-results")
   root.get_texture().get_image().save_png("res://test-results/prototype-act-goal.png")
  game.select_play_camera(TablePresentation.CameraPreset.REAL_PINBALL)
  game._observe_authored_motion(goal.center - Vector2(40, 0), goal.center + Vector2(40, 0))
  check(game.finished and session.state == "results" and session.last_summary.won and session.last_summary.acts.size() == 1, "Goal contact completes the Act through the Prototype results screen")
  var exported: Dictionary = preload("res://scripts/prototype/run_telemetry.gd").export_run(session.last_summary)
  var copied: Dictionary = JSON.parse_string(JSON.stringify(exported))
  check(copied.telemetry_format_version == preload("res://scripts/prototype/run_telemetry.gd").FORMAT_VERSION and copied.acts[0].authored_difficulty == partial.authored_difficulty and copied.acts[0].act_fingerprint == partial.act_fingerprint, "Completed Act exports difficulty and fingerprint in current telemetry schema")
  var archived: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(session.archive_result.path))
  check(archived.telemetry_format_version == preload("res://scripts/prototype/run_telemetry.gd").FORMAT_VERSION and archived.acts[0].authored_difficulty == 4 and archived.acts[0].authored_difficulty_label == "Hard", "Automatic local archive retains the nondefault authored rating")
  check(session.best_score == 0 and session.practice_best_score == 0 and not FileAccess.file_exists(session.settings_path), "Act tests do not overwrite normal run preferences or records")
  var original_seed: int = game.run_seed
  var original_course: Array = game.course_snapshot()
  var replay_button: Button
  for button: Node in session.overlay_root.find_children("*", "Button", true, false):
   if button.text == "Replay same course": replay_button = button
  check(replay_button != null, "Editor Act Results exposes Replay same course")
  if replay_button == null:
   await session._close_run("test_failed")
   session.free()
   quit(1)
   return
  replay_button.pressed.emit()
  while session.transitioning: await process_frame
  started = await wait_started()
  check(started and session.game.act_score == 0 and not session.game.active.runtime.goal_ring.unlocked, "Replay reloads the saved Act with fresh score and Goal state")
  check(session.game.run_seed == original_seed and session.game.course_snapshot() == original_course and session.game.practice_mode, "Replay retains the single Act, theme, seed and Practice mode")
  check(session.game.presentation.camera_preset == TablePresentation.CameraPreset.REAL_PINBALL, "Replay keeps the chosen camera for the next attempt")
  await session._close_run("test_finished")
  DirAccess.remove_absolute(ProjectSettings.globalize_path(session._camera_settings_path()))
  session._show_menu()
  check(session.start_button.text == "Play" and session.run_configuration.single_act_test and session.run_configuration.selected_act_paths.size() == 1 and not is_instance_valid(session.setup_menu), "Act-test menu retains a single source with theme selection")
 else:
  await session._close_run("test_failed")
 session.free()
 paused = false
 print("RESULT | Prototype Act playtest | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
