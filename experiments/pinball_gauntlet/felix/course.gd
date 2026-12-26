extends "res://scripts/prototype/zone_run.gd"
## Seven-Zone Challenge with diagnostic plan, target and assembly options.
var job: Dictionary
var demo := []
var order := []
var targets := []
var assembling := false
var retries := 0
var bonuses := {}

func _uses_authoring_builder() -> bool:
 # Same source documents in both paths, as in Prototype --no-bakes.
 return true

func _next_planned_zone(documents: Array) -> Array[Dictionary]:
 var entries := super._next_planned_zone(documents)
 if entries.is_empty(): return entries
 if job.course == "demo":
  var proposal: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://experiments/pinball_gauntlet/study.json"))
  for zone: Dictionary in proposal.zones: demo.append_array(zone.boards)
  for i in entries.size():
   var entry: Dictionary = entries[i]
   entry.id = source_paths.find("res://data/acts/Authored/Board %d.tres" % demo[i])
   if i > 0:
    var previous: Dictionary = entries[i-1]
    entry.offset = RunPlan.StreamPlan.aligned_offset(documents[previous.id], previous.offset, documents[entry.id])
  run_plan = entries.duplicate(true)
 for entry: Dictionary in entries:
  order.append(str(source_paths[entry.id]).get_file().get_basename().trim_prefix("Board ").to_int())
  var i: int = entry.sequence
  var target := RunPlan.target(i)
  if i < 6 and job.curve != "stock":
   var opening := str(job.curve).trim_prefix("open").to_int()
   target = roundi(lerpf(opening, RunPlan.target(6), float(i) / 6.0) / 50.0) * 50
  targets.append(target)
 return entries

func _score_target_for(_document: Resource, owner_id: String) -> int:
 return targets[owner_id.get_slice(":", 1).to_int()]

func course_snapshot() -> Array:
 var snapshot := super.course_snapshot()
 for i in snapshot.size(): snapshot[i].target = targets[i]
 return snapshot

func _on_retry_requested() -> void:
 var before := ball_number
 super._on_retry_requested()
 retries += ball_number - before

func _on_score_awarded(details: Dictionary) -> void:
 if finished or closing or drafting or is_instance_valid(transfer): return
 super._on_score_awarded(details)
 for id: String in details.get("buddy_bonuses", {}):
  if details.buddy_bonuses[id] > 0: bonuses[id] = bonuses.get(id, 0) + 1

func _process(delta: float) -> void:
 if job.full:
  super._process(delta)
  return
 if not library_ready or closing: return
 if _composite_view.process_mode != Node.PROCESS_MODE_DISABLED:
  for branch: Node in [_composite_view, hud]:
   branch.process_mode = Node.PROCESS_MODE_DISABLED
   for node: Node in branch.find_children("*", "", true, false):
    if node.process_mode != Node.PROCESS_MODE_INHERIT: node.process_mode = Node.PROCESS_MODE_DISABLED
  combo_glow.set_process(false)
 # Stream retirement uses the camera's position even without visuals.
 if started: presentation._update_camera(0.0 if get_tree().paused else delta)
 if assembling: return
 # Keep the production stream window, live terrain, moving hardware, scoring,
 # body registration, retirement and checkpoint logic. Skip scenery creation.
 if not pending.is_empty() and pending.front().sequence <= _stream_limit():
  assembling = true
  var entry: Dictionary = pending.pop_front()
  if not await library._prepare_runtime(entry.id) or closing: return
  var theme: String = entry.theme
  if not library.themes.has(theme): library.themes[theme] = Library.Registry.create(theme)
  if not backgrounds.has(entry.zone):
   var layer := Node3D.new()
   presentation.add_child(layer)
   backgrounds[entry.zone] = {"root": layer, "layer": layer, "ready": true}
  var recipe := preload("res://scripts/endless/visual_recipe.gd").new()
  library.visuals[library.key(theme, entry.id)] = recipe
  var act := Act.new()
  act.initialize(self, entry, library)
  while act.phase < 2: act.step()
  # Presentation indices also identify bumper targets for Specials.
  for index in act.runtime.objects.size():
   if act.runtime.objects[index].body.has_meta("bumper"):
    recipe.bumpers[index] = act.nodes.size()
    act.nodes.append(act.visual)
  act.phase = 3
  act.step()
  resident.append(act)
  hub.runtimes.append(act.runtime.mechanics)
  var owner_id := "act:%d" % entry.sequence
  _wire_scoring_runtime(act.runtime, owner_id)
  _add_scoring_hardware(act.runtime, act.document, entry.offset, presentation, owner_id)
  _sync_resident()
  assembling = false
 if not started: return
 if loading_boundary and _next_ready():
  loading_boundary = false
  loading_panel.hide()
  get_tree().paused = false
 if goal_pending: _update_hud(delta)
 if not retire_nodes.is_empty():
  for i in mini(32, retire_nodes.size()):
   var node: Node = retire_nodes.pop_back()
   if is_instance_valid(node): node.free()
 if resident.size() > 1 and resident.front().plan.sequence < active_sequence - 1:
  _retire_behind()

func _show_background(zone_index: int, theme_id: String, initial := false) -> void:
 if job.full: super._show_background(zone_index, theme_id, initial)
 else: _background_zone = zone_index

func _show_act_decor(document: Resource, runtime: Dictionary, theme: RefCounted) -> void:
 if job.full: super._show_act_decor(document, runtime, theme)

func _update_foreground_contribution() -> void:
 if job.full: super._update_foreground_contribution()

func _on_builder_hit(hits: int, points: int) -> void:
 if job.full: super._on_builder_hit(hits, points)
