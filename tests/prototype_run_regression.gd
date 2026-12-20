extends SceneTree
const Session = preload("res://scripts/prototype/session.gd")
var session: Control
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")

func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else:
  failures += 1
  push_error("FAIL | " + label)

func frames(count := 3) -> void:
 for i in count: await process_frame

func press(label: String) -> void:
 var button: Button
 for candidate: Node in session.overlay_root.find_children("*", "Button", true, false):
  if candidate.text.begins_with(label) or candidate.tooltip_text.begins_with(label): button = candidate; break
 check(button != null, "Visible action exists: " + label)
 if button == null: return
 var old_panel: Control = session.overlay_root
 button.pressed.emit()
 check(is_instance_valid(button), "Action emitter survives signal dispatch: " + label)
 if old_panel != session.overlay_root:
  check(is_instance_valid(old_panel) and old_panel.is_queued_for_deletion() and not old_panel.visible, "Replaced panel is hidden and retired after signal dispatch")

func await_transition() -> void:
 var until := Time.get_ticks_msec() + 180000
 while session.transitioning and Time.get_ticks_msec() < until: await process_frame
 check(not session.transitioning, "Button transition completes")

func resident_at(sequence: int) -> RefCounted:
 for act: RefCounted in session.game.resident:
  if act.plan.sequence == sequence: return act
 return null

func capture(label: String) -> void:
 if "--capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless": return
 await frames(5)
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://test-results/prototype-" + label + ".png")

func await_run() -> bool:
 var until := Time.get_ticks_msec() + 180000
 while (session.transitioning or not is_instance_valid(session.game) or not session.game.started) and Time.get_ticks_msec() < until:
  if session.state == "error": return false
  await process_frame
 return is_instance_valid(session.game) and session.game.started

func run() -> void:
 session = Session.new()
 # The Zone seam assertions require two different themes, including on reruns
 # after another test saved a single-theme configuration.
 DirAccess.make_dir_recursive_absolute("res://test-results")
 session.settings_path = "res://test-results/prototype-run-%d.cfg" % OS.get_process_id()
 var fixture_settings := ConfigFile.new()
 fixture_settings.set_value("run_setup", "selected_themes", ["green_hill", "casino_night"])
 fixture_settings.set_value("player", "retro_tv", false)
 check(fixture_settings.save(session.settings_path) == OK, "Isolated two-theme run settings are ready")
 session.archive_directory = "user://telemetry/runs/_validation/prototype_run_regression"
 root.add_child(session)
 check(session.state == "menu" and session.overlay_root.visible, "Player starts at the menu")
 var display: CanvasLayer = session.crt_layer
 check(display.visible and display.get_viewport() == root and display.layer > session.overlay.layer, "CRT covers Run Setup before a game exists")
 check(not session.overlay_root.find_children("*", "CheckButton", true, false).any(func(button): return button.text.contains("Retro TV")), "Options cannot disable Retro TV")
 var saved := ConfigFile.new()
 check(saved.load(session.settings_path) == OK and not saved.has_section_key("player", "retro_tv"), "The obsolete display preference is retired")
 await capture("menu")
 session.selected_character = "tails"
 session.sound_enabled = false
 session.practice_mode = false
 while session.setup_menu.checking: await process_frame
 if session.start_button.disabled:
  check(false, "Play unavailable after validation: " + session.setup_menu.reason.text)
  session.free()
  quit(1)
  return
 press("Play")
 check(await await_run(), "Menu starts the real streamed six-Act run")
 if not is_instance_valid(session.game) or not session.game.started:
  await session.return_to_menu()
  quit(1)
  return
 var game: Node = session.game
 var retro = game.retro_filter
 check(retro.crt_layer == display and display.visible and display.layer > game.hud.layer, "Gameplay shares the menu CRT above the HUD")
 var effects := [retro.Preset.N64, retro.Preset.VHS, retro.Preset.CRT]
 check(retro.selected_effects == effects, "A previous off preference cannot disable Retro TV")
 check(game.character_id == "tails" and game.act_score_target == 1000 and not game.exit_unlocked, "Character choice and first Act gate apply at startup")
 await capture("playing")
 game.toggle_pause()
 await frames()
 check(session.state == "paused" and paused, "Pause opens player session controls")
 check(display.visible and display.layer > session.overlay.layer, "CRT stays above pause controls")
 check(not session.overlay_root.find_children("*", "CheckButton", true, false).any(func(button): return button.text.contains("Retro TV")), "Pause cannot disable Retro TV")
 var shortcut := InputEventKey.new()
 shortcut.keycode = KEY_F4
 shortcut.pressed = true
 root.push_input(shortcut, true)
 check(paused and retro.selected_effects == effects, "The filter shortcut leaves paused gameplay unchanged")
 await capture("pause")
 press("Buddy Compendium")
 await frames()
 check(paused and session.collection.count() == 0 and session.overlay_root.find_child("BuddyCompendium", true, false).is_visible_in_tree(), "Browsing the Compendium in pause keeps play frozen")
 session.page_back.pressed.emit()
 press("Resume")
 await frames()
 check(session.state == "playing" and not paused, "Resume restores the same run")
 check(retro.selected_effects == effects, "Resume retains the full Retro TV stack")
 game.ball.freeze = true
 game.ball.serve_pending = false
 game.ball._teleport_pending = false
 game.set_physics_process(false)
 # This fixture controls awards explicitly. Tails can otherwise collect a nearby
 # rack ring while the deliberately frozen ball waits through rendered frames.
 game.ring_field.set_physics_process(false)
 var total := 0
 for index in Session.Run.RunPlan.ACT_COUNT:
  check(retro.selected_effects == effects, "Retro TV remains active in Act %d" % (index + 1))
  var until := Time.get_ticks_msec() + 180000
  while resident_at(index) == null and Time.get_ticks_msec() < until: await process_frame
  check(game.active_sequence == index and game.act_score == 0 and not game.exit_unlocked, "Act %d starts a fresh local target" % (index + 1))
  check(game.active.plan.zone == index / 3 and game.active.plan.theme == game.run_plan[index].theme, "Act %d uses its planned Zone and theme" % (index + 1))
  var saved_target: int = preload("res://scripts/act_editor/act_geometry.gd").load_document(game.active.act_path).document.score_target
  check(game.active.runtime.has("goal_ring") and not game.active.runtime.goal_ring.unlocked and game.active.document.score_target == saved_target, "Run-owned target locks the mandatory goal without editing the source Act")
  var backstop: StaticBody2D = game.active.runtime.get("goal_backstop")
  check(is_instance_valid(backstop) and not backstop.unlocked and backstop.marker.visible, "Each active connector starts with a closed backstop")
  var warning: Node3D = game.active.runtime.exit_warning
  check(warning.visible == (index > 0) and warning.find_children("*", "CollisionObject2D", true, false).is_empty(), "Cleared seam warning appears only after advancement and has no collisions")
  check(warning.position.z > TablePresentation.map_point(game.active.plan.offset + game.active.document.terrain_bounds().end).z, "Warning sits below the cleared connector, outside the new Act")
  if index == 1 and "--capture-seam" in OS.get_cmdline_user_args():
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://test-results/cleared-seam.png")
  var next: RefCounted = resident_at(index + 1)
  if index < Session.Run.RunPlan.ACT_COUNT - 1:
   until = Time.get_ticks_msec() + 180000
   while (next == null or not game._zone_ready(next.plan.zone)) and Time.get_ticks_msec() < until:
    await process_frame
    next = resident_at(index + 1)
   if next == null:
    check(false, "Next Act becomes ready before the deadline")
    await session.return_to_menu()
    quit(1)
    return
   var at: Vector2 = game.active.runtime.goal_ring.center
   game._observe_authored_motion(at + Vector2.DOWN * 2, at - Vector2.DOWN * 2)
   check(game.active_sequence == index, "Next Act cannot activate below the current target")
  await sample_play_time()
  var target: int = game.act_score_target
  var before_award: Vector2 = game.ball.position
  var transfer_serial: int = game.ball.transfer_serial
  var teleport_pending: bool = game.ball._teleport_pending
  game.active.runtime.mechanics.mechanic_score.emit(&"wall_switch", "integration_award", target)
  check(game.ball.position == before_award and game.ball.transfer_serial == transfer_serial and game.ball._teleport_pending == teleport_pending, "Earning the target does not move the Ball or request a teleport")
  if not game.scorecraft.last_award.has("total"):
   check(false, "Controlled integration award reaches Scorecraft after transfer")
   await session.return_to_menu()
   session.free()
   quit(1)
   return
  total += int(game.scorecraft.last_award.total)
  check(game.score == total and game.act_score >= target and game.exit_unlocked, "Act %d threshold uses local points and preserves cumulative score" % (index + 1))
  check(not backstop.unlocked, "The score target alone does not open a shortcut into the next Act")
  await sample_play_time()
  await frames(2)
  check(game.active_sequence == index and not game.drafting and not game.finished, "An unlocked Goal waits for contact before the Act can end")
  if index == 0:
   game.reset_ball(false)
   await frames()
   check(game.score == total and game.act_score >= target and game.exit_unlocked, "Checkpoint retry keeps legitimately earned points and open exit")
   game.ball.serve_pending = false
   game.ball._teleport_pending = false
  # Zero-point fresh builders exercise the cut-in at the goal without adding
  # to the six Act payouts this ledger regression reconciles.
  for hit in 5: game._on_mechanic_score(&"switch_bank", "goal-builder-%d" % hit, 0, game.active_scoring_id)
  check(game.combo_celebration.visible, "Goal fixture reaches a live celebration")
  if index < Session.Run.RunPlan.ACT_COUNT - 1:
   var at: Vector2 = game.active.runtime.goal_ring.center
   game.ball.position = at - Vector2.DOWN * 2
   game._observe_authored_motion(at + Vector2.DOWN * 2, at - Vector2.DOWN * 2)
   check(game.drafting and session.state == "draft" and paused and game.active_sequence == index, "Physical Act clear pauses for a mandatory Buddy choice")
   await frames()
   var roster_button: Button = session.overlay_root.find_child("BuddySlots", true, false)
   var roster: Control = session.overlay_root.find_child("BuddyRoster", true, false)
   if roster_button != null: roster_button.button_pressed = true
   check(roster != null and roster.visible and roster.get_child_count() == maxi(1, game.buddies.levels.size() * 2) and game.drafting, "The build inspector lists every acquisition during a mandatory draft")
   if roster_button != null: roster_button.button_pressed = false
   check(backstop.unlocked and backstop.collision_layer == 0 and not backstop.marker.visible, "The cleared rail opens for the receiving Act")
   check(not game.combo_celebration.visible, "Draft immediately dismisses the previous Act's celebration")
   check(not game.buddies.offers().is_empty() and not game.choose_buddy("unknown"), "Draft offers available upgrades and rejects an invalid ID")
   var before_draft: int = game.score
   game.active.runtime.mechanics.complete_feature(&"switch_bank", "during_draft", 100)
   game.toggle_pause()
   check(paused and game.score == before_draft, "Draft cannot be skipped with pause or score while awaiting a choice")
   await capture("draft")
   var chosen: String = game.buddies.offers()[0].id
   var previous_level: int = game.buddies.levels.get(chosen, 0)
   var discovered: int = session.collection.count()
   var offer_card: Button = session.overlay_root.find_child("Buddy_" + chosen, true, false)
   check(session.collection.levels == game.buddies.levels, "Viewing a hand never discovers its offers")
   check((offer_card.find_child("NewBuddy", true, false) != null) == (previous_level == 0), "Only undiscovered cards carry a NEW badge")
   if chosen == "death_egg":
    # This fixture clears each Act with exactly one target-sized switch award.
    # The default Ring category penalizes that award and leaves the exit closed.
    var offer: Button = session.overlay_root.find_child("Buddy_death_egg", true, false)
    var picker := offer.find_child("BuddyChoice", true, false) as OptionButton
    for option in picker.item_count:
     if picker.get_item_metadata(option) == "gimmick":
      picker.select(option)
      picker.item_selected.emit(option)
      break
   press(str(Session.Run.Buddies.CATALOG[chosen].name))
   check(session.collection.levels.get(chosen) == previous_level + 1 and session.collection.count() == discovered + int(previous_level == 0), "Accepted picks update the Compendium immediately and upgrades count once")
   check(game.compendium_notice.is_empty() == (previous_level > 0), "Only a first pick announces a discovery during transfer")
   if chosen == "death_egg":
    check(game.buddies.chosen_category == "gimmick", "Death Egg applies the selected category to upcoming switch awards")
   check(not paused and game.active_sequence == index + 1 and game.balls_remaining == game.starting_balls and is_instance_valid(game.transfer) and game.ball.freeze and game.ball.linear_velocity == Vector2.ZERO, "Buddy choice starts a protected transfer with a fresh Buddy-adjusted budget")
   if index == 0 and "--capture" in OS.get_cmdline_user_args():
    while is_instance_valid(game.transfer) and game.transfer.elapsed < 0.55: await process_frame
    await capture("act-transfer")
   var transfer_started := Time.get_ticks_msec()
   var transfer_deadline := transfer_started + 180000
   var active_seconds := 0.0
   # Transfer advances on process delta, which Godot clamps during shader stalls.
   # Check its simulation-time allowance separately from the loading watchdog.
   var transfer_budget: float = Session.Run.SpawnTransfer.DURATION + 1.0
   while is_instance_valid(game.transfer) and active_seconds < transfer_budget and Time.get_ticks_msec() < transfer_deadline:
    await process_frame
    if not paused: active_seconds += root.get_process_delta_time()
   var arrived: bool = not is_instance_valid(game.transfer) and game.ball.position.distance_to(game.active.spawn()) < 1.0 and not game.controls.input_blocked
   if not arrived:
    print("PROTOTYPE_TRANSFER_FAILED | ", JSON.stringify({"act": index + 2, "wall_ms": Time.get_ticks_msec() - transfer_started,
     "active_seconds": active_seconds, "transfer_elapsed": game.transfer.elapsed if is_instance_valid(game.transfer) else -1.0,
     "paused": paused, "loading_boundary": game.loading_boundary, "library_stage": game.library.profile_stage,
     "library_error": game.library.error, "spawn_distance": game.ball.position.distance_to(game.active.spawn()), "controls_blocked": game.controls.input_blocked}))
   check(arrived, "Act transfer arrives at the authored spawn and releases controls")
   if not arrived:
    await session.return_to_menu()
    session.free()
    quit(1)
    return
   game.ball.freeze = true
   game.ball.serve_pending = false
   game.ball._teleport_pending = false
   check(game.buddies.levels[chosen] == previous_level + 1 and not game.choose_buddy(chosen), "Buddy choice upgrades once and cannot be submitted twice")
   if index == 2:
    check(not game.finished and game.active.plan.zone == 1 and game.active_sequence == 3 and not game.buddies.levels.is_empty(), "The Zone boundary preserves the build and enters the next theme")
    check(not game.combo_celebration.visible and game.scorecraft.builder_hits == 0, "Zone transfer clears the old celebration and streak")
   # Move the frozen integration fixture to the new Act for camera/retirement checks.
   game.ball.position = game.active.spawn()
   if index == 2: await capture("zone-two")
  else:
   var at: Vector2 = game.active.runtime.goal_ring.center
   game._observe_authored_motion(at + Vector2.DOWN * 2, at - Vector2.DOWN * 2)
   game._observe_authored_motion(at + Vector2.DOWN * 2, at - Vector2.DOWN * 2)
   check(not backstop.unlocked and backstop.collision_layer == 1, "The final connector stays capped after the winning shot")
 check(game.finished and session.state == "results" and session.last_summary.acts.size() == 6, "Only the sixth physical exit produces the completed two-Zone result")
 await capture("results")
 press("Buddy Compendium")
 await frames()
 check(session.state == "results" and session.collection.levels == game.buddies.levels, "Results opens the collection with every picked Buddy")
 session.page_back.pressed.emit()
 var copied: String = session.run_data_json()
 var data = JSON.parse_string(copied)
 check(data is Dictionary and data.won and data.acts.size() == 6 and data.total_score == session.last_summary.score, "Successful run exports all six Acts as plain JSON")
 check(data.buddy_drafts.size() == 5 and data.buddy_drafts.all(func(draft): return draft.outcome == "picked" and draft.hands.size() == 1 and draft.hands[0].offers.size() == 3), "Only the five between-Act drafts contribute offers and choices")
 check(data.acts.all(func(act): return not act.buddy_state.has("buddy_drafts")), "The archive stores draft history once per run")
 # Match the export's full float precision for authored atmosphere values.
 var expected_setup = JSON.parse_string(JSON.stringify(game.effective_configuration().snapshot(), "", false, true))
 var expected_course = JSON.parse_string(JSON.stringify(game.course_snapshot(), "", false, true))
 check(data.run_configuration == expected_setup and data.configuration_fingerprint == game.effective_configuration().fingerprint() and data.course == expected_course, "Copied JSON includes effective configuration, fingerprint and full course")
 var identities_match := true
 for i in data.acts.size():
  identities_match = identities_match and data.acts[i].theme == data.course[i].theme and data.acts[i].source == data.course[i].source and data.acts[i].target == data.course[i].target
 check(identities_match, "Each telemetry Act retains actual theme, source and target")
 press("Copy run data")
 check(session.copy_status.visible and session.copy_status.text == "Run data copied", "Copy action confirms telemetry export")
 if DisplayServer.get_name() != "headless":
  check(DisplayServer.clipboard_get().replace("\r\n", "\n") == copied, "OS clipboard contains the exact pretty-printed run JSON")
 if "--telemetry-sample" in OS.get_cmdline_user_args():
  FileAccess.open("res://test-results/run-telemetry-success.json", FileAccess.WRITE).store_string(DisplayServer.clipboard_get())
 check(session.last_summary.score == total and session.last_summary.normal_score == 13500 and game.results.size() == 6, "Results preserve all six separate Act awards exactly once")
 check(game.pending.is_empty() and not game.loading_boundary, "Final exit does not wait for an imaginary seventh Act")
 if "--no-bakes" not in OS.get_cmdline_user_args():
  check(game.library.fallback_builds == 0 and game.library.visual_bake_hits == 6 and game.library.theme_bake_hits == 2, "Both Zones use six disk Act variants and two baked themes without runtime construction")
 else:
  check(game.library.fallback_builds == 6 and game.library.visual_bake_hits == 0, "Authoring mode builds all six Acts from source")
 game.active.runtime.mechanics.mechanic_score.emit(&"spinner_tick", "late", 5)
 check(game.score == total, "Completed run rejects late mechanic rewards")
 var settings := ConfigFile.new()
 check(settings.load(session.settings_path) == OK and int(settings.get_value(Session.CHALLENGE_RECORDS, "score", 0)) >= 13500, "Completed two-Zone Challenge personal best is saved separately")
 var original_course: Array = game.course_snapshot()
 var original_seed: int = game.run_seed
 var original_config: String = game.effective_configuration().fingerprint()
 var original_archive: String = session.archive_result.path
 session.run_feel.text = "First camera comparison"
 session.run_feel.text_changed.emit()
 press("Replay same course")
 check(await await_run(), "Results replays the completed course")
 check(session.game.run_seed == original_seed and session.game.course_snapshot() == original_course, "Replay restores every Act, theme, atmosphere and target in order")
 check(session.game.character_id == "tails" and not session.game.practice_mode and session.game.effective_configuration().fingerprint() == original_config, "Replay retains the character, Challenge mode and run setup")
 check(JSON.parse_string(FileAccess.get_file_as_string(original_archive)).run_feel == "First camera comparison", "Replay flushes feedback to the previous attempt")
 check(session.game.score == 0 and session.game.act_score == 0 and session.game.active_sequence == 0 and not session.game.exit_unlocked, "Replay clears progress and locks the first exit again")
 check(session.game.buddies.levels.is_empty() and session.game.scorecraft.award_bonuses.is_empty(), "Replay clears Buddy levels, bonuses and contribution ledgers")
 check(session.game.buddies.draft_history.is_empty(), "A replay starts without previous offers or choices")
 check(session.collection.count() > 0, "Replay keeps the Compendium independent of the new roster")
 await session.return_to_menu()
 check(session.state == "results" and session.game == null and session.archive_result.path != original_archive and session.run_feel.text.is_empty(), "The replay archives separately with a fresh notes field")
 press("Replay same course")
 check(await await_run() and session.game.run_seed == original_seed and session.game.course_snapshot() == original_course, "Abandoned Results restore the same course after the old game is freed")
 session.game.balls_remaining = 1
 session.game._on_ball_drained()
 check(session.state == "results" and session.last_summary.termination_reason == "out_of_balls", "The last drain opens loss Results")
 press("Replay same course")
 check(await await_run() and session.game.course_snapshot() == original_course and session.game.balls_remaining == Session.Run.BALLS_PER_ACT, "A loss replays the same layout with a full Ball budget")
 await session.return_to_menu()
 press("New run")
 check(await await_run(), "New run starts a fresh attempt from Results")
 var pinned := Array(OS.get_cmdline_user_args()).any(func(arg: String): return arg.begins_with("--seed="))
 check(session.game.run_seed == original_seed if pinned else session.game.run_seed != original_seed, "New run draws its own seed unless the launch command pins one")
 session.game.toggle_pause()
 await frames()
 press("Restart run")
 check(await await_run(), "Restart from pause finishes cleanup and starts a fresh run")
 check(not paused and session.game.score == 0, "Restart releases pause and clears score")
 check(session.game.retro_filter.selected_effects == effects, "Restart keeps Retro TV on")
 check(session.game.retro_filter.crt_layer == display and display.visible, "Restart reuses the same CRT display")
 check(not session.game.combo_celebration.visible and session.game.combo_celebration.milestone == 0, "Restart owns an empty celebration")
 session.game.toggle_pause()
 await frames()
 press("Return to menu")
 await await_transition()
 check(session.state == "results" and session.game == null and not paused, "Abandoning closes the run and opens partial Results")
 check(display.is_inside_tree() and display.visible, "CRT covers results after the game is freed")
 press("Return to menu")
 await await_transition()
 check(session.state == "menu", "Leaving abandoned Results restores the menu")
 check(session.crt_layer == display and display.visible, "Returning to Run Setup keeps the original CRT display")
 while session.setup_menu.checking: await process_frame
 press("Play")
 await session.return_to_menu()
 check(session.state == "results" and session.game == null, "Abandoning safely cancels an unfinished startup")
 check(not session.overlay_root.find_children("*", "Button", true, false).any(func(button: Button): return button.text == "Replay same course"), "Cancelling before play offers no unplayed course to replay")
 await session.return_to_menu()
 session.free()
 print("RESULT | Prototype run | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func sample_play_time() -> void:
 if "--telemetry-sample" not in OS.get_cmdline_user_args(): return
 var game: Node = session.game
 game.auto_launch_time = -1.0
 game.ball.position = game.active.runtime.goal_ring.center + Vector2(0, -100)
 game.previous_goal_position = game.ball.position
 game._goal_motion_ready = false
 game.set_physics_process(true)
 await create_timer(0.35).timeout
 game.set_physics_process(false)
