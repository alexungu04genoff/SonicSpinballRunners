extends SceneTree
## One process, one uninterrupted Challenge. The game owns scoring and all transitions.
const Course = preload("res://experiments/pinball_gauntlet/felix/course.gd")
const Draft = preload("res://experiments/pinball_gauntlet/felix/draft.gd")
const Bro = preload("res://scripts/diagnostics/playtest_bro.gd")
const Policy = preload("res://experiments/pinball_gauntlet/policies.gd")
const HZ := 120
const FAST := {"fall_speed": 115, "roll_speed": 120, "flipper_boost": 10, "bumper_boost": 10}
const FLOW := {"fall_speed": 110, "roll_speed": 115, "gravity": 90, "flipper_boost": 5,
 "bumper_boost": 5, "loop_boost": 80, "scale_with_combo": true, "combo_boost": 10}
var game: Node
var row: Dictionary
var obs: Dictionary
var player: RefCounted
var drafter: RefCounted
var recorder := {}
var output: FileAccess
var ticks := 0
var last_score := 0
var dry := 0
var last_rescues := {}
var wait_ticks := 0

func _initialize() -> void:
 run.call_deferred()

func physics(mode: String) -> Dictionary:
 var values := {}
 if mode == "fast": values = FAST
 elif mode == "flow": values = FLOW
 elif mode.begins_with("c"): values = {"scale_with_combo": true, "combo_boost": mode.substr(1).to_int()}
 return Course.RunPlan.Configuration.Physics.preferences(values)

func run() -> void:
 var args := OS.get_cmdline_user_args()
 var folder := OS.get_environment("PINBALL_GAUNTLET_USER_DIR").replace("\\", "/").simplify_path()
 if DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != HZ or args.size() != 2 or folder.is_empty() or not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/") or FileAccess.file_exists(args[1]):
  push_error("Use the isolated Felix launcher.")
  quit(2)
  return
 row = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
 output = FileAccess.open(args[1], FileAccess.WRITE)
 if output == null:
  quit(2)
  return
 var paths := []
 for i in range(1,31): paths.append("res://data/acts/Authored/Board %d.tres" % i)
 var config := Course.RunPlan.Configuration.new(paths)
 config.zone_count = 7
 config.selected_theme_ids = ["green_hill"]
 config.physics = physics(row.mode)
 row.merge({"order": [], "acts": [], "drafts": [], "physics": config.physics, "roster": Course.Buddies.CATALOG.size()})
 if row.roster != (100 if row.pilot else 52):
  await finish("infra_error", "Unexpected roster size %d" % row.roster)
  return
 var catalog := []
 for id: String in Course.Buddies.CATALOG:
  var card := Course.Buddies.Catalog.definition(id)
  catalog.append({"id": id, "name": card.name, "rarity": card.rarity, "description": card.descriptions[0],
   "art": card.art_path, "max_level":card.max_level, "effects":card.effects, "persistent":card.persistent})
 var roster := FileAccess.open(args[1].get_base_dir().path_join("catalog.json"), FileAccess.WRITE)
 roster.store_string(JSON.stringify(catalog))
 roster.close()
 var container := Node.new()
 root.add_child(container)
 game = Course.new()
 game.run_configuration = config
 game.job = row.duplicate()
 game.character_id = row.character
 game.replay_seed = int(row.seed)
 player = Bro.new() if row.style == "bro" else Policy.new(row.style)
 player.start_attempt(3, int(row.seed))
 drafter = Draft.new(row.personality, int(row.seed))
 container.add_child(game)
 var deadline := Time.get_ticks_msec() + 90000
 while not game.started:
  if load_error() != "" or Time.get_ticks_msec() > deadline:
   await finish("loading_error", "Startup timeout or error. " + load_error())
   return
  await process_frame
 row.order = game.order
 row.targets = game.targets
 if game.practice_mode or game.run_seed != int(row.seed) or row.order.size() != 21 or game.active_sequence != 0:
  await finish("infra_error", "Unexpected course")
  return
 game.controls.virtual_enabled = true
 game.controls.set_process_input(false)
 game.controls.set_process_unhandled_input(false)
 game.controls.special_requested.connect(func(): obs.attempts += 1)
 game.specials.special_activated.connect(func(_id): obs.specials += 1)
 begin()
 while true:
  await physics_frame
  if game.finished or game.drafting:
   if not record(game.results.back()):
    await finish("infra_error", "Inconsistent Act counters")
    return
   if game.finished:
    await finish("victory" if game.results.back().cleared else "defeat")
    return
   var decision: Dictionary = drafter.play(game)
   if decision.has("error") or game.drafting or not is_instance_valid(game.transfer) or game.buddies.draft_history.size() != row.acts.size() or game.active_sequence != row.acts.size():
    await finish("infra_error", "Draft failed. " + str(decision.get("error", "")))
    return
   row.drafts.append(decision)
   begin()
  if paused:
   wait_ticks += 1
   if load_error() != "" or wait_ticks >= HZ * 90 or not game.loading_boundary:
    await finish("loading_error", "Unexpected pause. " + load_error())
    return
   continue
  wait_ticks = 0
  if ticks >= int(row.seconds) * HZ or obs.ticks >= int(row.act_seconds) * HZ or dry >= HZ * 90:
   var status := "stall" if dry >= HZ * 90 else "timeout"
   if not record(game.run_summary(false, status).acts.back()): status = "infra_error"
   await finish(status, "90 s without points or Ball change" if status == "stall" else ("run cap" if ticks >= int(row.seconds) * HZ else "Act cap"))
   return
  observe()

func load_error() -> String:
 if not game.last_source_error.is_empty(): return game.last_source_error
 return game.library.error if is_instance_valid(game.library) else ""

func begin() -> void:
 dry = 0
 last_score = -1
 game.bonuses = {}
 game.retries = 0
 # Clear the local finish clock for the new Goal, retaining RNG and launch sequence.
 player._goal_time = 0.0
 player._dry_time = 0.0
 obs = {"slot":game.active_sequence + 1, "board":game.order[game.active_sequence], "ticks":0,
  "starting_balls":game.starting_balls, "attempts":0, "specials":0, "ready":0, "free":0,
  "steering":0, "shots":0, "tiers":[0,0,0,0], "stalls":[], "charges":[], "transfers":0,
  "bank_start":game.buddies.ring_bank, "moving":0, "first_ready":null, "first_special":null}
 for obj: Dictionary in game.active.runtime.objects:
  if obj.type == "moving_bumper": obs.moving += 1
 for pad: PlaygroundFlipper in game.active.runtime.flippers:
  pad.shot_fired.connect(func(_p,_v,_f): obs.shots += 1)
 if row.trace: recorder = trace_header()

func observe() -> void:
 var ball: PlaygroundBall = game.ball
 if row.trace and obs.ticks % 10 == 0: sample()
 if is_instance_valid(game.transfer):
  obs.transfers += 1
  dry = 0
 if last_score != game.act_score:
  last_score = game.act_score
  dry = 0
 dry += 1
 if not game.controls.input_blocked and not ball.serve_pending and not ball.freeze and not ball.on_ramp and not ball.in_loop:
  obs.free += 1
  obs.tiers[game.scorecraft.multiplier - 1] += 1
  if not is_zero_approx(ball.steering_impulse_applied): obs.steering += 1
  if game.specials.ready_to_use():
   obs.ready += 1
   if obs.first_ready == null: obs.first_ready = game.elapsed - game.act_started_at
  if int(player._idle_time * HZ) == 4 * HZ:
   var pos: Vector2 = ball.position - game.active.plan.offset
   obs.stalls.append([obs.ticks,roundi(pos.x),roundi(pos.y)])
 var launches: int = player.launches
 player.play(game, 1.0/HZ)
 if player.launches > launches: obs.charges.append(roundi(ball.launch_tube.charge * 100))
 if obs.specials > 0 and obs.first_special == null: obs.first_special = game.elapsed - game.act_started_at
 obs.ticks += 1
 ticks += 1

func record(result: Dictionary) -> bool:
 var t: Dictionary = result.telemetry
 var state: Dictionary = result.buddy_state
 if result.target != row.targets[obs.slot-1] or t.character_action.uses != obs.specials or t.physics_at_start != row.physics or not t.physics_changes.is_empty(): return false
 var rescues := {}
 for id: String in state.rescues_used:
  var n: int = state.rescues_used[id] - last_rescues.get(id, 0)
  if n > 0: rescues[id] = n
 last_rescues = state.rescues_used.duplicate()
 obs.merge({"cleared":result.cleared, "target":result.target, "score":result.score, "seconds":result.seconds,
  "target_at":t.time_to_target_seconds, "goal_at":null if not result.cleared else float(t.goal_touched_time_seconds)-float(t.act_start_time_seconds),
  "drains":result.drains-game.retries, "retries":game.retries, "remaining":game.balls_remaining, "rescues":rescues,
  "refunds":int(state.act.get("jade_wisp", 0)), "categories":result.categories, "build":result.buddies,
  "contributions":result.buddy_contributions, "bonuses":game.bonuses, "counters":state.act, "bank":state.ring_bank,
  "rings":state.act.get("physical_rings",0), "peak":t.highest_multiplier, "chain":t.longest_combo_seconds,
  "speed":t.ball_speed.average, "actions":t.character_action, "successful_uses":t.character_action.get("successful_uses"),
  "fingerprint":result.act_fingerprint, "combo_points":t.combo_score_by_multiplier, "target_score":t.score_at_target,
  "buddy_at_target":t.buddy_score_at_target, "after":t.score_after_target, "type":result.character_type})
 if row.trace:
  sample()
  obs.recording = recorder
 row.acts.append(obs)
 print("FELIX | ", obs.slot, " board ", obs.board, " ", obs.score, "/", obs.target, " ", snappedf(obs.seconds,0.1), "s ", obs.build.keys())
 return true

func finish(status: String, reason := "") -> void:
 row.outcome = status
 row.reason = reason
 row.ticks = ticks
 if is_instance_valid(game):
  row.elapsed = game.elapsed
  row.score = game.score
  row.bank = game.buddies.ring_bank
  row.max_nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
  await game.prepare_to_close()
  game.free()
  paused = false
 output.store_line(JSON.stringify(row))
 output.close()
 print("FELIX END | ", status, " ", reason)
 quit()

func local_point(v: Vector2) -> Vector2:
 return v - Vector2(game.active.plan.offset)

func trace_header() -> Dictionary:
 var area: Rect2 = game.active.document.red_gutter_bounds()
 var goal: Node = game.active.runtime.goal_ring
 var g := local_point(goal.center)
 var trace := {"width":area.end.x, "height":area.end.y, "radius":game.ball.radius, "goal":[g.x,g.y,goal.radius],
  "pads":[], "walls":[], "objects":[], "frames":[]}
 for pad: PlaygroundFlipper in game.active.runtime.flippers:
  var p := local_point(pad.global_position)
  trace.pads.append([p.x,p.y,pad.length,pad.radius])
 for wall: Dictionary in game.active.runtime.terrain:
  var line := []
  for point: Vector2 in wall.points:
   var p := local_point(point)
   line.append([roundi(p.x),roundi(p.y)])
  trace.walls.append(line)
 for item: Dictionary in game.active.runtime.objects:
  if item.type in ["left_flipper","right_flipper"]: continue
  var p := local_point(item.position)
  trace.objects.append([item.type,p.x,p.y,item.get("radius",10)])
 return trace

func sample() -> void:
 var p := local_point(game.ball.position)
 var controls: PlaygroundInput = game.controls
 var frame := [obs.ticks,roundi(p.x),roundi(p.y),game.act_score,game.scorecraft.multiplier,
  controls.steering,controls.left_held,controls.right_held,game.ball_number-game.act_start_ball+1,game.exit_unlocked,
  is_instance_valid(game.transfer),obs.shots,obs.specials]
 for pad: PlaygroundFlipper in game.active.runtime.flippers:
  var tip := local_point(pad.tip())
  frame.append(roundi(tip.x))
  frame.append(roundi(tip.y))
 recorder.frames.append(frame)
