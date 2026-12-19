extends SceneTree
## Real Prototype selection, score wiring, pause/retry, archive and replay lifecycle.
const Session = preload("res://scripts/prototype/session.gd")
const ACT := "res://data/acts/Experiments/Lockbox.tres"
var session: Control
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else: failures += 1; push_error("FAIL | " + label)

func start_character(id: String) -> Node:
 await session._start_configured_run(session.run_configuration, id, true, 314)
 var deadline := Time.get_ticks_msec() + 90000
 while not session.game.started and session.game.last_source_error.is_empty() and Time.get_ticks_msec() < deadline:
  await process_frame
 check(session.game.started, "Prototype starts as " + id)
 if not session.game.started: return null
 var game: Node = session.game
 game.set_physics_process(false)
 game.ring_field.set_physics_process(false)
 game.specials.set_physics_process(false)
 game.scorecraft.set_physics_process(false)
 game.ball.freeze = true
 game.ball.serve_pending = false
 game.ball._teleport_pending = false
 game.auto_launch_time = -1.0
 check(game.scorecraft.team == game.specials.definition.team and game.tuning.base == game.specials.action.profile, "Startup selects shared Type and permanent Team: " + id)
 check(game.score == 0 and game.special_meter == 0 and game.buddies.levels.is_empty() and game.telemetry.run_team_contributions == Session.Telemetry.empty_team_contributions(), "New run resets score, meter, Buddies and Team telemetry: " + id)
 return game

func shows_cell(texture: Texture2D, cell: Vector2i, size: int) -> bool:
 if not texture is AtlasTexture: return false
 var atlas := texture as AtlasTexture
 return atlas.region == Rect2(Vector2(cell * size), Vector2.ONE * size) and Rect2(Vector2.ZERO, atlas.atlas.get_size()).encloses(atlas.region)

func run() -> void:
 session = Session.new()
 session.settings_path = "res://test-results/types-teams-session.cfg"
 session.archive_directory = "res://test-results/types-teams-archives"
 session.sound_enabled = false
 session.run_configuration = Session.Run.RunPlan.Configuration.new([ACT])
 session.run_configuration.single_act_test = true
 session.run_configuration.zone_count = 1
 session.run_configuration.selected_theme_ids = ["green_hill"]
 root.add_child(session)
 var card: Control = session.overlay_root.find_child("RunnerCard", true, false)
 var roster: GridContainer = session.overlay_root.find_child("RunnerRoster", true, false)
 var teams := ["sonic", "dark", "rose", "chaotix", "eggman", "sol_future", "ancients"]
 var types := ["speed", "fly", "power"]
 check(roster.columns == teams.size() and roster.get_child_count() == teams.size() * types.size(), "Full picker has seven Team columns and three Type rows")
 for id: String in CharacterSpecials.CHARACTER_IDS:
  var button: Button = session.overlay_root.find_child(id, true, false)
  button.button_pressed = true
  button.pressed.emit()
  var definition: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
  var cell := Vector2i(teams.find(definition.team.id), types.find(definition.character_type))
  check(button.get_index() == cell.y * teams.size() + cell.x and button.text.is_empty() and shows_cell(button.icon, cell, 96) and shows_cell(card.get_node("Portrait").texture, cell, 384), "Team cell has its own icon and full portrait: " + id)
  check(card.get_node("Details/Team").text == CharacterSpecials.CHARACTERS[id].team_label and button.tooltip_text.contains(CharacterSpecials.CHARACTERS[id].team.passive_description()), "Selection card and tooltip expose current Team: " + id)
  check(card.get_node("Details/Team").get_theme_color("font_color") == roster.get_parent().teams[cell.x].accent,
   "Runner card matches the Team column color for " + id)
 if DisplayServer.get_name() != "headless":
  print("TEAM_UI_DISPLAY | screen=", root.current_screen, " position=", DisplayServer.screen_get_position(root.current_screen))
  for frame in 8: await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://test-results/types-teams-selection.png")
  if "--selection-only" in OS.get_cmdline_user_args(): await finish(); return
 var game := await start_character("sonic")
 if game == null: await finish(); return
 game.buddies.choose("hero_chaos")
 game.scorecraft.award_bonuses = game.buddies.modifiers()
 game._on_mechanic_score(&"enemy", "enemy", 200, game.active_scoring_id)
 check(game.score == 222 and game.telemetry.team_contributions.score == 10 and game.buddy_contributions.hero_chaos == 12, "Real adapter independently applies 200 normal + 10 Team + 12 clean Buddy")
 var before: int = game.score
 var charge: float = game.special_meter
 var receipts: Dictionary = game.telemetry.team_contributions.duplicate(true)
 game.award_virtual_rings(5)
 check(game.score == before and game.special_meter == charge and game.telemetry.team_contributions == receipts, "Virtual Rings never invoke Team scoring or charge")
 game._on_mechanic_score(&"enemy", "neighbor", 200, "act:999")
 check(game.score == before, "Inactive ownership cannot manufacture Team or Buddy points")
 game.special_meter = 47
 check(game._spend_ball(), "A real Ball spend ends the clean bonus")
 game._start_transfer(true)
 check(game.score == before and game.special_meter == 47 and game.scorecraft.chain == 0 and game.scorecraft.team.id == "sonic" and game.telemetry.team_contributions == receipts, "Ball retry retains Team, legitimate contributions, meter and Buddies while clearing combo")
 var until := Time.get_ticks_msec() + 15000
 while is_instance_valid(game.transfer) and Time.get_ticks_msec() < until: await process_frame
 check(not is_instance_valid(game.transfer), "Protected retry arrives at spawn")
 game.ball.freeze = true
 game.ball.serve_pending = false
 game.ball._teleport_pending = false
 game._on_mechanic_score(&"switch_bank", "goal_award", 1000, game.active_scoring_id)
 check(game.score == 1292 and game.exit_unlocked and game.telemetry.team_at_target == 60, "Goal readiness includes Team and Buddy points with separate target snapshots")
 var goal: Node3D = game.active.runtime.goal_ring
 game._observe_authored_motion(goal.center, goal.center)
 check(game.finished and session.state == "results", "Physical Goal completes the run through the results screen")
 var data: Dictionary = JSON.parse_string(session.run_data_json())
 check(data.normal_score == 1200 and data.team_score == 60 and data.buddy_score == 32 and data.total_score == 1292, "Results and exported run reconcile normal, Team and Buddy totals")
 var archive: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(session.archive_result.path))
 check(archive.team.id == "sonic" and archive.acts[0].final_team_score == 60 and archive.acts[0].normal_score == 1200, "Automatic archive preserves Team identity and Act contribution")
 game = await start_character("sage")
 if game == null: await finish(); return
 game.specials.charge(5)
 check(game.special_meter == 6 and game.telemetry.team_contributions.special_charge == 1 and game.telemetry.run_team_contributions.special_charge == 1, "Eggman actual charge signal reaches separate Act and run telemetry")
 game.specials.reset(false, "Drain")
 check(game.special_meter == 6 and game.telemetry.team_contributions.special_charge == 1, "Drain preserves earned charge and Team contribution")
 _check_wish(game)
 _check_ring_rewards(game)
 _check_saved_charge(game)
 game = await start_character("sage")
 if game == null: await finish(); return
 for id in ["shahra", "orange_wisp", "mini_mother_wisp", "tornado_2"]:
  check(game.buddies.choose(id), "Equip for the combined refund " + id)
 game.buddies.begin_act(3, false, 0)
 game.special_meter = 100
 game.buddies.spring_used()
 game.buddies._charge_once("mini_mother_wisp")
 game.buddies.combo_advanced(&"enemy", "e", 4, false)
 var credits := []
 game.specials.meter_replenished.connect(func(amount: float): credits.append(amount))
 check(game.specials.activate() and is_equal_approx(game.special_meter, 94.4), "Shahra and all three saved rewards share one successful spend")
 check(credits.size() == 4 and credits.front() == 50 and is_equal_approx(game.telemetry.team_contributions.special_charge, 7.4), "The flat wish pays first and never earns a Team multiplier")
 game = await start_character("blaze")
 if game == null: await finish(); return
 game._on_mechanic_score(&"enemy", "combo", 200, game.active_scoring_id)
 check(is_equal_approx(game.scorecraft.remaining, 3.6) and is_equal_approx(game.telemetry.team_contributions.combo_window_seconds, 0.6) and game.telemetry.team_contributions.score == 0, "Sol actual combo hook records duration separately from points")
 paused = true
 game.scorecraft.set_physics_process(true)
 game.specials.set_physics_process(true)
 for frame in 6: await physics_frame
 check(is_equal_approx(game.scorecraft.remaining, 3.6), "Pause/draft pause contract freezes extended combo duration")
 game.scorecraft.set_physics_process(false)
 paused = false
 _check_wish(game)
 game.specials.select_character("amy")
 check(game.scorecraft.team.id == "rose" and game.scorecraft.remaining == 0 and game.tuning.base == PhysicsTuning.BALANCED, "Character selection atomically replaces Team and Type and clears combo")
 _check_froggy(game)
 await _act_transitions()
 await finish()

func _check_froggy(game: Node) -> void:
 var spot: Node3D = game.fishing_spot
 var act: RefCounted = game.active
 var theme: RefCounted = game._theme_for_live_decor(act.plan.theme)
 check(theme.theme_id == act.plan.theme and theme == game._theme_for_live_decor(act.plan.theme), "Successive Acts reuse the active Zone's live decoration theme")
 var position := spot.position
 game._on_mechanic_score(&"lane", "unaccompanied", 100, game.active_scoring_id)
 check(is_instance_valid(spot.medium) and spot.visitor == null, "Without Froggy the fishing spot holds a themed Medium decoration")
 check(game.buddies.choose("froggy"), "Equip Froggy on Team Rose")
 game._apply_buddies()
 check(game._theme_for_live_decor(act.plan.theme) == null, "A fishing visitor needs no live decoration theme")
 game._activate_scoring_context(act.document, act.runtime, game.active_scoring_id, game._theme_for_live_decor(act.plan.theme))
 var cameo: Node3D = spot.visitor
 check(spot.medium == null and cameo.visible and cameo.has_node("FishingRod/Line") and spot.position == position, "Big fishes before any lanes score, in the same place as the Medium prop")
 game._on_mechanic_score(&"lane_set", "completed", 100, game.active_scoring_id)
 check(not game.buddy_contributions.has("froggy"), "Set completions are not individual lanes")
 var before: int = game.score
 game._on_mechanic_score(&"lane", "first", 100, game.active_scoring_id)
 check(game.score == before + 135 and game.buddy_contributions.froggy == 20, "Big adds no score to the independent Rose and Froggy bonuses")
 game._on_mechanic_score(&"lane", "second", 100, game.active_scoring_id)
 check(spot.visitor == cameo and game.buddy_contributions.froggy == 40 and not game.player_hud.has_node("BigAndFroggy"), "Lanes pay without retriggering the cameo or obscuring the HUD")
 var seated_scale := cameo.scale.x
 game.specials.select_character("big")
 game._activate_scoring_context(act.document, act.runtime, game.active_scoring_id, game._theme_for_live_decor(act.plan.theme))
 check(spot.visitor.name == "Froggy" and not is_instance_valid(cameo) and spot.position == position, "A playable Big sees Froggy instead of a second Big")
 check(spot.visitor.scale.x < seated_scale and spot.visitor._frog.get_aabb().size.y * spot.visitor.scale.y < 0.30, "Crouched Froggy is under a third of a cell tall and stays smaller than Big")
 check(game.buddies.remove("froggy"), "Remove Froggy")
 var restored: RefCounted = game._theme_for_live_decor(act.plan.theme)
 check(restored != theme and restored.theme_id == act.plan.theme, "Removing Froggy restores the correct Zone after releasing its previous theme")
 game._activate_scoring_context(act.document, act.runtime, game.active_scoring_id, restored)
 check(is_instance_valid(spot.medium) and not spot.visitor.visible and not spot.visitor.is_processing(), "Removing Froggy restores the prop and stops the visitor animation")

func _check_wish(game: Node) -> void:
 var id: String = game.character_id
 var team_before: float = game.telemetry.team_contributions.special_charge
 check(game.buddies.choose("shahra") and game.buddies.begin_act(3, true, 0) == 3, "Wish occupies no Ball on " + id)
 game.special_meter = 99
 check(not game.specials.activate() and game.special_meter == 99 and game.buddies.progress("shahra") == "Wish ready", "Failed use preserves the wish on " + id)
 game.special_meter = 100
 check(game.specials.activate() and game.special_meter == 50 and game.buddies.run_counters.get("charge:shahra") == 50, "First successful Special refunds exactly 50 on " + id)
 check(game.telemetry.team_contributions.special_charge == team_before, "Refund earns no extra Team charge")
 game.specials.reset(false, "Drain")
 game.special_meter = 100
 check(game.specials.activate() and game.special_meter == 0, "No second refund after a drain on " + id)
 game.specials.reset(true, "Next Act")
 game.buddies.begin_act(3, true, 1)
 check(game.special_meter == 0 and not game.buddies.can_acquire("shahra"), "Next Act starts without a wish or inherited refund")
 game.special_meter = 87
 game.specials.refund(50)
 check(game.special_meter == 100, "A refund respects remaining meter capacity")

func _check_ring_rewards(game: Node) -> void:
 check(game.buddies.choose("flicky") and game.buddies.choose("rc_ufo"), "Combine both physical Ring rewards")
 game.special_meter = 0
 for i in 20:
  game.ring_field.last_pickup_source_id = "fixture_%d" % i
  game._on_ring_collected(Vector2.ZERO, "table_smash", 2)
 check(game.buddy_contributions.get("flicky") == 100 and game.scorecraft.last_award.buddy_bonuses.get("flicky") == 25, "Flat Flicky points enter the actual Special receipt once")
 check(is_equal_approx(game.special_meter, 24.0) and is_equal_approx(game.buddies.act_counters.get("charge:rc_ufo", 0.0), 24.0), "RC Spaceship uses base charge with Eggman's 20% bonus")
 game.award_virtual_rings(100)
 game.buddies.cleared_act(true, false, true)
 check(game.buddies.ring_bank == 20 and game.buddies.act_counters.physical_rings == 20 and game.buddies.act_counters.virtual_rings == 9, "Only physical receipts count toward payouts and deposits")

func _check_saved_charge(game: Node) -> void:
 var build: RefCounted = game.buddies
 for id in ["orange_wisp", "mini_mother_wisp", "tornado_2"]:
  check(build.choose(id), "Equip " + id)
 for start in [0, 87, 95, 100]:
  build.begin_act(3, true, 1)
  game.specials.reset(true, "Fixture")
  game.special_meter = start
  var team_before: float = game.telemetry.team_contributions.special_charge
  build.spring_used()
  build.spring_used()
  build._charge_once("mini_mother_wisp")
  build.combo_advanced(&"enemy", "e", 4, false)
  var immediate := minf(44.4, 100.0 - start)
  check(is_equal_approx(game.special_meter, start + immediate), "Three one-time rewards fill only the available meter")
  var saved: Dictionary = build.state().stored_charge
  check(saved.size() == (0 if start == 0 else 3), "Only clipped one-time charge is saved")
  if start > 0:
   var retained_team := 1.0 if start == 87 else 0.0
   check(build.progress("orange_wisp").contains("saved") and is_equal_approx(game.telemetry.team_contributions.special_charge - team_before, retained_team), "Only the retained part of a Team bonus counts before the spend")
   for i in 4: build.physical_ring_collected("again")
   check(build.state().stored_charge == saved, "Recurring RC Spaceship charge never accumulates behind a full meter")
  build.ball_lost(true, true)
  game.specials.reset(false, "Drain")
  game.special_meter = 99
  check(not game.specials.activate() and build.state().stored_charge == saved, "Drains and failed activations preserve storage")
  game.special_meter = 100
  check(game.specials.activate() and is_equal_approx(game.special_meter, 44.4 - immediate), "A successful spend releases only the missing portion")
  check(is_equal_approx(game.telemetry.team_contributions.special_charge - team_before, 7.4), "Eggman contributes once, including partial overflow")
  check(is_equal_approx(build.act_counters["charge:orange_wisp"], 14.4) and is_equal_approx(build.act_counters["charge:mini_mother_wisp"], 12.0) and is_equal_approx(build.act_counters["charge:tornado_2"], 18.0), "All retained charge is attributed to the right Buddy")
  game.specials.reset(false, "Second use")
  game.special_meter = 100
  check(game.specials.activate() and game.special_meter == 0 and build.state().stored_charge.is_empty(), "No double payment")
 build.begin_act(3, true, 1)
 game.special_meter = 100
 build.spring_used()
 build.combo_advanced(&"enemy", "e", 4, false)
 check(build.remove("orange_wisp") and not build.state().stored_charge.has("orange_wisp"), "Unequipping removes unclaimed charge")
 build.cleared_act(true, false, true)
 check(build.state().stored_charge.is_empty(), "Unclaimed charge expires on Act clear")
 build.begin_act(3, true, 2)
 game.specials.reset(false, "Next Zone")
 check(game.specials.activate() and game.special_meter == 0, "No storage crosses Acts or Zones")

func _act_transitions() -> void:
 # Source-built fixtures exercise real drafts without changing production Acts/bakes.
 var paths: Array = []
 for index in 3:
  var path := "res://test-results/types-teams-transition-%d.tres" % index
  var document: Resource = Session.Run.RunPlan.Document.load_document(ACT).document.copy_document()
  check(document.save_document(path) == OK, "Save isolated transition fixture")
  paths.append(path)
 session.run_configuration = Session.Run.RunPlan.Configuration.new(paths)
 session.run_configuration.zone_count = 1
 session.run_configuration.selected_theme_ids = ["green_hill"]
 var game := await start_character("sonic")
 if game == null: return
 for index in 3:
  check(game.active_sequence == index and game.telemetry.team_contributions.score == 0 and game.scorecraft.team.id == "sonic", "Act begins with permanent Team and empty Act ledger")
  var prior_team: int = game.telemetry.run_team_contributions.score
  game._on_mechanic_score(&"switch_bank", "team_goal", game.act_score_target, game.active_scoring_id)
  var expected_team: int = roundi(game.act_score_target * 0.05)
  check(game.telemetry.team_contributions.score == expected_team and game.telemetry.run_team_contributions.score == prior_team + expected_team, "Run Team ledger accumulates exactly one Act contribution")
  var deadline := Time.get_ticks_msec() + 90000
  while index < 2 and not game._next_ready() and Time.get_ticks_msec() < deadline: await process_frame
  check(index == 2 or game._next_ready(), "Next authored Act is ready before Goal contact")
  if index < 2 and not game._next_ready(): return
  var goal: Node3D = game.active.runtime.goal_ring
  game._observe_authored_motion(goal.center, goal.center)
  if index == 2:
   check(game.finished and session.last_summary.team_contributions.score == game.telemetry.run_team_contributions.score, "Final results retain all three Team contributions")
   break
  check(game.drafting and paused and session.state == "draft", "Goal opens the existing mandatory Buddy draft")
  var result: Dictionary = game.results.back()
  check(result.normal_score + result.team_contributions.score + Session.Run.Buddies.total(result.buddy_contributions) == result.score, "Draft receipt reconciles normal + Team + Buddies")
  check(game.choose_buddy(game.buddies.offers()[0].id), "Existing offered Buddy advances the Act")
  var until := Time.get_ticks_msec() + 15000
  while is_instance_valid(game.transfer) and Time.get_ticks_msec() < until: await process_frame
  check(not is_instance_valid(game.transfer) and not game.buddies.levels.is_empty() and game.telemetry.run_team_contributions.score == prior_team + expected_team, "Transfer retains Buddy build and run Team ledger")
  game.ball.freeze = true
  game.ball.serve_pending = false
  game.ball._teleport_pending = false

func finish() -> void:
 await session._close_run("test_finished")
 session.free()
 paused = false
 print("RESULT | Character Team runtime | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
