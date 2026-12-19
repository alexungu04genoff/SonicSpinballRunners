extends SceneTree
## Real single-Act Prototype audio review. Run visibly on the non-primary screen.
## --headless also checks integration, but cannot produce an audible capture.
const Session = preload("res://scripts/prototype/session.gd")
const Sounds = preload("res://scripts/prototype/score_sounds.gd")
var failures := 0
var checks := 0

func _initialize() -> void: run.call_deferred()

func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else: failures += 1; push_error("FAIL | " + label)

func wait_audio(seconds: float) -> void:
 await create_timer(seconds).timeout

func check_preferences() -> void:
 var path := "user://sound-options-%d.cfg" % Time.get_ticks_usec()
 var partial := ConfigFile.new()
 partial.set_value("player", "character", "sonic")
 for profile: String in ["fresh", "missing key", "saved on", "saved off"]:
  if profile == "missing key": partial.save(path)
  var menu := Session.new()
  menu.settings_path = path
  root.add_child(menu)
  var option: CheckButton
  for child in menu.setup_menu.advanced.options.get_children():
   if child is CheckButton and child.text == "Sound effects": option = child
  var expected := profile == "saved on"
  check(menu.sound_enabled == expected and option != null and option.button_pressed == expected, "Sound effects setting matches %s profile" % profile)
  if option != null and profile in ["missing key", "saved on"]: option.button_pressed = not expected
  menu.free()
 DirAccess.remove_absolute(path)

func run() -> void:
 check_preferences()
 var session := Session.new()
 session.settings_path = "user://runners-sfx-review.cfg"
 session.archive_directory = "user://telemetry/runs/_validation/runners_sfx"
 session.configure_act_test("res://data/acts/Experiments/Lockbox.tres")
 session.sound_enabled = true
 root.add_child(session)
 await session.start_run()
 var deadline := Time.get_ticks_msec() + 120000
 while not session.game.started and session.state != "error" and Time.get_ticks_msec() < deadline:
  await process_frame
 var game: Node = session.game
 check(game.started, "Real Play Act session starts with sound enabled")
 if not game.started:
  await session._close_run("test_failed")
  session.free()
  quit(1)
  return
 game.set_physics_process(false)
 game.ball.freeze = true
 game.ball.serve_pending = false
 game.ball._teleport_pending = false
 game.ring_field.set_physics_process(false)
 var sounds: Node
 for child: Node in game.get_children():
  if child.get_script() == Sounds: sounds = child
 check(sounds != null and sounds.enabled and game.sound_effects_enabled, "Opt-in enables the Runners audio player and weather sounds")
 var recorder := AudioEffectRecord.new()
 AudioServer.add_bus_effect(0, recorder)
 recorder.set_recording_active(true)
 await wait_audio(0.4)
 game._on_ring_collected(game.ball.position)
 await wait_audio(0.15)
 game._on_ring_collected(game.ball.position)
 check(game.score == 32, "Two ring events score normally during playback")
 await wait_audio(1.3)
 game.scorecraft.award_mechanic(&"enemy", "audio_review_enemy", 200)
 await wait_audio(1.0)
 for item: Dictionary in game.active.runtime.objects:
  if item.body.has_meta("bumper"):
   game._on_bumper_hit(item.body)
   break
 await wait_audio(0.8)
 for i in 3:
  game.scorecraft.award_mechanic(&"spinner_tick", "audio_review_tick", 5)
  await wait_audio(0.15)
 game.scorecraft.award_rack()
 await wait_audio(1.0)
 game.scorecraft.award_mechanic(&"lane_set", "audio_review_finish", 1000)
 await wait_audio(1.8)
 check(game.exit_unlocked and sounds.status_player.stream == Sounds.CUES.unlock, "Actual score target triggers goal-ready audio")
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://test-results/runners-sfx-gameplay.png")
 var goal: Node3D = game.active.runtime.goal_ring
 game._observe_authored_motion(goal.center - Vector2(40, 0), goal.center + Vector2(40, 0))
 await wait_audio(0.1)
 check(game.finished and session.state == "results" and sounds.status_player.stream == Sounds.CUES.win, "Goal contact plays victory on the real paused Results screen")
 await wait_audio(2.3)
 recorder.set_recording_active(false)
 if DisplayServer.get_name() != "headless":
  var recording := recorder.get_recording()
  check(recording != null and not recording.data.is_empty(), "Master bus produces a review recording")
  if recording != null: recording.save_to_wav("res://test-results/runners-sfx-review.wav")
 AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
 await session._close_run("test_finished")
 session.free()
 paused = false
 await process_frame
 await process_frame
 print("RUNNERS_SFX_PLAYTEST | %d checks, %d failures" % [checks, failures])
 quit(1 if failures else 0)
