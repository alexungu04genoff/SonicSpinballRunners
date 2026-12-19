extends SceneTree
## Real Scorecraft events with a minimal run owner; no rendering or bakes required.
const Sounds = preload("res://scripts/prototype/score_sounds.gd")
var failures := 0
var checks := 0

class RunStub extends Node:
 signal completed(result: Dictionary)
 var scorecraft := Scorecraft.new()
 var started := true
 var closing := false
 var drafting := false
 var transfer: Node
 var exit_unlocked := false
 var ball_number := 1
 var active_sequence := 0
 func _ready() -> void: add_child(scorecraft)

func _initialize() -> void: run.call_deferred()

func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else: failures += 1; push_error("FAIL | " + label)

func has_cue(sounds: Node, cue: String) -> bool:
 return sounds.players.any(func(player): return player.playing and player.stream == Sounds.CUES[cue])

func run() -> void:
 var game := RunStub.new()
 root.add_child(game)
 var sounds := Sounds.new()
 sounds.game = game
 game.add_child(sounds)
 sounds.set_process(false)
 sounds._play("ring")
 sounds._play("act", true)
 check(not sounds.enabled and sounds.last_ticks.is_empty() and not sounds.status_player.playing, "Fresh voices ignore scoring and status cues until enabled")
 sounds.enabled = true
 for cue: String in Sounds.CUES:
  var stream: AudioStreamWAV = Sounds.CUES[cue]
  check(stream.get_length() > 0.05 and stream.get_length() < 3.0 and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, cue + " imports as a finite one-shot")
 var score := game.scorecraft.award_ring("one")
 game.scorecraft.award_ring("two")
 check(score == 15 and has_cue(sounds, "ring") and not has_cue(sounds, "ring_b"), "Rapid rings retain scoring and throttle only their sound")
 game.scorecraft.award_mechanic(&"enemy", "enemy", 200)
 check(has_cue(sounds, "enemy"), "Ring cooldown never suppresses enemy destruction")
 sounds.last_ticks["ring"] -= 66
 game.scorecraft.award_ring("three")
 check(has_cue(sounds, "ring_b"), "Accepted ring sounds alternate original variants")
 game.scorecraft.award_mechanic(&"spinner_tick", "spinner", 5)
 game.scorecraft.award_rack()
 check(has_cue(sounds, "score") and has_cue(sounds, "feature"), "Ticks and feature completion use distinct cues")
 sounds.enabled = false
 sounds.enabled = true
 sounds.last_ticks.clear()
 game.scorecraft.award_mechanic(&"loop", "loop", 500)
 game.scorecraft.award_mechanic(&"score_chute", "ramp", 25)
 check(has_cue(sounds, "feature") and has_cue(sounds, "score"), "Loop completion and ramp scoring retain audio feedback")
 game.exit_unlocked = true
 sounds._process(0.0)
 check(sounds.status_player.stream == Sounds.CUES.unlock and sounds.status_player.playing, "Goal readiness uses a reserved status voice")
 for i in 20:
  sounds.last_ticks.clear()
  game.scorecraft.award_ring(str(i))
 check(sounds.players.size() == 8 and sounds.get_child_count() == 9 and sounds.status_player.stream == Sounds.CUES.unlock, "Bursts keep bounded voices and preserve goal feedback")
 sounds.enabled = false
 game.scorecraft.award_mechanic(&"enemy", "muted", 200)
 check(sounds.players.all(func(player): return not player.playing) and not sounds.status_player.playing, "Mute stops active voices and suppresses new ones")
 sounds.enabled = true
 sounds.last_ticks.clear()
 paused = true
 game.scorecraft.award_ring("paused")
 check(not has_cue(sounds, "ring") and not has_cue(sounds, "ring_b"), "Paused gameplay cannot start scoring audio")
 paused = false
 game.drafting = true
 game.scorecraft.award_ring("draft")
 check(not has_cue(sounds, "ring") and not has_cue(sounds, "ring_b"), "Buddy draft cannot start scoring audio")
 game.drafting = false
 game.ball_number += 1
 sounds._process(0.0)
 check(sounds.status_player.stream == Sounds.CUES.drain, "A spent Ball plays retry feedback")
 game.active_sequence += 1
 game.exit_unlocked = false
 sounds._process(0.0)
 check(sounds.status_player.stream == Sounds.CUES.act, "A new Act plays checkpoint feedback")
 paused = true
 game.completed.emit({"won": true})
 sounds._process(0.0)
 check(sounds.completed and sounds.status_player.stream == Sounds.CUES.win and sounds.status_player.can_process(), "Victory plays through results pause without a duplicate drain")
 game.completed.emit({"won": false})
 check(sounds.status_player.stream == Sounds.CUES.win, "Duplicate completion cannot replace the result cue")
 paused = false
 var observation: WeakRef = weakref(sounds)
 var last_voice: WeakRef = weakref(sounds.status_player.get_stream_playback())
 game.free()
 check(observation.get_ref() == null, "Run teardown releases all audio ownership")
 # Audio mixing runs on wall time even when the headless test uses fixed frames.
 var deadline := Time.get_ticks_msec() + 1000
 while last_voice.get_ref() != null and Time.get_ticks_msec() < deadline:
  OS.delay_msec(5)
  await process_frame
 check(last_voice.get_ref() == null, "The mixer retires the final voice after teardown")
 await process_frame
 await process_frame
 print("PROTOTYPE_SOUNDS | %d checks, %d failures" % [checks, failures])
 quit(1 if failures else 0)
