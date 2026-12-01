extends SceneTree
## Real Prototype draft, controller/keyboard input and a protected next-Act transfer.
const Session = preload("res://scripts/prototype/session.gd")
const ACT := "res://data/acts/Experiments/Lockbox.tres"
const SQUAD := ["sonic_omochao", "chip", "hero_chaos", "knuckles_omochao", "rc_ufo"]
const OUTPUT := "res://test-results/buddy-inventory"
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if ok: print("PASS | ", label)
 else:
  failures += 1
  push_error(label)

func frames(count := 3) -> void:
 for i in count: await process_frame

func pad(button: JoyButton) -> void:
 for pressed: bool in [true, false]:
  var event := InputEventJoypadButton.new()
  event.button_index = button
  event.pressed = pressed
  root.push_input(event, true)
 await frames()

func confirm_key() -> void:
 for pressed: bool in [true, false]:
  var event := InputEventKey.new()
  event.keycode = KEY_ENTER
  event.pressed = pressed
  root.push_input(event, true)
 await frames()

func wait_until(condition: Callable) -> bool:
 var deadline := Time.get_ticks_msec() + 80000
 while not condition.call() and Time.get_ticks_msec() < deadline: await process_frame
 return condition.call()

func open_draft(game: Node) -> bool:
 game.ball.freeze = true
 game.ball.serve_pending = false
 game.auto_launch_time = -1.0
 game._on_mechanic_score(&"switch_bank", "draft_test", game.act_score_target, game.active_scoring_id)
 var ready := await wait_until(func(): return game._next_ready())
 check(ready, "Production stream prepares the next Act")
 if not ready: return false
 var goal: Vector2 = game.active.runtime.goal_ring.center
 game._observe_authored_motion(goal, goal)
 check(game.drafting and paused and game.controls.input_blocked, "Real Goal opens a paused draft")
 await frames()
 return game.drafting

func run() -> void:
 check(DisplayServer.get_name() != "headless" and root.current_screen != DisplayServer.get_primary_screen(),
  "Rendered draft runs on the secondary display")
 if failures: quit(1); return
 DirAccess.make_dir_recursive_absolute(OUTPUT)
 var source = Session.Run.RunPlan.Document.load_document(ACT).document
 var paths: Array = []
 for i in 3:
  var path := OUTPUT.path_join("draft-act-%d.tres" % i)
  var copy: Resource = source.copy_document()
  check(copy.save_document(path) == OK, "Save an isolated Act fixture")
  paths.append(path)
 var config := Session.Run.RunPlan.Configuration.new(paths)
 config.zone_count = 1
 config.selected_theme_ids = ["green_hill"]
 var replay_seed := -1
 for candidate in 128:
  var probe := Session.Run.Buddies.new()
  for id: String in SQUAD: probe.choose(id)
  probe.run_seed = candidate
  if probe.offers()[0].id == "dark_chaos":
   replay_seed = candidate
   break
 check(replay_seed >= 0, "Fixture finds a deterministic full-slot replacement in the first position")
 if failures: quit(1); return
 var session := Session.new()
 session.settings_path = OUTPUT.path_join("session.cfg")
 session.archive_directory = OUTPUT.path_join("archives")
 session.run_configuration = Session.Run.RunPlan.Configuration.new([ACT])
 session.run_configuration.single_act_test = true
 session.run_configuration.zone_count = 1
 session.run_configuration.selected_theme_ids = ["green_hill"]
 root.add_child(session)
 session.sound_enabled = false
 session.run_configuration = config
 root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
 root.size = Vector2i(1280, 900)
 await session._start_configured_run(config, "sonic", false, replay_seed)
 var game: Node = session.game
 check(is_instance_valid(game), "Configured draft test creates a run")
 if not is_instance_valid(game): await finish(session); return
 check(await wait_until(func(): return game.started or not game.last_source_error.is_empty()) and game.started, "Real Prototype starts with source fixtures")
 if not game.started: await finish(session); return
 game.set_physics_process(false)
 for id: String in SQUAD: check(game.buddies.choose(id), "Fixture equips " + id)
 var base_speed: float = game.tuning.base.rolling_acceleration
 check(is_equal_approx(game.tuning.effective.rolling_acceleration, base_speed * 1.10), "Equipping immediately applies the run physics modifier")
 if not await open_draft(game): await finish(session); return
 var offers: Array = game.buddies.offers()
 check(offers.size() == 3 and offers[0].id == "dark_chaos" and offers[0].requires_replacement, "Three cards appear for a full inventory")
 var overlay := session.overlay_root
 check(root.gui_get_focus_owner() == overlay.find_child("Buddy_dark_chaos", true, false), "First offer receives controller focus")
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OUTPUT.path_join("draft-desktop.png")) == OK, "Capture desktop draft")
 var roster := overlay.find_child("BuddySlots", true, false) as Button
 roster.grab_focus()
 await pad(JOY_BUTTON_A)
 check(overlay.find_child("BuddyRoster", true, false).visible and game.buddies.offers() == offers, "Controller opens inventory without changing offers")
 var move := overlay.find_child("MoveBuddy_0_down", true, false) as Button
 move.grab_focus()
 await pad(JOY_BUTTON_A)
 check(game.buddies.slot_of("sonic_omochao") == 1 and game.buddies.offers() == offers, "Controller reorders equipment without rerolling")
 roster.grab_focus()
 await pad(JOY_BUTTON_A)
 root.size = Vector2i(640, 480)
 await frames(8)
 var offer := overlay.find_child("Buddy_dark_chaos", true, false) as Button
 offer.grab_focus()
 await pad(JOY_BUTTON_A)
 var first := overlay.find_child("Replace_chip", true, false) as Button
 check(root.gui_get_focus_owner() == first and game.buddies.slot_of("dark_chaos") < 0, "Inspecting a card moves focus to the replacement choices")
 overlay.find_child("BackToBuddyOffers", true, false).grab_focus()
 await pad(JOY_BUTTON_A)
 check(root.gui_get_focus_owner() == offer and game.buddies.offers() == offers, "Back restores the selected card without rerolling")
 await pad(JOY_BUTTON_A)
 await pad(JOY_BUTTON_DPAD_DOWN)
 var outgoing := overlay.find_child("Replace_sonic_omochao", true, false) as Button
 check(root.gui_get_focus_owner() == outgoing, "D-pad moves to the next occupied slot")
 if root.gui_get_focus_owner() != outgoing: await finish(session); return
 await pad(JOY_BUTTON_A)
 var preview := overlay.find_child("ResultingBuddyBuild", true, false) as Label
 var confirm := overlay.find_child("ConfirmBuddy", true, false) as Button
 check(preview != null and preview.text.contains("2. Dark Chaos Lv.1") and root.gui_get_focus_owner() == confirm
  and game.buddies.slot_of("sonic_omochao") == 1, "Narrow layout previews the exact new order before confirmation")
 var scroll := overlay.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
 check(scroll.scroll_vertical > 0 and offer.get_parent().columns == 2
  and scroll.get_global_rect().encloses(confirm.get_global_rect()), "Compact grid reflows and the confirmation button is visible")
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(OUTPUT.path_join("replacement-compact.png")) == OK, "Capture compact replacement preview")
 await pad(JOY_BUTTON_A)
 check(not game.drafting and not paused and game.buddies.slot_of("dark_chaos") == 1 and game.buddies.slot_of("sonic_omochao") < 0
  and is_equal_approx(game.tuning.effective.rolling_acceleration, base_speed), "Confirm replaces in place and clears the old physics modifier")
 check(game.scorecraft.team.id == "sonic" and game.scorecraft.award_bonuses.has("dark_chaos") and game.starting_balls == 2,
  "Incoming effects and Ball budget are live on the next Act, with Team intact")
 var arrived := await wait_until(func(): return not is_instance_valid(game.transfer))
 check(arrived, "Protected transfer arrives at next Spawn")
 if not arrived: await finish(session); return
 if not await open_draft(game): await finish(session); return
 var saved: Array = game.buddies.inventory()
 var draft: int = game.buddies.draft_index
 session.overlay_root.find_child("SkipBuddyDraft", true, false).grab_focus()
 await confirm_key()
 check(game.active_sequence == 2 and game.buddies.inventory() == saved and game.buddies.draft_index == draft + 1
  and game.buddies.run_counters.skipped_drafts == 1, "Keyboard Skip advances once without changing the build")
 var old_score: int = game.buddies.contributions.hero_chaos
 check(game.buddies.remove("hero_chaos") and not game.scorecraft.award_bonuses.has("hero_chaos"),
  "Removing a Buddy immediately clears its live score modifier")
 var receipt := Session.Telemetry.export_run(game.run_summary())
 check(receipt.buddy_score_contributions.hero_chaos == old_score and not receipt.buddies.has("hero_chaos")
  and receipt.total_score == receipt.normal_score + receipt.team_score + receipt.buddy_score,
  "Run telemetry preserves removed Buddy contributions and reconciles the Team-inclusive score")
 await finish(session)

func finish(session: Control) -> void:
 await session._close_run("test_finished")
 session.free()
 paused = false
 print("RESULT | Buddy draft UI | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
