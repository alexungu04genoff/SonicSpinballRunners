extends SceneTree
## Use an isolated user directory. Pass --seed=24 for the Main Game menu
## or --player-run for the numbered preview. Both select scored Endless.
const Session = preload("res://scripts/prototype/session.gd")
const Run = Session.Run
const Plan = Run.RunPlan.StreamPlan
var failures := 0
var checks := 0

func _initialize() -> void:
 run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error("FAIL | " + label)

func capture(label: String) -> void:
 if DisplayServer.get_name() == "headless" or "--captures" not in OS.get_cmdline_user_args(): return
 for frame in 5: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("user://player-" + label + ".png")

func check_course(config: RefCounted) -> void:
 var docs := []
 for path: String in config.selected_act_paths: docs.append(Run.RunPlan.Document.load_document(path).document)
 var game := Run.new()
 # This planner-only fixture never enters the tree. Normally _ready owns this node.
 game.add_child(game.terrain_shadows)
 game.run_configuration = config
 game.planner = Plan.new(18)
 var visited := {}
 for zone in 18:
  var batch := game._next_planned_zone(docs)
  check(batch.size() == 3, "The run continues past seven Zones")
  if batch.is_empty(): break
  if zone < config.selected_theme_ids.size(): visited[batch[0].theme] = true
  check(batch[0].atmosphere.name.ends_with(" · Authored"), "Every Zone uses an authored variant")
  check(batch[0].sequence == zone * 3 and batch[0].zone == zone, "Zone and score sequence increase together")
 check(visited.has_all(config.selected_theme_ids) and not visited.has("space_colony_ark"), "All active themes appear in the opening cycle")
 check(game.run_plan.size() == 54, "The next theme cycle continues the same course")
 game.free()

func run() -> void:
 var session := Session.new()
 session.settings_path = "user://player-regression.cfg"
 session.archive_directory = "user://player-regression"
 DirAccess.remove_absolute(session.settings_path)
 root.add_child(session)
 var config: RefCounted = session.run_configuration
 var preview := Run.RunPlan.Configuration.Profile.player_run()
 if preview:
  check(config.endless and not session.practice_mode, "Challenge starts with Endless selected")
  check(config.selected_act_paths.size() == 30 and config.selected_act_paths.all(func(path): return path in Plan.ROTATION_PATHS), "All 30 player Acts are selected")
 else:
  check(not config.endless and not session.practice_mode and config.selected_act_paths == session.available_act_paths, "Main Game starts with the authored pool")
 check(config.selected_theme_ids == Plan.Registry.IDS, "Every active player theme is selected")
 var deadline := Time.get_ticks_msec() + 240000
 while session.setup_menu.checking and Time.get_ticks_msec() < deadline: await process_frame
 check(not session.start_button.disabled, "Play is available after validating the course")
 if failures:
  quit(1)
  return
 session.setup_menu.zones.value = 7
 check(not config.endless and session.setup_menu.run_length.text == "21 Acts", "A numbered course still sets a finish line")
 session.setup_menu.zones.value = 0
 check(config.endless and not session.start_button.disabled and not session.setup_menu.checking, "Choosing Endless reuses the validated pool")
 var saved := ConfigFile.new()
 saved.load(session.settings_path)
 var restored := Run.RunPlan.Configuration.new()
 restored.read_preferences(saved, session.available_act_paths)
 check(restored.endless and restored.fingerprint() == config.fingerprint(), "Player settings restore the same Endless pool")
 saved.set_value("run_setup", "excluded_acts", ["res://data/acts/Authored/Kitefall Bend.tres", "res://data/acts/Authored/Board 29.tres"])
 restored.read_preferences(saved, session.available_act_paths)
 check(restored.selected_act_paths.size() == config.selected_act_paths.size() - 2 and "res://data/acts/Authored/Board 1.tres" not in restored.selected_act_paths and "res://data/acts/Authored/Board 29.tres" not in restored.selected_act_paths, "Selections survive the change to numbered boards")
 check_course(config)
 await capture("menu")
 if preview: await session._start_configured_run(config, session.selected_character, false, 24)
 else: session.start_button.pressed.emit()
 deadline = Time.get_ticks_msec() + 180000
 while (not is_instance_valid(session.game) or not session.game.started) and session.state != "error" and Time.get_ticks_msec() < deadline: await process_frame
 var game: Node = session.game
 check(is_instance_valid(game) and game.started, "Player run starts from disk")
 if not is_instance_valid(game) or not game.started:
  quit(1)
  return
 check(game.balls_remaining == 3 and not game.exit_unlocked, "Challenge starts with three Balls and a locked Goal")
 check(game.run_configuration.endless and game.prepare_whole_zones, "Play uses scored Endless streaming")
 if preview: check(not game.fps_label.visible and not session._can_inspect_character(), "Developer controls stay out of player view")
 check(game.resident.size() == 3 and game._zone_ready(0), "The entire opening Zone is ready before launch")
 await capture("play")
 game.set_physics_process(false)
 game.ring_field.set_physics_process(false)
 var upgrades := {}
 var budget: int = game.build_budget_usec
 for sequence in 6:
  var hud: Control = game.player_hud
  var plan: Dictionary = game.active.plan
  var atmosphere_label: String = plan.atmosphere.name.trim_suffix(" · Authored")
  check(hud.act_name.text == game.act_title(game.active) and hud.variant.text == "%s  ·  %s" % [game.library.themes[plan.theme].display_name, atmosphere_label], "The location matches the active Act and selected atmosphere without the authoring marker")
  check(hud.act_name.position.x > hud.size.x * 0.5 and hud.variant.position.y > hud.size.y - 80, "The location stays in the lower right")
  game.ball.freeze = true
  game.ball.serve_pending = false
  game.ball._teleport_pending = false
  game.auto_launch_time = -1.0
  game.ball.position = game.active.spawn()
  var goal: Vector2 = game.active.runtime.goal_ring.center
  game._observe_authored_motion(goal, goal)
  check(not game.drafting and not game.exit_unlocked, "Early Goal contact cannot skip the target")
  # Delay a later Act for the first crossing and the destination itself
  # for the second. Only the latter should park the Ball.
  if sequence < 2:
   deadline = Time.get_ticks_msec() + 120000
   while (game.resident[-1].plan.sequence < sequence + 3 or not game._zone_ready(plan.zone + 1)) and session.state != "error" and Time.get_ticks_msec() < deadline:
    await process_frame
   check(game.resident[-1].plan.sequence == sequence + 3 and game._zone_ready(plan.zone + 1), "Play preloads exactly three Acts ahead, including the next backdrop")
   check(not game.drafting and not game.exit_unlocked and not paused and not game.loading_panel.visible, "Streaming leaves the current Act playable before scoring")
  elif sequence == 2:
   check(game.resident[-1].plan.sequence == 4 and game._zone_ready(1), "Only the last Act of Zone two is still missing")
  else:
   check(game.resident[-1].plan.sequence == 5, "Zone three is still waiting for its first attachment")
  check(game.active_sequence == sequence and game.act_score_target == 1000 + sequence * 500, "Targets rise across Zone boundaries")
  game.active.runtime.mechanics.mechanic_score.emit(&"wall_switch", "player_test", game.act_score_target)
  var late := sequence == 5
  check(game._next_ready() != late and not game.loading_boundary, "Only unfinished work can delay a scored Goal")
  game._observe_authored_motion(goal, goal)
  if late:
   game.build_budget_usec = budget
   check(game.loading_boundary and paused and game.ball.freeze and game.controls.input_blocked, "Zone loading protects the Ball and controls")
   check(game.loading_panel.visible and game.loading_label.text.contains("ZONE %d" % [plan.zone + 2]) and game.loading_label.text.contains("Loading Act 1 / 3"), "The incoming Zone and destination Act are announced")
   game.toggle_pause()
   check(paused and not game.drafting, "Pause cannot resume the game while loading")
   await capture("zone")
   deadline = Time.get_ticks_msec() + 120000
   while game.loading_boundary and session.state != "error" and Time.get_ticks_msec() < deadline: await process_frame
   check(game._next_ready() and not game.loading_panel.visible and not game.goal_pending, "The next Act and backdrop are ready before the draft")
   check(game.resident[-1].plan.sequence == 6, "The draft opens before later Acts in the incoming Zone finish loading")
  elif sequence == 2:
   check(game.drafting and not game.loading_boundary and not game.loading_panel.visible, "A ready first Act opens the draft on the Goal frame")
   game.build_budget_usec = budget
   deadline = Time.get_ticks_msec() + 120000
   while game.resident[-1].plan.sequence < 5 and session.state != "error" and Time.get_ticks_msec() < deadline: await process_frame
   check(game.drafting and paused and game.resident[-1].plan.sequence == 5, "Remaining preparation finishes without interrupting the open draft")
  check(game.results.size() == sequence + 1, "Each Goal records one result")
  check(game.drafting and session.state == "draft" and not game.finished, "The Goal opens a Buddy draft")
  if not game.drafting: break
  var pending := Run.Buddies.Course.targets([game.pending_act.document], false, game.specials.definition.character_type, false, game.scorecraft.config.rings_per_link)
  check(game.draft_targets().get("next_act") == pending.next_act, "The draft checks the incoming Act, including across Zone boundaries")
  var offers: Array = game.buddies.offers()
  if offers.is_empty(): break
  var choice: Dictionary = offers[0]
  for offer: Dictionary in offers:
   if offer.acquired:
    choice = offer
    break
   # Fill the five slots before taking a slot expansion. A full roster
   # guarantees an eligible upgrade even when the initial draw changes.
   if not Run.Buddies.CATALOG[choice.id].persistent and Run.Buddies.CATALOG[offer.id].persistent:
    choice = offer
  var level: int = game.buddies.levels.get(choice.id, 0)
  if sequence == 0: await capture("draft")
  if level > 0:
   if upgrades.is_empty(): await capture("upgrade")
   upgrades[choice.id] = level + 1
  var button: Button = session.overlay_root.find_child("Buddy_" + choice.id, true, false)
  if sequence in [1, 2]: game.build_budget_usec = 0
  button.pressed.emit()
  deadline = Time.get_ticks_msec() + 20000
  while is_instance_valid(game.transfer) and Time.get_ticks_msec() < deadline: await process_frame
  check(game.buddies.levels.get(choice.id, 0) == level + 1 and not game.drafting, "Buddy selection carries into the next Act")
  if not preview and game.active.runtime.launch_tubes.is_empty():
   check(game.auto_launch_time > 0.0 and not game.controls.input_blocked, "An Act without a tube schedules its automatic launch")
   check(game.ring_field.scoring_enabled and not game.ball.freeze, "The automatic launch restores play after the transfer")
  else:
   var tube: Node = game.ball.launch_tube
   check(is_instance_valid(tube) and tube.contained and game.ball.serve_pending and not game.controls.input_blocked, "The next table accepts launch input after a Buddy pick")
   check(game.ball.collision_layer == 0 and game.ball.collision_mask == 0 and not game.ring_field.scoring_enabled, "Docked Balls stay isolated until the player launches")
 check(not upgrades.is_empty() and game.active_sequence == 6 and game.act_score_target == 4000, "An upgraded team reaches Zone three")
 for id: String in upgrades:
  check(game.buddies.levels.get(id, 0) == upgrades[id], "Zone three retains the upgraded level of " + id)
 check(game.library.fallback_builds == 0, "Every streamed Act uses baked data")
 for loss in 12:
  if game.finished: break
  game._spend_ball()
 check(game.finished and session.state == "results" and session.endless_best_score == game.score, "Running out of Balls records the Endless best")
 await capture("results")
 await session.return_to_menu()
 check(session.state == "menu" and not session.start_button.disabled and session.setup_menu.bake_errors.is_empty(), "Returning from scored Endless skips the level scan")
 session.free()
 print("RESULT | Player run | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
