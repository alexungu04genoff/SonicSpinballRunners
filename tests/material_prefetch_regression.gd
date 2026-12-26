extends SceneTree
const Run = preload("res://scripts/endless/endless_game.gd")
const Act = preload("res://scripts/endless/streamed_act.gd")
var checks := 0
var failures := 0

class ClosingRun extends Run:
 func _ready() -> void:
  add_child(terrain_shadows)
  library = Library.new()
  add_child(library)

class ProbeLibrary extends Node:
 var busy := false
 var available := false
 var can_trim := true
 var themes := {"green_hill":true}
 var protected: Array = []
 var reserve := Vector2i.ZERO
 var requests: Array = []
 func has_variant(_theme: String, _id: int) -> bool: return available
 func trim(entries: Array, variants: int, theme_count: int) -> bool:
  protected = entries.duplicate()
  reserve = Vector2i(variants,theme_count)
  return can_trim
 func request(theme: String, id: int) -> void: requests.append([theme,id])

func _initialize() -> void: run.call_deferred()
func check(value: bool, label: String) -> void:
 checks += 1
 if not value:
  failures += 1
  push_error("FAIL | " + label)

func _check_close_during_preload() -> void:
 var game := ClosingRun.new()
 root.add_child(game)
 # A theme read can outlive the last Act build and need another render frame.
 var gate := Semaphore.new()
 var read := Thread.new()
 var started := read.start(gate.wait) == OK
 check(started, "Start a controlled background read")
 if not started:
  game.free()
  return
 game.library._bake_jobs["pending_theme"] = read
 _release_after_frames(gate)
 await game.prepare_to_close()
 check(not read.is_alive(), "Restart yields to the pending theme read even when the library is idle")
 if read.is_alive(): gate.post() # A failing check must still allow teardown.
 game.free()
 check(not read.is_started(), "Disposal joins the completed read")

func _release_after_frames(gate: Semaphore) -> void:
 for frame in 3: await process_frame
 gate.post()

func run() -> void:
 var game := Run.new()
 game.add_child(game.terrain_shadows)
 var prototype := preload("res://scripts/prototype/zone_run.gd").new()
 prototype.add_child(prototype.terrain_shadows)
 check(prototype._stream_limit() == 1, "The usual opening buffer contains two Acts")
 prototype.opening_act_count = prototype.RunPlan.ACTS_PER_ZONE
 check(prototype._stream_limit() == 2, "Low power prepares all three opening Acts")
 prototype.started = true
 check(prototype._stream_limit() == 3, "Low power preloads the incoming theme and first Act during play")
 prototype.drafting = true
 check(prototype._stream_limit() == 3, "Opening a draft does not start another load")
 prototype.drafting = false
 prototype.active_sequence = 1
 check(prototype._stream_limit() == 4, "Each new Act advances the window by one")
 prototype.prepare_whole_zones = true
 prototype.run_configuration = prototype.RunPlan.Configuration.new()
 prototype.run_configuration.endless = true
 for sequence in 6:
  prototype.run_plan.append({"sequence":sequence, "zone":sequence / 3})
 prototype.active_sequence = 2
 prototype.backgrounds[1] = {"ready": true}
 check(prototype._stream_limit() == 5, "The third Act can finish loading the next Zone before the Goal")
 check(not prototype._next_ready(), "An incoming backdrop alone cannot open a draft")
 for sequence in range(3, 6):
  var incoming := Act.new()
  incoming.plan = prototype.run_plan[sequence]
  prototype.resident.append(incoming)
  check(prototype._next_ready(), "Endless can draft as soon as the destination Act is playable")
  prototype.run_configuration.endless = false
  check(prototype._next_ready() == (sequence == 5), "Numbered player courses still wait for all three Acts")
  prototype.run_configuration.endless = true
 prototype.backgrounds[1].ready = false
 prototype.goal_pending = true
 check(not prototype._next_ready() and prototype._stream_limit() == 5, "A late backdrop still protects the Goal without widening the window")
 for incoming: RefCounted in prototype.resident:
  incoming.root.free()
  incoming.visual.free()
 prototype.active_sequence = 3
 check(prototype._stream_limit() == 6, "The next Zone starts a new rolling window")
 prototype.opening_act_count = 2
 prototype.prepare_whole_zones = false
 prototype.active_sequence = 1
 check(prototype._stream_limit() == 5, "The regular opener stays within the next Zone")
 prototype.finished = true
 check(prototype._stream_limit() == 1, "Results do not request new Acts")
 prototype.free()
 var library := ProbeLibrary.new()
 game.library = library
 var act := Act.new()
 act.plan = {"theme":"green_hill","id":2,"sequence":1}
 act.phase = 2
 act._finish_phase = 1
 game.building = act
 game.pending.assign([{"theme":"green_hill","id":3,"sequence":2}])
 var resident := Act.new()
 resident.plan = {"theme":"green_hill","id":1,"sequence":0}
 game.resident.append(resident)
 game.backgrounds[0] = {"theme":"green_hill"}
 game._background_zone = 0
 game._prefetch_pending_variant()
 check(library.requests.is_empty(),"Startup keeps its original two-Act preparation limit")
 game.started = true
 for phase in [0,1,3,4]:
  act.phase = phase
  game._prefetch_pending_variant()
  check(library.requests.is_empty(),"No overlap outside material attachment: %d" % phase)
 act.phase = 2
 for stage in [0,3]:
  act._finish_phase = stage
  game._prefetch_pending_variant()
  check(library.requests.is_empty(),"No overlap during animation binding or bounds: %d" % stage)
 act._finish_phase = 1
 for control in ["_whole_material_attachment","_atomic_attachment"]:
  act.set(control,true)
  game._prefetch_pending_variant()
  check(library.requests.is_empty(),"Diagnostic control keeps the original request order: " + control)
  act.set(control,false)
 game.pending[0].sequence = 6
 game._prefetch_pending_variant()
 check(library.requests.is_empty(),"Lookahead cannot extend beyond the existing five-Act window")
 game.pending[0].sequence = 2
 library.busy = true
 game._prefetch_pending_variant()
 check(library.requests.is_empty() and library.protected.is_empty(),"Busy worker cannot start another request or evict its inputs")
 library.busy = false
 library.available = true
 game._prefetch_pending_variant()
 check(library.requests.is_empty(),"A cached pending variant needs no new preparation")
 library.available = false
 library.can_trim = false
 game._prefetch_pending_variant()
 check(library.requests.is_empty(),"Cache pressure defers preparation until reservation succeeds")
 library.can_trim = true
 game._prefetch_pending_variant()
 check(library.requests == [["green_hill",3]] and game.pending.size() == 1,"Only the immediate pending variant starts; normal activation keeps ownership of the queue")
 check(act.plan in library.protected and resident.plan in library.protected and game.pending[0] in library.protected,"In-progress, resident and requested Act resources all stay pinned")
 check(library.reserve == Vector2i(1,0),"Existing theme reserves one bounded variant slot")
 game.pending[0].theme = "rooftop_run"
 game._prefetch_pending_variant()
 check(library.reserve == Vector2i(1,1),"New theme must reserve both bounded cache slots")
 game.building = null
 game.resident.clear()
 act.root.free()
 act.visual.free()
 resident.root.free()
 resident.visual.free()
 library.free()
 game.free()
 await _check_close_during_preload()
 print("MATERIAL_PREFETCH_REGRESSION | checks=%d failures=%d" % [checks,failures])
 quit(1 if failures else 0)
