extends Control
## Runs the real single-Act Prototype in isolation. Every trial starts a new run.
const Run = preload("res://scripts/prototype/zone_run.gd")
const Player = preload("res://scripts/diagnostics/playtest_bro.gd")
const Document = preload("res://scripts/act_editor/act_geometry.gd")
var paths: Array[String] = []
var attempts := 1
var seconds := 90
var seed_value := 18
var character_id := "sonic"
var theme_id := "green_hill"
var output := ""
var rows: Array[Dictionary] = []
var status: Label
var overlay: CanvasLayer
var game: Node
var closing := false
var _previous_auto_quit := true

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 _previous_auto_quit = get_tree().auto_accept_quit
 get_tree().auto_accept_quit = false
 get_window().title = "Playtest Bro"
 overlay = CanvasLayer.new()
 overlay.layer = 15
 add_child(overlay)
 status = Label.new()
 status.add_theme_constant_override("outline_size", 5)
 status.add_theme_color_override("font_outline_color", Color("112232"))
 status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 overlay.add_child(status)
 status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
 status.offset_left = -200
 status.offset_right = 200
 status.offset_top = 10
 status.offset_bottom = 58
 var error := _arguments(OS.get_cmdline_user_args())
 if not error.is_empty():
  _end(error, 2)
  return
 if paths.is_empty() and DisplayServer.get_name() != "headless":
  var picker := FileDialog.new()
  picker.title = "Choose Acts for Playtest Bro"
  picker.access = FileDialog.ACCESS_FILESYSTEM
  picker.file_mode = FileDialog.FILE_MODE_OPEN_FILES
  picker.filters = PackedStringArray(["*.tres ; Authored Acts"])
  add_child(picker)
  var workspace = preload("res://scripts/portable_workspace.gd")
  picker.current_dir = workspace.act_directory() if workspace.enabled() else ProjectSettings.globalize_path("res://data/acts")
  picker.files_selected.connect(func(files: PackedStringArray):
   paths.assign(files)
   picker.queue_free()
   run_trials.call_deferred())
  picker.canceled.connect(func(): get_tree().quit())
  picker.popup_centered_ratio(0.8)
  return
 if paths.is_empty() and not _add_folder(Run.RunPlan.SOURCE_DIRECTORY):
  _end("No authored Acts found in " + Run.RunPlan.SOURCE_DIRECTORY, 2)
  return
 run_trials.call_deferred()

func _arguments(args: PackedStringArray) -> String:
 var index := 0
 while index < args.size():
  var arg := args[index]
  if arg in ["--act", "--folder"]:
   index += 1
   if index >= args.size(): return arg + " needs a path."
   if arg == "--act": paths.append(args[index])
   elif not _add_folder(args[index]): return "No Acts in " + args[index]
  elif arg.begins_with("--act="): paths.append(arg.trim_prefix("--act="))
  elif arg.begins_with("--folder="):
   if not _add_folder(arg.trim_prefix("--folder=")): return "No Acts in " + arg.trim_prefix("--folder=")
  elif arg.begins_with("--attempts="):
   var value := arg.trim_prefix("--attempts=")
   if not value.is_valid_int(): return "Attempts must be a positive integer."
   attempts = value.to_int()
  elif arg.begins_with("--seconds="):
   var value := arg.trim_prefix("--seconds=")
   if not value.is_valid_int(): return "Seconds must be a positive integer."
   seconds = value.to_int()
  elif arg.begins_with("--seed="):
   if not arg.trim_prefix("--seed=").is_valid_int(): return "Seed must be an integer."
   seed_value = arg.trim_prefix("--seed=").to_int()
  elif arg.begins_with("--character="): character_id = arg.trim_prefix("--character=")
  elif arg.begins_with("--theme="): theme_id = arg.trim_prefix("--theme=")
  elif arg.begins_with("--report="): output = arg.trim_prefix("--report=")
  elif arg != "--portable-bro": return "Unknown Playtest Bro argument: " + arg
  index += 1
 if attempts < 1 or seconds < 1: return "Attempts and seconds must each be positive."
 if character_id not in Run.RunPlan.Configuration.Profile.character_ids(): return "Unknown character: " + character_id
 if theme_id not in Run.RunPlan.Configuration.Profile.theme_ids(): return "Unknown theme: " + theme_id
 return ""

func _add_folder(folder: String) -> bool:
 if folder.is_empty() or not DirAccess.dir_exists_absolute(folder): return false
 var count := paths.size()
 for file in DirAccess.get_files_at(folder):
  if file.get_extension().to_lower() == "tres": paths.append(folder.path_join(file))
 return paths.size() > count

func run_trials() -> void:
 var exit_code := 0
 for index in paths.size():
  var path := paths[index]
  var loaded := Document.load_document(path)
  if loaded.document == null or loaded.document.spawn_position == null:
   var failure := {"source":path, "outcome":"load_error", "error":loaded.error if loaded.document == null else "Act needs a Spawn."}
   rows.append(failure)
   print("PLAYTEST_BRO_TRIAL | ", JSON.stringify(failure))
   exit_code = 2
   continue
  var cleared := false
  for attempt in attempts:
   var last_trial := index == paths.size() - 1 and attempt == attempts - 1
   var row := await _trial(path, loaded.document, attempt, last_trial)
   if closing:
    get_tree().quit()
    return
   rows.append(row)
   print("PLAYTEST_BRO_TRIAL | ", JSON.stringify(row))
   cleared = cleared or row.outcome == "cleared"
   if row.outcome == "load_error":
    exit_code = 2
    break
  if not cleared: exit_code = maxi(1, exit_code)
 if output.is_empty():
  output = "user://playtest_bro/%s-%d-%d.json" % [Time.get_datetime_string_from_system().replace(":", "-"), OS.get_process_id(), Time.get_ticks_usec()]
 var absolute := ProjectSettings.globalize_path(output)
 var error := DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
 var report: FileAccess
 if error == OK: report = FileAccess.open(absolute, FileAccess.WRITE)
 if report == null:
  _end("Could not write Bro's report to " + absolute, 2)
  return
 report.store_string(JSON.stringify({"character":character_id, "theme":theme_id, "seed":seed_value, "seconds_per_attempt":seconds, "trials":rows}, "  "))
 report.flush()
 if report.get_error() != OK:
  _end("Could not finish writing Bro's report to " + absolute, 2)
  return
 report.close()
 var lines := PackedStringArray()
 for row: Dictionary in rows:
  if row.outcome == "load_error":
   lines.append("%s — %s" % [row.source.get_file(), row.error])
  else:
   lines.append("%s · try %d · %s · %d / %d points · %.1fs" % [
    row.title, row.attempt, row.outcome.replace("_", " "), row.score, row.target, row.seconds])
 var wins := rows.filter(func(row): return row.outcome == "cleared").size()
 print("PLAYTEST_BRO_REPORT | ", absolute)
 var detail := "\n".join(lines.slice(0, 9))
 if lines.size() > 9: detail += "\nSee the report for all trials."
 _end("%d of %d trials cleared.\n%s\n\n%s" % [wins, rows.size(), detail, absolute], exit_code)

func _trial(path: String, document: Resource, attempt: int, last_trial: bool) -> Dictionary:
 var tree := get_tree()
 var player := Player.new()
 player.start_attempt(attempt, seed_value)
 var title: String = document.title
 if title.is_empty() or title == "Untitled Act": title = path.get_file().get_basename()
 var row := {"source":path, "title":title, "fingerprint":document.fingerprint(), "attempt":attempt + 1, "seed":seed_value, "outcome":"load_error"}
 game = Run.new()
 var config := Run.RunPlan.Configuration.new([path])
 config.single_act_test = true
 config.zone_count = 1
 config.selected_theme_ids = [theme_id]
 game.run_configuration = config
 game.character_id = character_id
 game.replay_seed = seed_value
 game.practice_mode = true
 status.text = "Playtest Bro · %s · preparing" % title
 add_child(game)
 var deadline := Time.get_ticks_msec() + 180000
 while not game.started and not closing:
  var message: String = game.last_source_error
  if message.is_empty() and is_instance_valid(game.library): message = game.library.error
  if not message.is_empty() or Time.get_ticks_msec() > deadline:
   row.error = message if not message.is_empty() else "Timed out loading the Act."
   await _close_game()
   return row
  await tree.process_frame
 if closing:
  await _close_game()
  return row
 row.seed = game.run_seed
 var delta := 1.0 / Engine.physics_ticks_per_second
 var ticks := 0
 var tick_limit := seconds * Engine.physics_ticks_per_second
 game.controls.virtual_enabled = true
 var strikes := [0]
 var steering := {"left":0, "right":0, "coast":0, "applied":0, "counter":0}
 for pad: PlaygroundFlipper in game.active.runtime.flippers:
  pad.shot_fired.connect(func(_point, _impulse, _fraction): strikes[0] += 1)
 var closest := INF
 while not game.finished and ticks < tick_limit and not closing:
  await tree.physics_frame
  if closing or game.finished: break
  if tree.paused and not is_instance_valid(game.transfer): continue
  ticks += 1
  # Sample the previous step after the normal input adapter and ball physics ran.
  var steer_hint := ""
  if not game.controls.input_blocked and not game.ball.serve_pending and not game.ball.freeze and not game.ball.on_ramp and not game.ball.in_loop:
   var axis: float = game.controls.steering
   var direction := "coast" if is_zero_approx(axis) else ("left" if axis < 0.0 else "right")
   steering[direction] += 1
   if not is_zero_approx(game.ball.steering_impulse_applied):
    steering.applied += 1
    if game.ball.steering_mode == "Counter": steering.counter += 1
   if ticks % 30 == 1:
    steer_hint = " · Coasting" if direction == "coast" else " · Steer %s %d%%" % [direction, roundi(100.0 * absf(axis))]
  player.play(game, delta)
  if game.exit_unlocked and not game.ball.serve_pending:
   closest = minf(closest, game.ball.position.distance_to(game.active.runtime.goal_ring.center))
  if ticks % 30 == 1:
   status.text = "Playtest Bro · %s · %d/%d\n%s%s" % [title, attempt + 1, attempts, player.intention, steer_hint]
 if closing:
  await _close_game()
  return row
 var won: bool = game.finished and not game.results.is_empty() and game.results[-1].cleared
 var outcome := "cleared" if won else ("failed" if game.finished else "time_limit")
 var summary: Dictionary = game.run_summary(won, outcome)
 var act: Dictionary = summary.acts[0]
 var steering_seconds := {}
 for key: String in steering: steering_seconds[key] = snappedf(steering[key] * delta, 0.01)
 row.merge({"outcome":outcome, "score":act.score, "target":act.target,
  "target_at":act.telemetry.target_ready_time_seconds, "goal_at":act.telemetry.goal_touched_time_seconds,
  "seconds":snappedf(ticks * delta, 0.01), "rings":game.rings_collected, "drains":act.drains,
  "flipper_hits":strikes[0], "plunges":player.launches, "manual_retries":player.retries, "steering_seconds":steering_seconds,
  "closest_lit_goal_px":closest if is_finite(closest) else null}, true)
 if last_trial and DisplayServer.get_name() != "headless":
  status.hide()
  await RenderingServer.frame_post_draw
  if not closing:
   var backdrop := TextureRect.new()
   backdrop.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
   backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
   backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
   backdrop.self_modulate = Color(0.48, 0.48, 0.48)
   backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
   add_child(backdrop)
   backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 await _close_game()
 return row

func _close_game() -> void:
 if is_instance_valid(game):
  await game.prepare_to_close()
  game.free()
  game = null
 get_tree().paused = false

func _end(message: String, code: int) -> void:
 status.hide()
 print("PLAYTEST_BRO | ", message)
 if DisplayServer.get_name() == "headless":
  get_tree().quit(code)
 else:
  var dialog := AcceptDialog.new()
  dialog.title = "Playtest Bro"
  dialog.dialog_text = message
  dialog.get_ok_button().text = "Close"
  overlay.add_child(dialog)
  dialog.confirmed.connect(func(): get_tree().quit())
  dialog.canceled.connect(func(): get_tree().quit())
  dialog.popup_centered()

func _notification(what: int) -> void:
 if what == NOTIFICATION_WM_CLOSE_REQUEST and not closing:
  closing = true
  if not is_instance_valid(game): get_tree().quit()

func _exit_tree() -> void:
 get_tree().auto_accept_quit = _previous_auto_quit
