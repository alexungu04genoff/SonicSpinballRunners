extends SceneTree
## Exercise the same standalone runner used by Watch Bro, including its JSON and exit codes.
const Document = preload("res://scripts/act_editor/act_geometry.gd")
const SUNBELL := "res://data/acts/Authored/Sunbell Cove.tres"

class Trial extends "res://scripts/diagnostics/playtest_bro_run.gd":
 signal ended(code: int)
 func _end(_message: String, code: int) -> void:
  ended.emit(code)

var checks := 0
var failures := 0

func _initialize() -> void:
 run.call_deferred()

func check(value: bool, label: String) -> void:
 checks += 1
 if not value:
  failures += 1
  push_error(label)

func play(files: Array[String], limit: int, report: String) -> Dictionary:
 var trial := Trial.new()
 trial.paths = files
 trial.seconds = limit
 trial.output = report
 root.add_child(trial)
 var code: int = await trial.ended
 var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(report))
 trial.queue_free()
 await process_frame
 return {"code":code, "rows":data.trials}

func run() -> void:
 var dir := "user://playtest_bro_regression/%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
 DirAccess.make_dir_recursive_absolute(dir)
 var document: Resource = Document.load_document(SUNBELL).document
 var fresh := dir.path_join("First time here.tres")
 document.title = "Unlisted playtest"
 check(document.save_document(fresh) == OK, "Save a fresh Act outside both content pools")
 var success := await play([fresh], 90, dir.path_join("clear.json"))
 var row: Dictionary = success.rows[0]
 check(success.code == 0 and row.outcome == "cleared", "The real Prototype accepts the scored Goal touch")
 check(row.target == 1000 and row.score >= row.target and row.target_at != null and row.goal_at >= row.target_at, "A clear earns the target before the Goal")
 check(row.title == document.title and row.fingerprint == document.fingerprint(), "The report identifies the newly saved document")
 check(row.plunges > 0 and row.flipper_hits > 0, "Both the plunger and flipper register normal player actions")
 check(row.steering_seconds.left > 0 and row.steering_seconds.right > 0 and row.steering_seconds.coast > 0, "Bro steers both ways and coasts through the normal input adapter")
 check(row.steering_seconds.applied > 0 and row.steering_seconds.counter > 0, "The real ball receives steering and countersteering impulses")
 var short := await play([fresh], 1, dir.path_join("timeout.json"))
 check(short.code == 1 and short.rows[0].outcome == "time_limit" and short.rows[0].goal_at == null, "An unfinished Ball reports a time limit")
 check(short.rows[0].steering_seconds.applied == 0, "A docked Ball receives no steering impulse")
 var invalid := await play([dir.path_join("missing.tres")], 1, dir.path_join("missing.json"))
 check(invalid.code == 2 and invalid.rows[0].outcome == "load_error", "A bad input is reported as a load error")
 print("RESULT | Playtest Bro | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
