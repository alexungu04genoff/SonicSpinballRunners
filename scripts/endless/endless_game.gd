extends "res://scripts/game.gd"
## Endless is a playfield source for the existing engine, not a second physics loop.
const Plan = preload("res://scripts/endless/endless_plan.gd")
const Library = preload("res://scripts/endless/template_library.gd")
const Backdrop = preload("res://scripts/endless/zone_backdrop.gd")
const Act = preload("res://scripts/endless/streamed_act.gd")
const StreamPresentation = preload("res://scripts/endless/endless_presentation.gd")
const Hub = preload("res://scripts/endless/mechanics_hub.gd")
const Character = preload("res://experiments/visual_lab/sonic_presenter.gd")
const RunnerCutaway = preload("res://scripts/rendering/runner_cutaway.gd")
const RetroFilter = preload("res://scripts/retro/retro_filter.gd")
const NativeSSAO = preload("res://scripts/atmosphere/native_ssao.gd")
const AtmosphereFields = preload("res://scripts/atmosphere/fields.gd")
const RetroControls = preload("res://scripts/retro/retro_controls.gd")
signal play_camera_changed(preset: int)
const PLAY_CAMERAS: Array[int] = [
 TablePresentation.CameraPreset.DRAMATIC_PINBALL,
 TablePresentation.CameraPreset.WIDE_PINBALL,
 TablePresentation.CameraPreset.REAL_PINBALL,
 TablePresentation.CameraPreset.TOP_DOWN,
]
var initial_play_camera := TablePresentation.CameraPreset.DRAMATIC_PINBALL
var terrain_shadows := preload("res://scripts/rendering/terrain_shadows.gd").new()
var retro_filter: RetroFilter
var session_crt: RetroFilter.CRTLayer
var retro_controls: CanvasLayer
var _composite_view: SubViewport
var sound_effects_enabled := false
var run_seed := 18
var act_rotation := "--act-rotation" in OS.get_cmdline_user_args()
var _opening_document: Resource
var planner: RefCounted
var library: Node
var _live_decor_theme: RefCounted
var hub: Node
var resident: Array = []
var pending: Array[Dictionary] = []
var building: RefCounted
var backgrounds := {}
var atmosphere_light_defaults := {}
var _last_atmosphere_blend := Vector3(-1, -1, -1)
var _foreground_ssao := Vector3(-1.0, -1.0, -1.0)
var retire_nodes: Array[Node] = []
var active: RefCounted
var character: Node3D
var character_pose: Node3D
var runner_cutaway: RunnerCutaway
var active_sequence := 0
var opening_act_count := 2
var prepare_whole_zones := false
var next_zone_to_plan := 0
var library_ready := false
var started := false
var loading_boundary := false
var touring := false
var tour_speed := 100.0
var build_budget_usec := 1500
var last_build_ms := 0.0
var max_build_ms := 0.0
var max_frame_ms := 0.0
var _frame_sample_count := 0
var _last_frame_usec := 0
var _background_zone := -1
var background_blend := 0.0
var _foreground_container: SubViewportContainer
var _retire_roots: Array[Node] = []
var hud: CanvasLayer
var heading: Label
var detail: Label
var diagnostics: Label
var loading_panel: ColorRect
var loading_label: Label
var tour_button: Button
var _startup_message := "Preparing the course…"
var closing := false
var foreground_contribution_enabled := not "--foreground-contribution=legacy" in OS.get_cmdline_user_args()
var foreground_contributing := 0
var foreground_update_usec := 0
var _diagnostics_update := 0.0
var _hud_detail_state: Array = []
var _ring_visual_owner_ids := PackedInt64Array()
var _sampled_diagnostic_logging := "--grounding-lab" in OS.get_cmdline_user_args() and not "--grounding-verbose" in OS.get_cmdline_user_args()

func _source_paths() -> Array:
 return Plan.ROTATION_PATHS if act_rotation else Plan.PATHS

func _score_target_for(document: Resource, owner_id: String) -> int:
 # Authored Prototype targets must not put score barriers across Endless seams.
 return 0 if act_rotation else super._score_target_for(document, owner_id)

func _next_planned_zone(documents: Array) -> Array[Dictionary]:
 return planner.next_zone(documents)

func _has_next_act() -> bool:
 return true

func _default_run_seed() -> int:
 return 18

func _pool_error(documents: Array) -> String:
 return Plan.pool_error(documents)

func _uses_authoring_builder() -> bool:
 return "--no-bakes" in OS.get_cmdline_user_args()

func _stream_limit() -> int:
 return active_sequence + 5 if started else opening_act_count - 1

func _ready() -> void:
 if get_parent() == get_tree().root: preload("res://scripts/rendering/play_window.gd").fit_to_display(get_window())
 process_mode = Node.PROCESS_MODE_ALWAYS
 preload("res://scripts/rendering_options.gd").install_profile_controls(self)
 add_child(terrain_shadows)
 # Runs after camera/animation/light updates, including paused overview input.
 RenderingServer.frame_pre_draw.connect(_update_foreground_contribution)
 run_seed = _default_run_seed()
 for argument: String in OS.get_cmdline_user_args():
  if argument.begins_with("--seed="): run_seed = int(argument.trim_prefix("--seed="))
 var documents: Array = []
 for path: String in _source_paths():
  var loaded := ActDocument.load_document(path)
  if loaded.document == null:
   _build_hud()
   _startup_error(loaded.error)
   return
  documents.append(loaded.document)
 var pool_error := _pool_error(documents)
 if not pool_error.is_empty():
  _build_hud()
  _startup_error(pool_error)
  return
 planner = Plan.new(run_seed, act_rotation)
 if act_rotation:
  print("ENDLESS_ROTATION | Acts=%d | themes=%d | seed=%d" % [documents.size(), Plan.Registry.IDS.size(), run_seed])
 pending.assign(_next_planned_zone(documents))
 opening_act_count = mini(opening_act_count, pending.size())
 next_zone_to_plan = 1
 authored_act_path = _source_paths()[pending[0].id]
 _opening_document = documents[pending[0].id]
 super._ready()
 if playfield == null: return
 world.process_mode = Node.PROCESS_MODE_PAUSABLE
 ring_field.process_mode = Node.PROCESS_MODE_PAUSABLE
 loading_act = true
 controls.input_blocked = true
 get_tree().paused = true
 _build_hud()
 library = Library.new()
 # A whole Zone draws its actual foreground recipes before play starts.
 # Only the rolling stream needs speculative material probes ahead of them.
 library.warm_probes_enabled = not prepare_whole_zones
 # Act tests and --no-bakes explicitly choose authoring construction.
 # Normal multi-Act play loads only the baked runtime library.
 if _uses_authoring_builder():
  library.free()
  library = load("res://scripts/endless/template_builder.gd").new()
  library.bake_only = false
 add_child(library)
 library.progress.connect(func(message: String): _startup_message = message.replace(" and warming graphics…", "…"))
 # The source-specific pool was validated above, including single-Act tests.
 library.prepare(self, _source_paths(), false, documents)
 if not library.error.is_empty():
  _startup_error(library.error)
  return
 hub = Hub.new()
 world.add_child(hub)
 ball.mechanics = hub
 library_ready = true
 pending.append_array(_next_planned_zone(library.documents))
 next_zone_to_plan = 2
 _startup_message = "Loading the first Act…"
 while resident.size() < opening_act_count or not _zone_ready(0):
  if closing: return
  if not library.error.is_empty():
   _startup_error(library.error)
   return
  await get_tree().process_frame
 if closing: return
 active = resident[0]
 _activate(active, true)
 started = true
 loading_act = false
 controls.input_blocked = false
 get_tree().paused = false
 loading_panel.hide()
 reset_ball(false)
 print("ENDLESS_READY | seed=%d | Acts=%d | cached variants=%d | normal pinball controls" % [run_seed, resident.size(), library.visuals.size()])
 if "--tour" in OS.get_cmdline_user_args(): toggle_tour()

func _prepare_initial_act() -> Dictionary:
 # Only metadata is needed to start the shared engine. The library later loads
 # baked collisions once; no throwaway authored physics or presentation is built.
 ball.radius = _opening_document.cell_size * preload("res://scripts/act_dimensions.gd").BALL_RADIUS_CELLS
 return {"document": _opening_document, "runtime": {"terrain": [], "objects": []}, "error": ""}

func _populate_rings() -> void:
 pass # Streamed Acts populate rings when their recipes become ready.

func _build_debug_panel() -> void:
 pass # Endless owns its small HUD; the standalone Act tools are not instantiated.

func can_reload_act() -> bool:
 return false

func _build_view() -> void:
 # Compose both scenery layers and the transparent foreground for the world
 # effects. The CRT layer can draw before or after the native-resolution HUD.
 var output := SubViewportContainer.new()
 output.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 output.stretch = true
 output.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(output)
 _composite_view = SubViewport.new()
 _composite_view.disable_3d = true
 _composite_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 output.add_child(_composite_view)
 var container := SubViewportContainer.new()
 _foreground_container = container
 container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 container.stretch = true
 container.mouse_filter = Control.MOUSE_FILTER_IGNORE
 camera_input_container = output
 _composite_view.add_child(container)
 view = SubViewport.new()
 view.size = get_viewport().get_visible_rect().size
 view.own_world_3d = true
 view.transparent_bg = true
 preload("res://scripts/rendering_options.gd").register_view(view)
 view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 container.add_child(view)
 _build_presentation()
 retro_filter = RetroFilter.new()
 add_child(retro_filter)
 retro_filter.attach(output, _composite_view, session_crt)

func _build_presentation() -> void:
 presentation = StreamPresentation.new()
 presentation.ball = ball
 presentation.ring_field = ring_field
 presentation.camera_preset = initial_play_camera
 presentation.camera_settings.zoom = 1.2
 view.add_child(presentation)
 presentation.build_authored(authored_runtime, playfield.bounds, authored_document.cell_size)
 presentation.reset_camera(ball.position)
 _add_area_feedback()
 character = Character.new()
 character.ball = ball
 character.table = presentation
 character.specials = specials
 presentation.add_child(character)
 character_pose = preload("res://scripts/prototype/combo_celebration.gd").attach_character_pose(character)
 if DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "forward_plus":
  runner_cutaway = RunnerCutaway.new()
  runner_cutaway.attach(self)

func _loading_message() -> String:
 return _startup_message

func _process(delta: float) -> void:
 if closing: return
 if is_instance_valid(loading_label) and loading_panel.visible: loading_label.text = _loading_message()
 if not library_ready: return
 var tick := Time.get_ticks_usec()
 var deadline := tick + build_budget_usec
 # Retiring trees get a slice even while later Acts are being prepared.
 var retire_deadline := tick + build_budget_usec / 3
 while not retire_nodes.is_empty() and Time.get_ticks_usec() < retire_deadline:
  var node: Node = retire_nodes.pop_back()
  var retire_started := Time.get_ticks_usec()
  if is_instance_valid(node): node.free()
  if library.profile_enabled: library._record_cpu("live.retire", retire_started)
 _prefetch_pending_variant()
 _prefetch_next_theme()
 var steps := 0
 while Time.get_ticks_usec() < deadline and steps < 128:
  steps += 1
  if building != null:
   var operation_started := Time.get_ticks_usec()
   var operation := "%d:%d" % [building.phase, building.index]
   var phase_label: String = ["colliders", "objects", "visuals", "activate", "ready"][building.phase]
   building.step()
   if library.profile_enabled: library._record_cpu("live." + phase_label, operation_started)
   var operation_ms := float(Time.get_ticks_usec() - operation_started) / 1000.0
   if started and operation_ms > 6.0 and not _sampled_diagnostic_logging: print("ENDLESS_SLOW_JOB | step=", operation, " ms=", operation_ms)
   if building.ready:
    if not resident.is_empty():
     var previous: RefCounted = resident[-1]
     if previous.plan.sequence + 1 == building.plan.sequence and previous.plan.theme == building.plan.theme:
      previous.update_join(0, building)
      building.update_join(1, previous)
    resident.append(building)
    hub.runtimes.append(building.runtime.mechanics)
    var owner_id := "act:%d" % building.plan.sequence
    _wire_scoring_runtime(building.runtime, owner_id)
    _add_scoring_hardware(building.runtime, building.document, building.plan.offset, presentation, owner_id)
    building = null
    operation_started = Time.get_ticks_usec()
    _sync_resident()
    if library.profile_enabled: library._record_cpu("live.register", operation_started)
    operation_ms = float(Time.get_ticks_usec() - operation_started) / 1000.0
    if started and operation_ms > 6.0 and not _sampled_diagnostic_logging: print("ENDLESS_SLOW_JOB | register ms=", operation_ms)
  elif _step_background():
   pass
  elif not pending.is_empty():
   var entry: Dictionary = pending[0]
   if entry.sequence > _stream_limit(): break
   if not library.has_variant(entry.theme, entry.id):
    _request_variant(entry)
    break
   if not library.busy:
    var pinned: Array = [entry]
    for act: RefCounted in resident: pinned.append(act.plan)
    library.trim(pinned)
   pending.pop_front()
   _ensure_background(entry)
   building = Act.new()
   building.initialize(self, entry, library)
  elif not retire_nodes.is_empty():
   var node: Node = retire_nodes.pop_back()
   if is_instance_valid(node): node.free()
  else:
   break
 last_build_ms = float(Time.get_ticks_usec() - tick) / 1000.0
 if started:
  max_build_ms = maxf(max_build_ms, last_build_ms)
  if _last_frame_usec > 0:
   var elapsed_ms := float(tick - _last_frame_usec) / 1000.0
   max_frame_ms = maxf(max_frame_ms, elapsed_ms)
   if elapsed_ms > 100.0 and not _sampled_diagnostic_logging:
    print("ENDLESS_SLOW_FRAME | zone=", active.plan.zone + 1, " ms=", elapsed_ms, " build_ms=", last_build_ms, " | theme prefetch=", library.preparing_theme)
  _last_frame_usec = tick
  _frame_sample_count += 1
  if not library.error.is_empty() and not loading_boundary: _wait_for_next()
  if loading_boundary and _next_ready():
   loading_boundary = false
   loading_panel.hide()
   get_tree().paused = false
  if touring and not get_tree().paused: _tour_step(delta)
  _update_backgrounds()
  _retire_behind()
  _update_hud(delta)
  _update_diagnostics(delta)

func _update_hud(_delta: float) -> void:
 # Prototype supplies its own HUD through this hook after shared streaming work.
 heading.text = "ZONE %d · %s · ACT %d / 3" % [active.plan.zone + 1, library.themes[active.plan.theme].display_name.to_upper(), active.plan.act + 1]
 var act_text := act_score_text()
 var feedback := scoring_feedback_text()
 var state: Array = [loading_boundary, library.error, active.document.title, touring, act_text, score, scorecraft.multiplier, status_message, feedback]
 if state == _hud_detail_state: return
 _hud_detail_state = state
 var text: String
 if loading_boundary:
  text = "Waiting for the next Act to finish loading…" if library.error.is_empty() else library.error
 else:
  text = "%s · %s\nACT SCORE  %s     TOTAL SCORE  %d     COMBO ×%d\n%s" % [active.document.title, "Camera tour — ball parked" if touring else "Unlimited checkpoint retries", act_text, score, scorecraft.multiplier, status_message]
  if not feedback.is_empty(): text += "\n" + feedback
 detail.text = text

func _update_diagnostics(delta: float) -> void:
 if not diagnostics.is_visible_in_tree():
  _diagnostics_update = 0.0
  return
 _diagnostics_update -= delta
 if _diagnostics_update > 0.0: return
 _diagnostics_update = 0.25
 var text := "Seed %d | Resident %d | Queued %d | Build %.2f ms (max %.2f) | Frame max %.1f ms\nDisk Acts %d · Disk themes %d · Runtime rebuilds %d · Last prepare %.2f s" % [run_seed, resident.size(), pending.size() + int(building != null), last_build_ms, max_build_ms, max_frame_ms, library.visual_bake_hits, library.theme_bake_hits, library.fallback_builds, library.last_prepare_ms / 1000.0]
 text += "\nTheme preloads %d · Last %.2f s%s" % [library.theme_prefetches, library.last_theme_prepare_ms / 1000.0, " · Preparing " + library.preparing_theme if not library.preparing_theme.is_empty() else ""]
 diagnostics.text = text + "\n" + scoring_breakdown_text()

func _foreground_safety_hold() -> bool:
 return not started or loading_boundary

func _update_foreground_contribution() -> void:
 if closing or not is_instance_valid(presentation) or not is_instance_valid(presentation.camera): return
 var began := Time.get_ticks_usec()
 var camera: Camera3D = presentation.camera
 var planes := camera.get_frustum()
 var pickup_owners := {}
 var unknown_pickup := false
 for index: Variant in presentation.ring_pickups:
  if not index is int or index < 0 or index >= _ring_visual_owner_ids.size():
   unknown_pickup = true
   continue
  var owner_root := instance_from_id(_ring_visual_owner_ids[index]) as Node3D
  if not is_instance_valid(owner_root): unknown_pickup = true
  else: pickup_owners[owner_root] = true
 var floor_y := -1.0
 var unknown_receiver := false
 var resolved_pickup_owners := 0
 for act: RefCounted in resident:
  if act.contribution.valid: floor_y = minf(floor_y, act.contribution.bounds.position.y)
  unknown_receiver = unknown_receiver or not act.contribution.valid or not act.contribution.supported
  if pickup_owners.has(act.visual): resolved_pickup_owners += 1
 # A stale/missing owner is a safety hold, never permission to drop a flight.
 unknown_pickup = unknown_pickup or resolved_pickup_owners != pickup_owners.size()
 var hold := _foreground_safety_hold() or unknown_receiver or unknown_pickup
 foreground_contributing = 0
 for act: RefCounted in resident:
  var visible_now := true
  if not foreground_contribution_enabled: act.contribution.reason = "legacy"
  elif act == active: act.contribution.reason = "active"
  elif hold: act.contribution.reason = "safety"
  elif pickup_owners.has(act.visual): act.contribution.reason = "pickup"
  elif Engine.get_process_frames() <= act.contribution_warm_until: act.contribution.reason = "warming"
  else: visible_now = act.contribution.contributes(planes, presentation._key_light, floor_y, camera)
  if act.visual.visible != visible_now: act.visual.visible = visible_now
  foreground_contributing += int(visible_now)
 foreground_update_usec = Time.get_ticks_usec() - began

func _request_variant(entry: Dictionary) -> void:
 if library.busy: return
 var protected: Array = [entry]
 for act: RefCounted in resident: protected.append(act.plan)
 if building != null: protected.append(building.plan)
 for index: int in backgrounds:
  if index >= _background_zone and index <= _background_zone + 1:
   protected.append({"theme": backgrounds[index].theme, "id": entry.id})
 if library.trim(protected, 1, 0 if library.themes.has(entry.theme) else 1):
  library.request(entry.theme, entry.id)

func _prefetch_pending_variant() -> void:
 # Material slices use the live scheduler while the existing library worker
 # can prepare the immediate next variant. Keep the same lookahead and limits.
 if not started or building == null or not building.preparing_materials() or pending.is_empty(): return
 var entry: Dictionary = pending[0]
 if entry.sequence > _stream_limit() or library.has_variant(entry.theme, entry.id): return
 _request_variant(entry)

func _prefetch_next_theme() -> void:
 if not started or active == null: return
 var limit := _stream_limit()
 for entry: Dictionary in pending:
  if entry.sequence > limit: return
  if entry.zone == active.plan.zone + 1:
   library.prime_theme(entry.theme)
   break
 if library.busy: return
 # The single preparation worker must finish this Zone's Acts before optional
 # next-theme work. Fast travel otherwise reaches Act 3 while a distant theme
 # monopolizes the worker, despite the immediate neighbor already being ready.
 if not pending.is_empty() and pending[0].zone <= active.plan.zone: return
 for entry: Dictionary in pending:
  if entry.zone != active.plan.zone + 1: continue
  if library.backgrounds.has(entry.theme):
   _ensure_background(entry)
  elif _next_ready():
   # Keep the immediate playable neighbor ready before doing optional theme work.
   var protected: Array = [entry]
   for act: RefCounted in resident: protected.append(act.plan)
   if building != null: protected.append(building.plan)
   for index: int in backgrounds:
    if index >= _background_zone:
     protected.append({"theme": backgrounds[index].theme, "id": entry.id})
   if not library.trim(protected, 0, 1): return
   library.request_theme(entry.theme)
  return

func _physics_process(delta: float) -> void:
 if not started or touring or get_tree().paused: return
 # Continuous travel needs a neighbor before the seam. Scored Zone loads
 # have a backstop and begin only on contact with an unlocked Goal.
 if not prepare_whole_zones and not is_instance_valid(ball.launch_tube) and not _next_ready() and ball.position.y < active.bounds().position.y + maxf(100.0, absf(ball.linear_velocity.y) * 0.25):
  _wait_for_next()
  return
 super._physics_process(delta)

func _observe_authored_motion(start: Vector2, finish: Vector2) -> void:
 if not exit_unlocked: return
 for act: RefCounted in resident:
  if act.plan.sequence != active_sequence + 1: continue
  var events := ActLifecycle.crossings(act.document, start - Vector2(act.plan.offset), finish - Vector2(act.plan.offset))
  if events.activation: _activate(act)

func _at_playfield_drain() -> bool:
 return active != null and ball.position.y >= float(active.document.red_gutter_bounds().end.y) + active.plan.offset.y

func _theme_for_live_decor(id: String) -> RefCounted:
 # Disk-backed library entries contain display metadata. Only the live
 # fishing prop needs an authoring theme, and only for the current Zone.
 if _froggy_equipped():
  _live_decor_theme = null
 elif _live_decor_theme == null or _live_decor_theme.theme_id != id:
  _live_decor_theme = Library.Registry.create(id)
 return _live_decor_theme

func _activate(act: RefCounted, initial := false) -> void:
 if not initial and active == act: return
 if active != null and active != act: hub.cancel_loop(active.runtime.mechanics, act.spawn())
 active = act
 active_sequence = act.plan.sequence
 authored_document = act.document
 authored_runtime = act.runtime
 ball.serve_position = act.spawn()
 ring_field.collection_bounds = act.bounds()
 for resident_act: RefCounted in resident:
  resident_act.runtime.mechanics.scoring_active = resident_act == act
 _activate_scoring_context(act.document, act.runtime, "act:%d" % act.plan.sequence, _theme_for_live_decor(act.plan.theme))
 if not initial:
  specials.act_advanced()
  scorecraft.reset("Act advanced", true)
 _sync_resident()
 _show_background(act.plan.zone, act.plan.theme, initial)
 if next_zone_to_plan <= act.plan.zone + 1:
  pending.append_array(_next_planned_zone(library.documents))
  next_zone_to_plan += 1
 print("ENDLESS_CHECKPOINT | zone=%d act=%d template=%s" % [act.plan.zone + 1, act.plan.act + 1, act.document.title])

func _sync_resident() -> void:
 presentation.ring_pickups.clear()
 presentation.ring_spin.clear()
 presentation.flash_times.clear()
 flippers.clear()
 presentation.flipper_visuals.clear()
 presentation.flipper_retracted_visuals.clear()
 presentation.ring_visuals.clear()
 _ring_visual_owner_ids.clear()
 presentation.bumper_visuals.clear()
 ring_field.invalidate_rack_cache()
 ring_field.rings.clear()
 var field := PlayfieldData.new()
 field.source = "authored"
 field.document = authored_document
 field.authored_runtime = authored_runtime
 field.spawn = ball.serve_position
 var bounds := Rect2()
 for act: RefCounted in resident:
  bounds = bounds.merge(act.bounds()) if bounds.has_area() else act.bounds()
  flippers.append_array(act.runtime.flippers)
  for index: int in act.recipe.flippers: presentation.flipper_visuals.append(act.nodes[index])
  for index: int in act.recipe.retracted: presentation.flipper_retracted_visuals.append(act.nodes[index])
  for index: int in act.recipe.rings:
   presentation.ring_visuals.append(act.nodes[index])
   presentation.ring_spin.append(act.nodes[index])
   _ring_visual_owner_ids.append(act.visual.get_instance_id())
  ring_field.rings.append_array(act.ring_data)
  for i: int in act.recipe.bumpers:
   var body: Node2D = act.runtime.objects[i].body
   presentation.bumper_visuals[body.get_instance_id()] = act.nodes[act.recipe.bumpers[i]]
   field._add_bumper(body, float(act.runtime.objects[i].get("radius", 0.0)))
  for item: Dictionary in act.runtime.objects:
   if item.type == "sonic_loop": field.terrain_bodies.append(item.body)
  for terrain: Dictionary in act.runtime.terrain:
   field.terrain_bodies.append(terrain.body)
 field.bounds = bounds
 field.terrain_bounds = bounds
 playfield = field
 presentation.flippers = flippers
 presentation.table_bounds = bounds
 presentation.clear_ring_pickups()
 if runner_cutaway: runner_cutaway.sync_acts(resident)
 _apply_tuning()

func _ensure_background(entry: Dictionary) -> void:
 if backgrounds.has(entry.zone): return
 var backdrop := Backdrop.new()
 backdrop.name = "Zone%dBackdrop" % entry.zone
 _composite_view.add_child(backdrop)
 _composite_view.move_child(backdrop, _foreground_container.get_index())
 backdrop.configure(self, entry, library)
 var nodes: Array[Node] = []
 backgrounds[entry.zone] = {"root": backdrop.scenery, "layer": backdrop, "theme": entry.theme,
  "entrance_y": float(entry.offset.y) + library.documents[entry.id].terrain_bounds().size.y,
  "recipe": library.backgrounds[entry.theme], "nodes": nodes, "index": 0, "warm_until": -1, "ready": false}

func _step_background() -> bool:
 var started_at := Time.get_ticks_usec()
 for background: Dictionary in backgrounds.values():
  if background.ready: continue
  if background.index < background.recipe.records.size():
   background.recipe.instantiate_one(background.index, background.nodes, background.root)
   background.index += 1
  elif background.warm_until < 0:
   background.recipe.bind_animations(background.nodes, presentation)
   for animation: Dictionary in background.recipe.animations:
    background.nodes[animation.index].process_mode = Node.PROCESS_MODE_INHERIT
   background.layer.atmosphere.attach(background.root, true, true)
   if background.layer.motion != null: background.layer.motion.attach(background.root, true)
   background.layer.follow(presentation.camera, view.size, 0.0, true)
   background.warm_until = Engine.get_process_frames() + 3
  elif Engine.get_process_frames() >= background.warm_until:
   background.ready = true
   background.layer.view.render_target_update_mode = SubViewport.UPDATE_DISABLED
  else:
   # Rendering advances the warm-up. Leave this frame's budget for other work.
   continue
  if library.profile_enabled: library._record_cpu("live.background", started_at)
  return true
 return false

func _show_background(zone_index: int, theme_id: String, initial := false) -> void:
 if not initial: return # Travel distance, not checkpoint activation, owns the fade.
 _background_zone = zone_index
 var environment: Environment = backgrounds[zone_index].layer.atmosphere.environment.duplicate()
 environment.background_mode = Environment.BG_COLOR
 environment.background_color = Color(0, 0, 0, 0)
 environment.sky = null
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 presentation._world_environment.environment = environment
 _foreground_ssao = Vector3(-1.0, -1.0, -1.0)
 _blend_lighting(zone_index, zone_index, 0.0)

func _update_backgrounds() -> void:
 if _background_zone < 0: return
 var current: Dictionary = backgrounds[_background_zone]
 var following: Dictionary = backgrounds.get(_background_zone + 1, {})
 background_blend = 0.0
 if not following.is_empty() and following.ready:
  # Begin in the last Act, finish inside the next Zone. Moving backwards before
  # completion reverses the blend naturally; no timer or scene switch is involved.
  var position_y: float = presentation.camera_focus.y
  background_blend = smoothstep(0.0, 1.0, clampf((following.entrance_y + 200.0 - position_y) / 450.0, 0.0, 1.0))
  _blend_lighting(_background_zone, _background_zone + 1, background_blend)
 for index: int in backgrounds:
  var weight := 0.0
  if index == _background_zone: weight = 1.0
  elif index == _background_zone + 1: weight = background_blend
  var warming: bool = not backgrounds[index].ready and backgrounds[index].warm_until >= 0
  backgrounds[index].layer.follow(presentation.camera, view.size, weight, warming)
 if background_blend >= 1.0:
  current.layer.follow(presentation.camera, view.size, 0.0)
  _background_zone += 1

func _blend_lighting(from_zone: int, to_zone: int, weight: float) -> void:
 var state := Vector3(from_zone, to_zone, weight)
 if state.is_equal_approx(_last_atmosphere_blend): return
 _last_atmosphere_blend = state
 var before = backgrounds[from_zone].layer.atmosphere
 var after = backgrounds[to_zone].layer.atmosphere
 var fog := preload("res://scripts/atmosphere/directional_fog.gd")
 fog.apply(presentation.camera, fog.blend(before.values, after.values, weight))
 var weather := preload("res://scripts/atmosphere/weather.gd")
 var weather_values := weather.mix_values(before.values, after.values, weight)
 weather.apply_surface(presentation.camera, weather_values)
 weather.apply_air(_composite_view, weather_values)
 # A weather blend can restore thunder volume. Keep the flash and mute only its voice.
 if not sound_effects_enabled:
  var air := _composite_view.get_node_or_null("WeatherAir")
  if air != null and air.rumble != null: air.rumble.volume_linear = 0.0
 var light: DirectionalLight3D = presentation._key_light
 light.quaternion = before.lighting.quaternion.slerp(after.lighting.quaternion, weight)
 for property: String in ["light_color", "light_energy", "light_specular", "light_angular_distance", "shadow_blur", "shadow_opacity", "shadow_bias", "shadow_normal_bias", "directional_shadow_max_distance"]:
  light.set(property, lerp(before.lighting[property], after.lighting[property], weight))
 for property: String in ["shadow_enabled"]:
  light.set(property, before.lighting[property] if weight < 0.5 else after.lighting[property])
 var target: Environment = presentation._world_environment.environment
 var cast_values: Dictionary = before.values if weight < 0.5 else after.values
 terrain_shadows.cast_levels = cast_values.get(AtmosphereFields.CAST_LEVELS, 0)
 var contact_levels := int(cast_values.get(NativeSSAO.LEVELS_KEY, 0))
 var from_gain := float(before.values.get(NativeSSAO.KEY, NativeSSAO.DEFAULT_GAIN))
 var to_gain := float(after.values.get(NativeSSAO.KEY, NativeSSAO.DEFAULT_GAIN))
 var from_radius := float(before.values.get(NativeSSAO.RADIUS_KEY, NativeSSAO.REFERENCE_RADIUS))
 var to_radius := float(after.values.get(NativeSSAO.RADIUS_KEY, NativeSSAO.REFERENCE_RADIUS))
 var from_power := float(before.values.get(NativeSSAO.CONTRAST_KEY, NativeSSAO.REFERENCE_POWER))
 var to_power := float(after.values.get(NativeSSAO.CONTRAST_KEY, NativeSSAO.REFERENCE_POWER))
 var contact := Vector3(from_gain, from_radius, from_power).lerp(Vector3(to_gain, to_radius, to_power), weight)
 if contact != _foreground_ssao or contact_levels != terrain_shadows.contact_levels:
  terrain_shadows.configure_contact(target, contact_levels, contact)
  _foreground_ssao = contact
 for property: String in ["ambient_light_color", "ambient_light_energy", "tonemap_exposure", "ambient_light_sky_contribution", "adjustment_contrast", "adjustment_saturation", "glow_intensity", "glow_bloom", "glow_hdr_threshold", "fog_density", "fog_light_color", "fog_light_energy", "fog_sky_affect"]:
  target.set(property, lerp(before.environment.get(property), after.environment.get(property), weight))
 for property: String in ["fog_depth_begin", "fog_depth_end", "fog_depth_curve", "glow_strength", "glow_levels/3", "glow_levels/5", "glow_levels/7"]:
  target.set(property, lerp(before.environment.get(property), after.environment.get(property), weight))
 for property: String in ["tonemap_mode", "adjustment_enabled", "fog_mode", "glow_normalized"]:
  target.set(property, before.environment.get(property) if weight < 0.5 else after.environment.get(property))
 for effect: String in ["fog", "glow"]:
  var enabled_property := effect + "_enabled"
  var amount_property := "fog_density" if effect == "fog" else "glow_intensity"
  target.set(enabled_property, before.environment.get(enabled_property) or after.environment.get(enabled_property))
  var a: float = before.environment.get(amount_property) if before.environment.get(enabled_property) else 0.0
  var b: float = after.environment.get(amount_property) if after.environment.get(enabled_property) else 0.0
  target.set(amount_property, lerpf(a, b, weight))
  if effect == "fog" and before.environment.fog_mode != after.environment.fog_mode:
   # Density means different things in Exponential and Depth modes. Fade out
   # the old interpretation before switching, then fade in the new one.
   target.fog_density = a * (1.0 - weight * 2.0) if weight < 0.5 else b * (weight * 2.0 - 1.0)
 # Backdrops use an unshadowed key. Only the gameplay key takes Compatibility's
 # separately gamma-encoded shadow pass, after all authored values are blended.
 preload("res://scripts/rendering/compatibility_lighting.gd").apply(target, light,
  lerp(before.lighting.light_color, after.lighting.light_color, weight))

func _zone_ready(index: int) -> bool:
 return backgrounds.has(index) and backgrounds[index].ready

func _next_ready() -> bool:
 if not _has_next_act(): return true
 for act: RefCounted in resident:
  if act.plan.sequence == active_sequence + 1: return _zone_ready(act.plan.zone)
 return false

func _wait_for_next() -> void:
 loading_boundary = true
 _startup_message = "Preparing the next Act…"
 # Keep the continuous course visible if preparation falls behind.
 get_tree().paused = true

func _retire_behind() -> void:
 var changed := false
 for i in range(resident.size() - 1, -1, -1):
  var act: RefCounted = resident[i]
  if act.plan.sequence >= active_sequence - 1: continue
  if act.bounds().position.y < presentation.camera_focus.y + 500.0: continue
  hub.cancel_loop(act.runtime.mechanics, active.spawn())
  hub.runtimes.erase(act.runtime.mechanics)
  _queue_retirement(act.root)
  _queue_retirement(act.visual)
  if is_instance_valid(act.background_visual):
   # Keep the retiring tree owned if shutdown interrupts gradual cleanup, but
   # outside the Zone backdrop so retiring that layer cannot enqueue it twice.
   act.background_visual.reparent(self, false)
   _queue_retirement(act.background_visual)
  if i + 1 < resident.size() and resident[i + 1].plan.sequence == act.plan.sequence + 1 and resident[i + 1].plan.theme == act.plan.theme:
   resident[i + 1].update_join(1, null)
  resident.remove_at(i)
  changed = true
 if changed: _sync_resident()
 if changed:
  for id: int in _target_awards.keys():
   if not playfield._bumper_radii.has(id): _target_awards.erase(id)
 for index: int in backgrounds.keys():
  if index >= mini(active.plan.zone - 1, _background_zone): continue
  backgrounds[index].layer.hide()
  _queue_retirement(backgrounds[index].layer)
  backgrounds.erase(index)

func _queue_retirement(root: Node) -> void:
 root.process_mode = Node.PROCESS_MODE_DISABLED
 if root is Node3D: root.hide()
 # Post-order frees ensure no individual free recursively destroys an Act.
 retire_nodes.append(root)
 for child: Node in root.get_children(): _queue_retirement(child)

func toggle_tour() -> void:
 if not started or loading_boundary: return
 touring = not touring
 presentation.touring = touring
 controls.input_blocked = touring
 presentation.tour_focus = ball.position if touring else active.spawn()
 world.process_mode = Node.PROCESS_MODE_DISABLED if touring else Node.PROCESS_MODE_PAUSABLE
 ring_field.set_physics_process(not touring)
 specials.process_mode = Node.PROCESS_MODE_DISABLED if touring else Node.PROCESS_MODE_PAUSABLE
 character.visible = not touring
 tour_button.text = "Resume pinball [T]" if touring else "Camera tour [T]"
 if not touring: reset_ball(false)

func toggle_pause() -> void:
 if not started or loading_boundary: return
 super.toggle_pause()

func reset_ball(relaunch := false) -> void:
 if not started or touring or loading_boundary: return
 super.reset_ball(relaunch)

func launch_ball() -> void:
 if not started or touring or loading_boundary: return
 super.launch_ball()

func _tour_step(delta: float) -> void:
 if not _next_ready() and presentation.tour_focus.y < active.bounds().position.y + 120.0:
  _wait_for_next()
  return
 var before: Vector2 = presentation.tour_focus
 var after := before + Vector2.UP * tour_speed * minf(delta, 0.05)
 var center: float = active.bounds().get_center().x
 for act: RefCounted in resident:
  if act.plan.sequence == active_sequence + 1 and after.y < active.bounds().position.y + 160.0:
   center = act.bounds().get_center().x
 after.x = move_toward(after.x, center, tour_speed * delta * 2.0)
 presentation.tour_focus = after
 for act: RefCounted in resident:
  if act.plan.sequence == active_sequence + 1 and after.y < act.plan.offset.y + float(act.document.activation_y):
   _activate(act)
   break

func jump_tour_boundary() -> void:
 if not touring or not _next_ready(): return
 for act: RefCounted in resident:
  if act.plan.sequence == active_sequence + 1:
   presentation.tour_focus = act.bounds().get_center()
   _activate(act)
   return

var camera_notice: Label
var camera_cycle_key: Key = PlaygroundInput.CLASSIC_KEYS.camera
var camera_notice_tween: Tween

func select_play_camera(preset: int) -> void:
 if preset not in PLAY_CAMERAS or preset == presentation.camera_preset: return
 presentation.set_camera_preset(preset)
 play_camera_changed.emit(preset)

func _cycle_play_camera(event: InputEvent) -> bool:
 if not event is InputEventKey or not event.pressed or event.echo: return false
 if (event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode) != camera_cycle_key: return false
 if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return false
 return step_play_camera(-1 if event.shift_pressed else 1)

func step_play_camera(direction: int) -> bool:
 if not started or closing or get_tree().paused or not is_instance_valid(presentation.camera): return false
 var index: int = PLAY_CAMERAS[posmod(PLAY_CAMERAS.find(presentation.camera_preset) + direction, PLAY_CAMERAS.size())]
 select_play_camera(index)
 if not is_instance_valid(camera_notice):
  camera_notice = Label.new()
  hud.add_child(camera_notice)
  camera_notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
  camera_notice.offset_left = -160
  camera_notice.offset_right = 160
  camera_notice.offset_top = -64
  camera_notice.offset_bottom = -32
  camera_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  camera_notice.add_theme_constant_override("outline_size", 4)
  camera_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
 if camera_notice_tween != null: camera_notice_tween.kill()
 camera_notice.text = TablePresentation.CAMERA_NAMES[index]
 camera_notice.show()
 camera_notice_tween = create_tween()
 camera_notice_tween.tween_interval(1.6)
 camera_notice_tween.tween_callback(camera_notice.hide)
 get_viewport().set_input_as_handled()
 return true

func _unhandled_key_input(event: InputEvent) -> void:
 if _cycle_play_camera(event): return
 if not event is InputEventKey or not event.pressed or event.echo: return
 if event.keycode == KEY_T: toggle_tour()
 elif event.keycode == KEY_N: jump_tour_boundary()
 elif event.keycode == KEY_F3: diagnostics.visible = not diagnostics.visible
 elif event.keycode == KEY_F11:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)

func request_authored_act(_path: String, _settings: Dictionary = {}) -> bool:
 return false

func _build_hud() -> void:
 hud = CanvasLayer.new()
 hud.layer = 20
 add_child(hud)
 var backing := PanelContainer.new()
 backing.position = Vector2(16, 12)
 hud.add_child(backing)
 var panel := VBoxContainer.new()
 backing.add_child(panel)
 heading = Label.new()
 heading.theme_type_variation = &"RaceTitle"
 heading.add_theme_font_size_override("font_size", 25)
 panel.add_child(heading)
 detail = Label.new()
 panel.add_child(detail)
 var buttons := HBoxContainer.new()
 panel.add_child(buttons)
 tour_button = _button("Camera tour [T]", toggle_tour, buttons)
 _button("Tour jump [N]", jump_tour_boundary, buttons)
 _button("Tour speed", func(): tour_speed = 400.0 if tour_speed == 100.0 else 100.0, buttons)
 _button("Pause [Enter]", toggle_pause, buttons)
 _button("Checkpoint [R]", func():
  if started and not touring: reset_ball(false), buttons)
 if retro_filter != null:
  retro_controls = RetroControls.new()
  add_child(retro_controls)
  retro_controls.install(retro_filter, buttons, buttons)
 var hint := Label.new()
 var launch_hint := "Hold X and release to launch" if act_rotation else "X: roll in"
 hint.text = launch_hint + " · Z/C: flippers · Arrows: steer · Space: special · V: camera · F3: stats · F4: filters · F11: fullscreen"
 panel.add_child(hint)
 diagnostics = Label.new()
 diagnostics.visible = "--frame-timing" in OS.get_cmdline_user_args()
 panel.add_child(diagnostics)
 _add_loading_screen()

func _add_loading_screen() -> void:
 var screen := preload("res://scripts/prototype/menu_style.gd").LoadingScreen.new()
 loading_panel = screen
 loading_label = screen.message
 loading_label.text = _startup_message
 hud.add_child(screen)

func _button(label: String, action: Callable, parent: Node) -> Button:
 var button := Button.new()
 button.text = label
 button.focus_mode = Control.FOCUS_NONE
 button.pressed.connect(action)
 parent.add_child(button)
 return button

func _startup_error(message: String) -> void:
 last_source_error = message
 _startup_message = "Endless mode could not start:\n" + message
 loading_label.text = _startup_message
 push_error(message)

func prepare_to_close() -> void:
 # Let any in-flight library coroutine finish before its owner is freed.
 closing = true
 if active != null: hub.cancel_loop(active.runtime.mechanics, active.spawn())
 set_process(false)
 set_physics_process(false)
 if is_instance_valid(controls): controls.input_blocked = true
 if is_instance_valid(world): world.process_mode = Node.PROCESS_MODE_DISABLED
 if is_instance_valid(ring_field): ring_field.scoring_enabled = false
 await get_tree().process_frame
 while is_instance_valid(library) and library.busy:
  await get_tree().process_frame
 # A primed theme reads independently of the active Act build. Keep the
 # renderer processing frames until the read finishes, so the library can
 # join the worker in _exit_tree without blocking its own render work.
 if is_instance_valid(library):
  for read: Thread in library._bake_jobs.values():
   while read.is_alive(): await get_tree().process_frame
