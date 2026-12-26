extends "res://scripts/endless/endless_game.gd"
## A finite authored playlist on the same streamed playfield and scoring engine.
signal completed(summary: Dictionary)
signal draft_started(act_result: Dictionary, offers: Array[Dictionary])
const Buddies = preload("res://scripts/prototype/buddies.gd")
const RunPlan = preload("res://scripts/prototype/run_plan.gd")
const BALLS_PER_ACT := 3
const SpawnTransfer = preload("res://scripts/prototype/spawn_transfer.gd")
var transfer: Node
var compendium_notice := ""
var _ball_layer := 0
var _ball_mask := 0
var finished := false
var practice_mode := false
var balls_remaining := BALLS_PER_ACT
var starting_balls := BALLS_PER_ACT
var drafting := false
var pending_act: RefCounted
var buddies := Buddies.new()
var buddy_contributions: Dictionary:
 get: return buddies.contributions
var act_buddy_contributions: Dictionary:
 get: return buddies.act_contributions
var elapsed := 0.0
var act_started_at := 0.0
var act_start_ball := 1
var results: Array[Dictionary] = []
var _planned := false
var source_paths: Array = []
var run_plan: Array[Dictionary] = []
var run_configuration: RefCounted
var _physics_tier := 1
var replay_seed: Variant = null

var hint: Label
var player_hud: Control
var score_overlay: Control
var combo_celebration: Control
var _ring_award_position := Vector2.INF
var goal_pending := false
var combo_glow: Node
var fps_label: Label
var fps_update := 0.0
var launch_key_name := "X"
var launch_pad_name := "X"
var telemetry := preload("res://scripts/prototype/run_telemetry.gd").new()

func effective_configuration() -> RefCounted:
 if run_configuration == null: run_configuration = RunPlan.Configuration.new(source_paths if not source_paths.is_empty() else RunPlan.source_paths())
 return run_configuration

func course_snapshot() -> Array:
 var course: Array = []
 for entry: Dictionary in run_plan:
  course.append({"zone": entry.zone + 1, "act": entry.act + 1, "theme": entry.theme,
   "atmosphere": entry.get("atmosphere", {}).duplicate(true), "source": source_paths[entry.id], "target": RunPlan.target(entry.sequence)})
 return course

func _ready() -> void:
 var graphics := preload("res://scripts/rendering_options.gd")
 var config := effective_configuration()
 prepare_whole_zones = not config.single_act_test and not _uses_authoring_builder() and (config.endless or RunPlan.Configuration.Profile.player_run())
 if prepare_whole_zones or (not config.single_act_test and not _uses_authoring_builder() and graphics.quality() == graphics.preset("low")):
  opening_act_count = RunPlan.ACTS_PER_ZONE
 buddies.virtual_rings_awarded.connect(func(amount: int, _id: String): award_virtual_rings(amount))
 buddies.charge_requested.connect(_grant_buddy_charge)
 buddies.stored_charge_released.connect(_release_buddy_charge)
 scorecraft_config = scorecraft_config.duplicate()
 scorecraft_config.multiplier_cap = 4
 scorecraft_config.tiered_decay = true
 super._ready()
 if not last_source_error.is_empty(): return
 apply_run_physics()
 scorecraft.combo_changed.connect(func(_chain: int, tier: int):
  if config.physics.scale_with_combo and tier != _physics_tier: apply_run_physics())
 scorecraft.combo_advanced.connect(func(kind: StringName, id: String, tier: int, began: bool): telemetry.combo_advanced(kind, id, tier, began, elapsed))
 scorecraft.combo_advanced.connect(buddies.combo_advanced.bind(scorecraft))
 scorecraft.resolve_buddy_award = _resolve_buddy_award
 scorecraft.combo_supported.connect(telemetry.combo_supported)
 scorecraft.combo_ended.connect(func(reason: String, chain: int, tier: int): telemetry.combo_ended(reason, chain, tier, elapsed))
 scorecraft.team_combo_window_assigned.connect(telemetry.record_team_combo_window)
 specials.team_charge_added.connect(telemetry.record_team_charge)
 specials.special_activated.connect(func(_id: String): telemetry.action_used(specials.definition.character_type))
 specials.special_activated.connect(func(_id: String): buddies.special_used())
 specials.area_completed.connect(telemetry.area_completed)
 specials.homing_started.connect(func(target: Node2D, _direction: Vector2):
  telemetry.speed_started(ball.position.distance_to(target.global_position), specials.action.target_range))
 specials.homing_ended.connect(telemetry.speed_ended)
 specials.special_hit.connect(func(target: Node2D, _multiplier: int): telemetry.speed_hit("enemy" if target.has_meta("enemy_id") else "bumper"))
 specials.flight_started.connect(telemetry.flight_started)
 specials.flight_lift_applied.connect(telemetry.flight_lift_applied)
 specials.area_target_activated.connect(func(_source: String, target: Node2D, _multiplier: int): telemetry.area_target_activated("enemy" if target.has_meta("enemy_id") else "bumper"))
 combo_glow = preload("res://scripts/prototype/combo_glow.gd").new()
 combo_glow.game = self
 add_child(combo_glow)

func _add_scoring_hardware(runtime: Dictionary, document: Resource, offset: Vector2, visual_parent: Node3D, _owner_id: String) -> void:
 var goal := preload("res://scripts/prototype/goal_ring.gd").new()
 visual_parent.add_child(goal)
 goal.configure(document, offset)
 runtime["goal_ring"] = goal
 runtime.root.tree_exiting.connect(goal.queue_free)
 var warning := preload("res://scripts/prototype/exit_warning.gd").new()
 visual_parent.add_child(warning)
 warning.configure(document, offset)
 runtime["exit_warning"] = warning
 runtime.root.tree_exiting.connect(warning.queue_free)

func _sync_resident() -> void:
 super._sync_resident()
 if is_instance_valid(combo_glow): combo_glow.rebuild()
 if is_instance_valid(score_overlay):
  for label: Node in presentation.find_children("*", "Label3D", true, false):
   if not character.is_ancestor_of(label): score_overlay.track_label(label)

static func configure_play_camera(table: TablePresentation) -> void:
 table.camera_settings.screen_target_y = 0.55
 table.set_camera_value("zoom", 1.3)

func _build_presentation() -> void:
 super._build_presentation()
 configure_play_camera(presentation)
 var meter := preload("res://scripts/prototype/combo_meter.gd").new()
 meter.game = self
 character.marker.add_child(meter)

func _source_paths() -> Array:
 if source_paths.is_empty(): source_paths = effective_configuration().selected_act_paths.duplicate()
 return source_paths

func _default_run_seed() -> int:
 return randi() if replay_seed == null else int(replay_seed)

func _pool_error(documents: Array) -> String:
 var error: String = effective_configuration().validation_error()
 return error if not error.is_empty() else RunPlan.pool_error(documents, effective_configuration().single_act_test)

func _uses_authoring_builder() -> bool:
 if effective_configuration().single_act_test:
  return not effective_configuration().single_act_use_bakes
 return super._uses_authoring_builder()

func _next_planned_zone(documents: Array) -> Array[Dictionary]:
 var config := effective_configuration()
 if config.endless:
  # Stream one more Zone on demand. The same run owns score, Balls and Buddies.
  planner.act_rotation = true
  var zone: Array[Dictionary] = planner.next_zone(documents, config.selected_theme_ids, config.atmosphere_overrides, true)
  run_plan.append_array(zone)
  return zone
 if _planned: return []
 _planned = true
 run_plan = RunPlan.build(documents, run_seed, config)
 return run_plan.duplicate(true)

func _stream_limit() -> int:
 if not started: return super._stream_limit()
 if finished: return active_sequence
 if opening_act_count == RunPlan.ACTS_PER_ZONE:
  # Stage one incoming Act per current Act, starting with the next theme
  # during Act 1. Neither a draft nor a Goal unlock advances the window.
  return active_sequence + RunPlan.ACTS_PER_ZONE
 # The two-Act opener can fill both Zones, but never start a third theme.
 var next_zone_end := (active_sequence / RunPlan.ACTS_PER_ZONE + 2) * RunPlan.ACTS_PER_ZONE - 1
 return mini(super._stream_limit(), next_zone_end)

func _next_ready() -> bool:
 # Scored Endless needs only the destination Act and its backdrop. Later
 # Acts keep streaming independently while the player drafts and plays.
 if not prepare_whole_zones or effective_configuration().endless: return super._next_ready()
 # Numbered player courses still wait for the full Zone at a boundary.
 if _has_next_act() and (active_sequence + 1) % RunPlan.ACTS_PER_ZONE == 0:
  if resident.is_empty() or resident[-1].plan.sequence < active_sequence + RunPlan.ACTS_PER_ZONE: return false
 return super._next_ready()

func _loading_message() -> String:
 if not prepare_whole_zones or not library_ready or not library.error.is_empty(): return super._loading_message()
 var index := active_sequence + 1 if started else 0
 if not resident.is_empty() and (not started or not effective_configuration().endless):
  index = mini(int(resident[-1].plan.sequence) + 1, index + RunPlan.ACTS_PER_ZONE - 1)
 var entry: Dictionary = run_plan[index]
 var title: String = Plan.Registry.NAMES[Plan.Registry.IDS.find(entry.theme)]
 return "ZONE %d   ·   %s\nLoading Act %d / %d   ·   %s" % [entry.zone + 1, title, entry.act + 1, RunPlan.ACTS_PER_ZONE, str(source_paths[entry.id]).get_file().get_basename()]

func _has_next_act() -> bool:
 return effective_configuration().endless or active_sequence + 1 < run_plan.size()

func _score_target_for(_document: Resource, owner_id: String) -> int:
 return RunPlan.target(owner_id.get_slice(":", 1).to_int())

func act_title(act: RefCounted) -> String:
 return str(source_paths[act.plan.id]).get_file().get_basename()

func progress_text() -> String:
 if effective_configuration().single_act_test: return "ACT TEST · %s · %s" % [act_title(active), library.themes[active.plan.theme].display_name.to_upper()]
 if effective_configuration().endless: return "ZONE %d · %s · ACT %d / %d" % [active.plan.zone + 1, library.themes[active.plan.theme].display_name.to_upper(), active.plan.act + 1, RunPlan.ACTS_PER_ZONE]
 return "ZONE %d / %d · %s · ACT %d / %d" % [active.plan.zone + 1, effective_configuration().zone_count, library.themes[active.plan.theme].display_name.to_upper(), active.plan.act + 1, RunPlan.ACTS_PER_ZONE]

func act_score_text() -> String:
 return super.act_score_text().replace("EXIT OPEN", "GOAL READY")

func _physics_process(delta: float) -> void:
 if closing or finished or not started or get_tree().paused or is_instance_valid(transfer):
  telemetry.ball_speed.observe(0.0, 0.0, false)
  return
 if not ball.serve_pending: elapsed += delta
 var ordinary_motion := not ball.serve_pending and not ball._teleport_pending and not ball.freeze and not loading_act and respawn_time < 0.0
 telemetry.observe_motion(delta, ball.linear_velocity.length(), ordinary_motion and not ball.on_ramp and specials.homing_remaining <= 0.0 and specials.smash_remaining <= 0.0,
  specials.flight_remaining if ordinary_motion else 0.0)
 super._physics_process(delta)

func _foreground_safety_hold() -> bool:
 return super._foreground_safety_hold() or drafting or pending_act != null or is_instance_valid(transfer)

func _activate(act: RefCounted, initial := false) -> void:
 if finished or drafting or (not initial and active == act): return
 if not initial:
  if active.runtime.has("goal_backstop"): active.runtime.goal_backstop.open_backstop()
  hub.cancel_loop(active.runtime.mechanics, act.spawn())
  _record_act(true)
  pending_act = act
  drafting = true
  controls.input_blocked = true
  hud.hide()
  get_tree().paused = true
  draft_started.emit(results.back().duplicate(true), buddies.draft_cards(draft_targets()))
  return
 _begin_act(act, initial)

func _begin_act(act: RefCounted, initial: bool) -> void:
 super._activate(act, initial)
 player_hud.show_location(act_title(act), library.themes[act.plan.theme].display_name, act.plan.get("atmosphere", {}).get("name", "Default"))
 if act.document.exit_width > 0 and not act.runtime.has("goal_backstop"):
  var backstop := ScoreExit.new()
  act.runtime.root.add_child(backstop)
  backstop.configure_backstop(act.document, act.plan.offset, presentation)
  act.runtime["goal_backstop"] = backstop
 active.runtime.exit_warning.visible = not initial
 buddies.run_seed = run_seed
 starting_balls = buddies.begin_act(BALLS_PER_ACT, practice_mode, int(act.plan.zone))
 balls_remaining = starting_balls
 _apply_buddies()
 act_started_at = elapsed
 telemetry.begin_act(elapsed, act.document, character_id, run_configuration.physics)
 if exit_unlocked: telemetry.target_ready(elapsed, act_score, 0)
 act_start_ball = ball_number
 active.runtime.goal_ring.set_unlocked(exit_unlocked)
 if not initial: status_message = "ACT %d · NEW SCORE TARGET %d" % [active_sequence + 1, act_score_target]

func draft_targets() -> Dictionary:
 var endless: bool = effective_configuration().endless
 var scheduled := []
 for index in range(active_sequence + 1, run_plan.size()):
  scheduled.append(library.documents[run_plan[index].id])
 var upcoming: Resource = pending_act.document if pending_act != null else null
 if upcoming == null and not scheduled.is_empty(): upcoming = scheduled.front()
 var remaining: Array = library.documents if endless else scheduled
 return Buddies.Course.targets(remaining, practice_mode, specials.definition.character_type, endless, scorecraft.config.rings_per_link, upcoming, scheduled)

func _froggy_equipped() -> bool:
 return buddies.levels.has("froggy")

func apply_run_physics() -> void:
 _physics_tier = scorecraft.multiplier
 tuning.set_temporary("run_physics", RunPlan.Configuration.Physics.modifier(run_configuration.physics, _physics_tier))
 telemetry.record_physics_settings(elapsed, run_configuration.physics)

func _apply_buddies() -> void:
 scorecraft.award_bonuses = buddies.modifiers()
 tuning.set_temporary("run_buddies", buddies.physics_modifier())

func remove_buddy(id: String) -> bool:
 if not drafting or pending_act == null or finished or closing: return false
 if not buddies.remove(id): return false
 _apply_buddies()
 return true

func reroll_buddies() -> bool:
 if not drafting or pending_act == null or finished or closing: return false
 return buddies.reroll()

func choose_buddy(id: String, selection := "") -> bool:
 if not drafting or finished or closing or pending_act == null: return false
 if id.is_empty():
  if not buddies.continue_without_pick(): return false
 elif not buddies.choose(id, selection): return false
 _begin_act(pending_act, false)
 pending_act = null
 drafting = false
 hud.show()
 get_tree().paused = false
 _start_transfer(false)
 return true

func _start_transfer(drained: bool) -> void:
 _detach_launch_tube()
 var tube := _active_launch_tube()
 if tube != null: ball.serve_position = tube.dock_position()
 if is_instance_valid(ball.mechanics): ball.mechanics.reset_for_retry()
 controls.input_blocked = true
 ring_field.scoring_enabled = false
 for act: RefCounted in resident: act.runtime.mechanics.scoring_active = false
 respawn_time = -1.0
 auto_launch_time = -1.0
 specials.reset(false, "Checkpoint transfer")
 scorecraft.reset("Checkpoint transfer", true)
 presentation.clear_ring_pickups()
 ball.teleport_to(ball.position, Vector2.ZERO, true)
 ball.linear_velocity = Vector2.ZERO
 ball.angular_velocity = 0.0
 ball.freeze = true
 _ball_layer = ball.collision_layer
 _ball_mask = ball.collision_mask
 ball.collision_layer = 0
 ball.collision_mask = 0
 transfer = SpawnTransfer.new()
 add_child(transfer)
 transfer.arrived.connect(_transfer_arrived)
 transfer.begin(self, ball.serve_position, drained)

func _transfer_arrived() -> void:
 transfer = null
 compendium_notice = ""
 if closing or finished: return
 ball.teleport_to(ball.serve_position, Vector2.ZERO, true)
 previous_goal_position = ball.serve_position
 _goal_motion_ready = false
 ring_field.previous_ball_position = ball.serve_position
 ball.collision_layer = _ball_layer
 ball.collision_mask = _ball_mask
 ball.freeze = false
 ring_field.scoring_enabled = true
 active.runtime.mechanics.scoring_active = true
 controls.input_blocked = false
 if not _dock_launch_tube(): auto_launch_time = 0.35

func _act_result(cleared: bool) -> Dictionary:
 var row := {"act": active_sequence + 1, "zone": active.plan.zone + 1, "zone_act": active.plan.act + 1, "theme": active.plan.theme, "source": source_paths[active.plan.id], "title": act_title(active), "cleared": cleared, "score": act_score, "target": act_score_target, "seconds": elapsed - act_started_at, "drains": ball_number - act_start_ball, "categories": act_score_breakdown.duplicate(), "buddy_contributions": act_buddy_contributions.duplicate(), "buddies": buddies.levels.duplicate(), "buddy_state": buddies.state(), "normal_score": act_score - Buddies.total(act_buddy_contributions)}
 row["authored_difficulty"] = active.document.authored_difficulty
 row["authored_difficulty_label"] = active.document.difficulty_label()
 row["act_fingerprint"] = active.document.fingerprint()
 row["character"] = character_id
 row["character_type"] = specials.definition.character_type
 row["team"] = telemetry.team_definition.duplicate(true)
 row["team_contributions"] = telemetry.team_contributions.duplicate(true)
 row.normal_score -= int(telemetry.team_contributions.score)
 row["design_thesis"] = active.document.design_thesis
 row["telemetry"] = telemetry.finish_act(row, elapsed)
 return row

func _record_act(cleared: bool) -> void:
 if cleared: buddies.cleared_act(ball_number == act_start_ball, not practice_mode, _has_next_act())
 results.append(_act_result(cleared))

func _observe_authored_motion(start: Vector2, finish: Vector2) -> void:
 if finished or drafting or goal_pending or is_instance_valid(transfer) or not exit_unlocked: return
 if not active.runtime.goal_ring.crossed(start, finish, ball.radius): return
 combo_celebration.reset_combo()
 telemetry.goal_touched(elapsed)
 if _has_next_act():
  if not _next_ready():
   goal_pending = true
   ball.freeze = true
   controls.input_blocked = true
   _wait_for_next()
   if prepare_whole_zones:
    loading_label.text = _loading_message()
    loading_panel.show()
   return
  _draft_next_act()
  return
 _finish_run(true)

func _draft_next_act() -> void:
 for act: RefCounted in resident:
  if act.plan.sequence == active_sequence + 1:
   _activate(act)
   return

func _finish_run(won: bool) -> void:
 if finished: return
 _record_act(won)
 finished = true
 respawn_time = -1.0
 auto_launch_time = -1.0
 ring_field.scoring_enabled = false
 for act: RefCounted in resident: act.runtime.mechanics.scoring_active = false
 specials.reset(false, "Run ended")
 scorecraft.reset("Run ended")
 ball.freeze = true
 controls.input_blocked = true
 get_tree().paused = true
 completed.emit(run_summary(won, "completed" if won else "out_of_balls"))

func run_summary(won := false, reason := "returned_to_menu") -> Dictionary:
 # Snapshot a partial Act without changing the recorder or gameplay lifecycle.
 var rows: Array[Dictionary] = results.duplicate(true)
 if not finished and started and active != null and (rows.is_empty() or int(rows.back().act) != active_sequence + 1):
  rows.append(_act_result(false))
 return {"run_configuration": effective_configuration().snapshot(), "configuration_fingerprint": effective_configuration().fingerprint(), "course": course_snapshot(), "won": won, "completed": won, "termination_reason": reason, "started": started, "practice": practice_mode, "seed": run_seed, "score": score, "normal_score": score - Buddies.total(buddy_contributions) - int(telemetry.run_team_contributions.score), "buddy_contributions": buddy_contributions.duplicate(), "buddies": buddies.levels.duplicate(), "buddy_state": buddies.state(), "buddy_drafts": buddies.draft_history.duplicate(true), "team": specials.definition.team.snapshot(), "team_contributions": telemetry.run_team_contributions.duplicate(true), "seconds": elapsed, "drains": ball_number - 1, "character": character_id, "acts": rows}

func _on_ball_drained() -> void:
 if finished or closing or drafting or is_instance_valid(transfer) or respawn_time >= 0.0: return
 super._on_ball_drained()
 ball.linear_velocity = Vector2.ZERO
 ball.angular_velocity = 0.0
 ball.freeze = true
 if _spend_ball(): _start_transfer(true)

func _spend_ball() -> bool:
 if buddies.ball_lost(not exit_unlocked, practice_mode):
  status_message = "JADE WISP · Ball refunded"
  return true
 if practice_mode: return true
 balls_remaining -= 1
 if balls_remaining > 0: return true
 if buddies.rescue():
  balls_remaining = 1
  var rescuer: String = buddies.rescues_used.keys().back()
  status_message = Buddies.CATALOG[rescuer].name.to_upper() + " RESCUE · Emergency Ball"
  return true
 _finish_run(false)
 return false

func _on_retry_requested() -> void:
 if not started or finished or closing or drafting or is_instance_valid(transfer) or get_tree().paused: return
 if ball.serve_pending or ball._teleport_pending or respawn_time >= 0.0: return
 ball_number += 1
 if _spend_ball(): _start_transfer(true)

func _grant_buddy_charge(amount: float, id: String) -> void:
 var before := special_meter
 var excess := {}
 if Buddies.CATALOG[id].effects[0].id == "special_refund": specials.refund(amount)
 else: excess = specials.charge(amount)
 buddies.record_charge(id, special_meter - before, excess)

func _release_buddy_charge(normal: float, team_bonus: float, id: String) -> void:
 var before := special_meter
 specials.apply_charge(normal, team_bonus)
 buddies.record_charge(id, special_meter - before)

func _resolve_buddy_award(details: Dictionary, built: bool) -> void:
 if finished or closing or drafting or is_instance_valid(transfer): return
 # Only a physical claim enters this callback with a Ring award. Attach Flicky's
 # points to that receipt before the score and telemetry ledgers consume it.
 if details.kind == "ring" and _ring_award_position != Vector2.INF:
  buddies.physical_ring_collected(details.object_id, details.buddy_bonuses)
 if buddies.levels.is_empty(): return
 var source_type := ""
 if details.kind in ["switch", "switch_bank"]:
  # Both drop targets and ordinary switches publish switch awards. Use the actual
  # active mechanism, never an ID spelling or the displayed score category.
  var key := str(details.object_id).trim_prefix(active_scoring_id + ":")
  source_type = active.runtime.mechanics.by_id.get(key, {}).get("type", "")
 buddies.resolve_award(details, built, scorecraft.award_bonuses, source_type, not practice_mode and balls_remaining == 1)

func _on_ring_feature_completed(kind: StringName, object_id: String, bonus: int) -> void:
 if not _accept_scoring() or not object_id.begins_with(active_scoring_id + ":"): return
 super._on_ring_feature_completed(kind, object_id, bonus)
 if kind == &"ring_rack": buddies.rack_cleared(object_id)

func _on_score_awarded(details: Dictionary) -> void:
 if finished or closing or drafting or is_instance_valid(transfer): return
 super._on_score_awarded(details)
 telemetry.record_score(details)
 active.runtime.goal_ring.set_unlocked(exit_unlocked)
 if is_instance_valid(score_overlay): score_overlay.add_award(details, _award_position(details))
 status_message = status_message.replace("EXIT OPEN", "GOAL READY")
 buddies.record_score(details)

 if exit_unlocked:
  telemetry.target_ready(elapsed, act_score, Buddies.total(act_buddy_contributions))

func _wire_scoring_runtime(runtime: Dictionary, owner_id: String) -> void:
 super._wire_scoring_runtime(runtime, owner_id)
 runtime.mechanics.drop_target_event.connect(_on_drop_target_event.bind(owner_id))

func _on_drop_target_event(bank_id: String, target_id: String, phase: StringName, targets: int, owner_id: String) -> void:
 if _accept_scoring(owner_id): telemetry.drop_target_event(bank_id, target_id, phase, targets)

func _on_traversal_event(kind: StringName, object_id: String, phase: StringName, owner_id: String = "") -> void:
 super._on_traversal_event(kind, object_id, phase, owner_id)
 if _accept_scoring(owner_id):
  if kind == &"elevated_rail" and phase == &"completed": buddies.rail_completed(scorecraft)
  if kind == &"spring" and phase == &"used" and active.runtime.mechanics.by_id.get(object_id, {}).get("type") == "spring":
   buddies.spring_used()
 if phase == &"used" and kind == &"teleporter" and _accept_scoring(owner_id): telemetry.teleporter_used(object_id)
 # Slingshots retain Spring's existing combo contract; only the passive counter differs.
 if phase == &"used" and kind == &"spring" and _accept_scoring(owner_id) and telemetry.slingshots.get("by_object", {}).has(object_id):
  telemetry.slingshot_activated(object_id)

func _award_position(details: Dictionary) -> Vector2:
 if _ring_award_position.is_finite(): return _ring_award_position
 var target_id := int(details.get("target_id", 0))
 if target_id != 0 and is_instance_id_valid(target_id):
  var target := instance_from_id(target_id) as Node2D
  if target != null: return target.global_position
 if active != null:
  var object_id := str(details.get("object_id", "")).trim_prefix(active_scoring_id + ":").get_slice(":lane:", 0)
  var item: Dictionary = active.runtime.mechanics.by_id.get(object_id, {})
  if details.kind == &"loop" and item.get("type") == "sonic_loop":
   var end := ActGameplayObjects.LoopPath.sample(item, ActGameplayObjects.LoopPath.LENGTH * float(item.properties.scale))
   return Vector2(end.x, end.z)
  if item.has("position"): return item.position
 return ball.position

func _accept_scoring(owner_id: String = "") -> bool:
 return not finished and not closing and not drafting and not is_instance_valid(transfer) and super._accept_scoring(owner_id)

func scoring_target_eligible(body: Node2D) -> bool:
 return not finished and not closing and not drafting and not is_instance_valid(transfer) and super.scoring_target_eligible(body)

func _on_ring_collected(where: Vector2, source: String = "", multiplier: int = 1) -> void:
 if _accept_scoring():
  _ring_award_position = where
  super._on_ring_collected(where, source, multiplier)
  _ring_award_position = Vector2.INF

func _on_enemy_destroyed(enemy_type: StringName, object_id: String, points: int, source: StringName, owner_id: String = "") -> void:
 if not _accept_scoring(owner_id): return
 super._on_enemy_destroyed(enemy_type, object_id, points, source, owner_id)
 telemetry.enemy_event(enemy_type, "destructions")
 buddies.enemy_destroyed(enemy_type, object_id, source)

func _on_enemy_respawned(enemy_type: StringName, _object_id: String, owner_id: String = "") -> void:
 if _accept_scoring(owner_id): telemetry.enemy_event(enemy_type, "respawns")

func toggle_tour() -> void:
 pass # A camera tour cannot advance a player run.

func jump_tour_boundary() -> void:
 pass

func _unhandled_key_input(event: InputEvent) -> void:
 if not finished and not drafting and _cycle_play_camera(event): return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
  diagnostics.visible = not diagnostics.visible
  fps_label.visible = diagnostics.visible

func reset_ball(relaunch := false) -> void:
 if not finished and not closing and not drafting and not is_instance_valid(transfer): super.reset_ball(relaunch)

func launch_ball() -> void:
 if not finished and not closing and not drafting and not loading_boundary and not is_instance_valid(transfer): super.launch_ball()

func toggle_pause() -> void:
 if not finished and not closing and not drafting and not loading_boundary: super.toggle_pause()

func prepare_to_close() -> void:
 if is_instance_valid(combo_celebration): combo_celebration.reset_combo()
 if is_instance_valid(tuning): tuning.clear_temporary("run_buddies")
 if is_instance_valid(transfer):
  transfer.set_process(false)
  transfer.queue_free()
  transfer = null
 await super.prepare_to_close()

func _update_hud(delta: float) -> void:
 fps_update -= delta
 if is_instance_valid(fps_label) and fps_label.visible and fps_update <= 0.0:
  fps_label.text = "%d FPS" % Engine.get_frames_per_second()
  fps_update = 0.25
 if not started or closing: return
 if goal_pending and _next_ready():
  goal_pending = false
  _draft_next_act()
 var state: Array = [character_id, rings_collected, practice_mode, balls_remaining, active_sequence, run_plan.size(), score, act_score, act_score_target, exit_unlocked, int(special_meter)]
 if state != _hud_detail_state:
  _hud_detail_state = state
  heading.text = "%03d" % rings_collected
  player_hud.score.text = str(score)
  var position_text := "ZONE %d · ACT %d" % [active.plan.zone + 1, active.plan.act + 1] if effective_configuration().endless else "ACT %d / %d" % [active_sequence + 1, run_plan.size()]
  detail.text = "%s    %s" % [position_text, "GOAL READY" if exit_unlocked else "TARGET  %d / %d" % [act_score, act_score_target]]
  var target_fraction := 1.0 if exit_unlocked else clampf(float(act_score) / maxi(1, act_score_target), 0.0, 1.0)
  player_hud.update_values(character_id, "∞" if practice_mode else str(balls_remaining), special_meter, target_fraction)
 var prompt := _hud_prompt()
 if prompt != hint.text:
  hint.text = prompt
  hint.visible = not prompt.is_empty()
  hint.reset_size()

func _hud_prompt() -> String:
 if loading_boundary: return "Preparing the next Act…"
 if respawn_time >= 0.0: return "BALL LOST · Retrying…"
 if is_instance_valid(transfer):
  if transfer.drain: return "Returning to spawn…"
  return "Next Act…" if compendium_notice.is_empty() else compendium_notice
 if not is_instance_valid(ball.launch_tube) or not ball.launch_tube.contained: return ""
 var binding := launch_key_name
 if not launch_pad_name.is_empty() and launch_pad_name != launch_key_name:
  binding += " / Xbox " + launch_pad_name
 return ball.launch_tube.feedback.replace("Hold Launch", "Hold " + binding).replace("Release Launch", "Release " + binding)

func _build_hud() -> void:
 hud = CanvasLayer.new()
 hud.layer = 20
 add_child(hud)
 score_overlay = preload("res://scripts/prototype/score_overlay.gd").new()
 score_overlay.game = self
 hud.add_child(score_overlay)
 combo_celebration = preload("res://scripts/prototype/combo_celebration.gd").new()
 hud.add_child(combo_celebration)
 combo_celebration.character_pose = character_pose
 # A rejected Act pool still builds the loading/error screen before gameplay exists.
 if is_instance_valid(scorecraft):
  set_celebration_retro("--combo-cut-in-retro" in OS.get_cmdline_user_args())
  scorecraft.builder_hit_resolved.connect(_on_builder_hit)
  scorecraft.combo_ended.connect(func(_reason: String, _chain: int, _tier: int): combo_celebration.reset_combo())
 fps_label = Label.new()
 fps_label.name = "FPSCounter"
 fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 fps_label.add_theme_font_size_override("font_size", 16)
 fps_label.add_theme_color_override("font_shadow_color", Color.BLACK)
 fps_label.add_theme_constant_override("shadow_offset_x", 1)
 fps_label.add_theme_constant_override("shadow_offset_y", 1)
 fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 hud.add_child(fps_label)
 fps_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 fps_label.offset_left = -120
 fps_label.offset_right = -18
 fps_label.offset_top = 78
 fps_label.offset_bottom = 102
 fps_label.hide()
 player_hud = preload("res://scripts/prototype/arcade_hud.gd").new()
 hud.add_child(player_hud)
 heading = player_hud.rings
 detail = player_hud.progress
 hint = player_hud.message
 var pause_button := preload("res://scripts/prototype/menu_style.gd").PauseButton.new()
 pause_button.name = "Pause"
 pause_button.show_buddies = not effective_configuration().single_act_test
 pause_button.accessibility_name = "Pause and view Buddies" if pause_button.show_buddies else "Pause"
 pause_button.focus_mode = Control.FOCUS_NONE
 pause_button.pressed.connect(toggle_pause)
 hud.add_child(pause_button)
 pause_button.tooltip_text = pause_button.accessibility_name
 pause_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 pause_button.offset_left = -84 if pause_button.show_buddies else -70
 pause_button.offset_right = -18
 pause_button.offset_top = 22
 pause_button.offset_bottom = 74
 diagnostics = Label.new()
 diagnostics.hide()
 diagnostics.position = Vector2(30, 140)
 hud.add_child(diagnostics)
 _add_loading_screen()

func _on_builder_hit(hits: int, points: int) -> void:
 if started and not goal_pending and not get_tree().paused and _accept_scoring():
  combo_celebration.consider(character_id, hits, points)

func set_celebration_retro(enabled: bool) -> void:
 var host: Node = _composite_view if enabled else hud
 if combo_celebration.get_parent() != host:
  combo_celebration.reparent(host, false)
