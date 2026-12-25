extends SceneTree
const Telemetry = preload("res://scripts/prototype/run_telemetry.gd")
var checks := 0
var failures := 0
func check(value: bool, message: String) -> void:
 checks += 1
 if not value: failures += 1; push_error(message)
func _initialize() -> void:
 var telemetry := Telemetry.new()
 var row := {"zone": 2, "zone_act": 1, "act": 4, "title": "Fixture", "source": "fixture.tres", "cleared": true, "target": 1000, "score": 1800, "drains": 2, "buddy_contributions": {"feature_fox": 500}}
 var physics := preload("res://scripts/prototype/run_physics.gd").preferences()
 telemetry.begin_act(10.0, null, "sonic", physics)
 physics.gravity = 120
 telemetry.record_physics_settings(12.0, physics)
 physics.scale_with_combo = true
 telemetry.record_physics_settings(12.0, physics)
 telemetry.record_physics_settings(13.0, physics)
 telemetry.action_used("power")
 telemetry.area_completed("table_smash", 3, 4)
 telemetry.target_ready(15.0, 1100, 250)
 telemetry.target_ready(18.0, 1600, 500)
 telemetry.goal_touched(23.0)
 telemetry.goal_touched(29.0)
 var result := telemetry.finish_act(row, 30.0)
 check(result.target_ready_time_seconds == 15.0 and result.score_at_target == 1100 and result.buddy_score_at_target == 250, "First target snapshot is immutable, including Buddy overshoot")
 check(result.time_to_target_seconds == 5.0 and result.time_target_to_goal_seconds == 8.0 and result.total_time_seconds == 13.0, "Goal contact time excludes later streaming waits")
 check(result.score_after_target == 700 and result.buddy_score_after_target == 250 and result.normal_score == 1300, "Post-target totals reconcile")
 check(result.type_actions == {"uses": 1, "successful_target_hits": 0, "affected_targets": 3, "affected_rings": 4}, "Per-Act action totals distinguish affected targets and Rings")
 check(result.balls_lost == 2 and result.act == 1 and result.run_act == 4, "Act identity and lost balls preserved")
 check(is_equal_approx(result.score_per_second_until_target, 220.0) and is_equal_approx(result.final_score_over_target, 1.8), "Derived ratios retain raw inputs")
 var first_act := result
 telemetry.begin_act(40.0, null, "sonic", physics)
 physics.loop_boost = 50
 telemetry.record_physics_settings(42.0, physics)
 physics.loop_boost = 100
 telemetry.record_physics_settings(42.0, physics)
 row.cleared = false
 row.score = 0
 row.buddy_contributions = {}
 result = telemetry.finish_act(row, 45.0)
 check(result.target_ready_time_seconds == null and result.score_at_target == null and result.score_after_target == null and result.buddy_score_after_target == null, "Failed Act without target exports unavailable snapshots as null")
 check(result.goal_touched_time_seconds == null and result.time_target_to_goal_seconds == null and result.total_time_seconds == 5.0, "Failure retains actual end time without inventing goal contact")
 check(result.buddy_score_percent == null, "Zero-score ratio is unavailable")
 row.score = 1200
 telemetry.target_ready(44.0, 1000, 0)
 result = telemetry.finish_act(row, 45.0)
 check(result.time_to_target_seconds == 4.0 and result.time_target_to_goal_seconds == null, "Failure after target retains readiness but no goal time")
 check(Telemetry.ratio(10, 0) == null, "Zero-duration rates do not produce infinity")
 var summary := {"won": false, "seed": 18, "practice": true, "character": "sonic", "score": 1800, "normal_score": 1300, "buddy_contributions": {"feature_fox": 500}, "buddies": {"feature_fox": 2}, "seconds": 45.0, "drains": 2, "acts": [{"telemetry": result}]}
 var exported := Telemetry.export_run(summary)
 check(result.physics_at_start == physics and result.physics_changes.is_empty(), "A new Act inherits the settings and discards edits undone during Pause")
 var tuned_run := summary.duplicate(true)
 tuned_run.run_configuration = {"physics": physics}
 tuned_run.acts = [{"telemetry": first_act}]
 var data: Dictionary = JSON.parse_string(JSON.stringify(Telemetry.export_run(tuned_run)))
 check(data.acts[0].physics_at_start.gravity == 100 and not data.acts[0].physics_at_start.scale_with_combo, "Opening physics survives later edits and Act changes")
 var changes: Array = data.acts[0].physics_changes
 check(changes.size() == 1 and changes[0].time_seconds == 12.0 and changes[0].settings == data.run_configuration.physics and changes[0].settings.gravity == 120 and changes[0].settings.scale_with_combo, "JSON retains one snapshot per gameplay time and ignores unchanged settings")
 check(exported.buddy_drafts == null, "Earlier summaries have no inferred draft history")
 summary.buddy_drafts = [{"after_act":1, "outcome":"open", "hands":[{"reroll":0, "price":0, "balance":20}]}]
 exported = Telemetry.export_run(summary)
 summary.buddy_drafts[0].hands.clear()
 check(exported.buddy_drafts[0].hands.size() == 1 and JSON.parse_string(JSON.stringify(exported)).buddy_drafts[0].outcome == "open", "An abandoned draft exports an independent JSON snapshot")
 check(exported.character_type == "speed" and exported.type_action == "Target Boost" and result.type_actions.uses == 0, "Export includes type/action identity and counters reset at Act boundaries")
 check(exported.mode == "practice" and exported.buddy_score == 500 and exported.buddies.feature_fox.level == 2, "Run mode and Buddy build exported")
 check(JSON.parse_string(JSON.stringify(exported)).acts[0].goal_touched_time_seconds == null, "JSON round trip preserves nulls")
 summary.buddies.clear()
 summary.buddy_state = {"removed": {"feature_fox": 2}}
 exported = Telemetry.export_run(summary)
 check(exported.buddies.feature_fox.removed and exported.buddies.feature_fox.level == 2 and exported.buddies.feature_fox.score_contribution == 500, "Removing a Buddy preserves its earned score and level in the export")
 print("RESULT | Run telemetry | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
