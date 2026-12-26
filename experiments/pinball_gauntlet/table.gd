extends "res://scripts/prototype/zone_run.gd"
## Single-Act Challenge. Only the requested slot sets the score threshold.
var slot := 1
var full := false
var retries := 0
var _assembling := false

func _score_target_for(_document: Resource, _owner_id: String) -> int:
 return RunPlan.target(slot - 1)

func _on_retry_requested() -> void:
 var before := ball_number
 super._on_retry_requested()
 retries += ball_number - before

# Use the production compiler and streamed bodies. Omit only the expensive
# scenery/visual recipe. Keep the actual checkpoint animation and 120 Hz clock.
func _process(delta: float) -> void:
 if full:
  super._process(delta)
  return
 if not library_ready or _assembling or closing: return
 _assembling = true
 if not await library._prepare_runtime(0) or closing: return
 var entry: Dictionary = pending.pop_front()
 var theme: String = entry.theme
 library.themes[theme] = Library.Registry.create(theme)
 backgrounds[0] = {"root": presentation, "ready": true}
 var recipe := preload("res://scripts/endless/visual_recipe.gd").new()
 library.visuals[library.key(theme, 0)] = recipe
 var act := Act.new()
 act.initialize(self, entry, library)
 while act.phase < 2: act.step()
 # The shared registry uses the visual index to enumerate Special targets.
 for index in act.runtime.objects.size():
  if act.runtime.objects[index].body.has_meta("bumper"):
   recipe.bumpers[index] = act.nodes.size()
   act.nodes.append(act.visual)
 act.phase = 3
 act.step()
 resident.append(act)
 hub.runtimes.append(act.runtime.mechanics)
 _wire_scoring_runtime(act.runtime, "act:0")
 _add_scoring_hardware(act.runtime, act.document, entry.offset, presentation, "act:0")
 _sync_resident()
 # Some individual animation nodes opt into PROCESS_MODE_ALWAYS.
 for branch: Node in [_composite_view, hud]:
  branch.process_mode = Node.PROCESS_MODE_DISABLED
  for node: Node in branch.find_children("*", "", true, false):
   if node.process_mode != Node.PROCESS_MODE_INHERIT: node.process_mode = Node.PROCESS_MODE_DISABLED
 combo_glow.set_process(false)
 set_process(false)

func _show_background(zone_index: int, theme_id: String, initial := false) -> void:
 if full: super._show_background(zone_index, theme_id, initial)

func _show_act_decor(document: Resource, runtime: Dictionary, theme: RefCounted) -> void:
 if full: super._show_act_decor(document, runtime, theme)

func _update_foreground_contribution() -> void:
 if full: super._update_foreground_contribution()

func _on_builder_hit(hits: int, points: int) -> void:
 if full: super._on_builder_hit(hits, points)
