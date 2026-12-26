extends SceneTree
## Worker for run.py. Each job gets a fresh Prototype, controller and score ledger.
const Table = preload("res://experiments/pinball_gauntlet/table.gd")
const Bro = preload("res://scripts/diagnostics/playtest_bro.gd")
const Policy = preload("res://experiments/pinball_gauntlet/policies.gd")
const Review = preload("res://scripts/act_editor/act_review.gd")
const HZ := 120
const SETTINGS := {"stock": {}, "combo": {"scale_with_combo": true, "combo_boost": 10},
 "gravity": {"gravity": 90}, "coast": {}}

func _initialize() -> void:
 run.call_deferred()

func fail(reason: String) -> void:
 push_error(reason)
 quit(2)

func run() -> void:
 var args := OS.get_cmdline_user_args()
 var folder := OS.get_environment("PINBALL_GAUNTLET_USER_DIR").replace("\\", "/").simplify_path()
 if DisplayServer.get_name() != "headless" or Engine.physics_ticks_per_second != HZ or args.size() != 2 or folder.is_empty() or not OS.get_user_data_dir().replace("\\", "/").simplify_path().begins_with(folder + "/"):
  fail("Expected isolated headless worker. Use run.py. User directory: " + OS.get_user_data_dir())
  return
 var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
 if jobs.is_empty() or jobs.size() > 24 or FileAccess.file_exists(args[1]):
  fail("Expected 1–24 jobs and a new output file.")
  return
 var report := FileAccess.open(args[1], FileAccess.WRITE)
 if report == null:
  fail("Could not open worker output.")
  return
 var container := Node.new()
 root.add_child(container)
 for job: Dictionary in jobs:
  var row := await trial(container, job)
  if row.is_empty(): return
  report.store_line(JSON.stringify(row))
  report.flush()
  if report.get_error() != OK:
   fail("Could not write result.")
   return
  print("GAUNTLET | ", row.board, " ", row.style, " ", row.character, " ", row.outcome, " ", row.score, " ", row.ticks)
 report.close()
 quit()

func trial(parent: Node, job: Dictionary) -> Dictionary:
 var path := "res://data/acts/Authored/Board %d.tres" % job.board
 var game := Table.new()
 var config := Table.RunPlan.Configuration.new([path])
 config.single_act_test = true
 config.zone_count = 1
 config.selected_theme_ids = ["green_hill"]
 config.physics = Table.RunPlan.Configuration.Physics.preferences(SETTINGS[job.mode])
 game.run_configuration = config
 game.slot = int(job.slot)
 game.full = job.full
 game.character_id = job.character
 game.replay_seed = int(job.seed)
 var player := Bro.new() if job.style == "bro" else Policy.new(job.style)
 player.start_attempt(int(job.attempt), int(job.seed))
 parent.add_child(game)
 var deadline := Time.get_ticks_msec() + 60000
 while not game.started:
  var error := game.last_source_error
  if error.is_empty() and is_instance_valid(game.library): error = game.library.error
  if not error.is_empty() or Time.get_ticks_msec() > deadline:
   fail("Act startup failed: " + path + " " + error)
   return {}
  await process_frame
 game.controls.virtual_enabled = true
 game.controls.set_process_input(false)
 game.controls.set_process_unhandled_input(false)
 var counts := {"shots": 0, "side_shots": 0, "specials": 0}
 var lower := -INF
 for pad: PlaygroundFlipper in game.flippers: lower = maxf(lower, pad.global_position.y)
 for pad: PlaygroundFlipper in game.flippers:
  var upper := pad.global_position.y < lower - game.ball.radius
  pad.shot_fired.connect(func(_p, _v, _f):
   counts.shots += 1
   if upper: counts.side_shots += 1)
 game.specials.special_activated.connect(func(_id): counts.specials += 1)
 var row := job.duplicate()
 row.merge({"ticks": 0, "steering": 0, "counter": 0, "free": 0, "left": 0, "right": 0,
  "idle": 0, "stalls": [], "tiers": [0, 0, 0, 0], "charges": [], "near": null, "gate_lit": null})
 var anchor := Vector2.INF
 var stationary := 0
 var previous_score := -1
 var trace := make_trace(game, job) if job.get("trace", false) else {}
 var limit := int(job.seconds) * HZ
 while true:
  await physics_frame
  var ball: PlaygroundBall = game.ball
  if not trace.is_empty() and (row.ticks % 10 == 0 or game.finished): sample(trace, game, row.ticks, counts)
  if game.finished or row.ticks == limit: break
  if paused and not is_instance_valid(game.transfer):
   fail("Unexpected pause.")
   return {}
  if game.exit_unlocked and not ball.serve_pending and not ball.freeze:
   var goal: Node = game.active.runtime.goal_ring
   var gap := roundi(maxf(0, ball.position.distance_to(goal.center) - goal.radius - ball.radius))
   if row.near == null or gap < row.near: row.near = gap
   if row.gate_lit == null and job.board == 4:
    row.gate_lit = game.active.runtime.mechanics.by_id.shutter.open
  if not game.controls.input_blocked and not ball.serve_pending and not ball.freeze and not ball.on_ramp and not ball.in_loop:
   row.free += 1
   row.tiers[game.scorecraft.multiplier - 1] += 1
   if game.controls.steering < 0: row.left += 1
   if game.controls.steering > 0: row.right += 1
   if not is_zero_approx(ball.steering_impulse_applied):
    row.steering += 1
    if ball.steering_mode == "Counter": row.counter += 1
   if ball.position.distance_to(anchor) > ball.radius * 1.5 or game.act_score != previous_score:
    anchor = ball.position
    stationary = 0
   previous_score = game.act_score
   stationary += 1
   row.idle = maxi(row.idle, stationary)
   if stationary == 4 * HZ:
    row.stalls.append([row.ticks, roundi(anchor.x), roundi(anchor.y)])
  else:
   anchor = Vector2.INF
  var plunges := player.launches
  player.play(game, 1.0 / HZ)
  if job.mode == "coast": game.controls.virtual_steering = 0.0
  if player.launches > plunges: row.charges.append(roundi(ball.launch_tube.charge * 100))
  row.ticks += 1
 var won: bool = game.finished and not game.results.is_empty() and game.results[-1].cleared
 var outcome := "cleared" if won else ("out" if game.finished else "limit")
 var act: Dictionary = game.run_summary(won, outcome).acts[0]
 var t: Dictionary = act.telemetry
 if act.target != Table.RunPlan.target(int(job.slot) - 1) or game.practice_mode or game.starting_balls != 3 or not act.buddies.is_empty() or game.run_seed != int(job.seed) or t.physics_at_start != config.physics or not t.physics_changes.is_empty() or counts.specials != t.character_action.uses:
  fail("Unexpected trial settings or counters.")
  return {}
 var review := Review.summarize(game.active.document)
 row.merge(counts)
 row.merge({"outcome": outcome, "score": act.score, "target": act.target, "type": act.character_type,
  "target_at": t.target_ready_time_seconds, "goal_at": t.goal_touched_time_seconds, "elapsed": act.seconds,
  "after": t.score_after_target, "drains": act.drains - game.retries, "retries": game.retries,
  "rings": game.rings_collected, "peak": t.highest_multiplier, "x4": t.x4_activations,
  "chain": t.longest_combo_seconds, "speed": t.ball_speed.average, "physics": t.physics_at_start,
  "actions": t.character_action, "categories": act.categories, "authored_rings": review.rings,
  "difficulty": act.authored_difficulty_label, "fingerprint": act.act_fingerprint})
 if not trace.is_empty():
  trace.outcome = outcome
  row["recording"] = trace
 await game.prepare_to_close()
 game.free()
 paused = false
 return row

func make_trace(game: Node, job: Dictionary) -> Dictionary:
 var result := job.duplicate()
 var area: Rect2 = game.active.document.red_gutter_bounds()
 var goal: Node = game.active.runtime.goal_ring
 result.merge({"width": area.end.x, "height": area.end.y, "target": game.act_score_target,
  "radius": game.ball.radius, "goal": [goal.center.x, goal.center.y, goal.radius],
  "pads": [], "walls": [], "objects": [], "frames": []})
 for pad: PlaygroundFlipper in game.flippers:
  result.pads.append([pad.global_position.x, pad.global_position.y, pad.length, pad.radius])
 for wall: Dictionary in game.active.runtime.terrain:
  var line := []
  for point: Vector2 in wall.points: line.append([roundi(point.x), roundi(point.y)])
  result.walls.append(line)
 for item: Dictionary in game.active.runtime.objects:
  if item.type in ["left_flipper", "right_flipper"]: continue
  result.objects.append([item.type, item.position.x, item.position.y, item.get("radius", 10)])
 return result

func sample(trace: Dictionary, game: Node, tick: int, counts: Dictionary) -> void:
 var point: Vector2 = game.ball.position
 var controls: PlaygroundInput = game.controls
 var frame := [tick, roundi(point.x), roundi(point.y), game.act_score, game.scorecraft.multiplier,
  controls.steering, controls.left_held, controls.right_held, game.ball_number, game.exit_unlocked,
  is_instance_valid(game.transfer), counts.shots, counts.specials]
 for pad: PlaygroundFlipper in game.flippers:
  frame.append(roundi(pad.tip().x))
  frame.append(roundi(pad.tip().y))
 trace.frames.append(frame)
