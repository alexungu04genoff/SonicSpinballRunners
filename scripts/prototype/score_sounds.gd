extends Node
## Sonic Runners one-shots. Presentation consumes score/state, never awards it.
const CUES := {
 "ring": preload("res://assets/audio/runners/ring_a.wav"),
 "ring_b": preload("res://assets/audio/runners/ring_b.wav"),
 "enemy": preload("res://assets/audio/runners/enemy.wav"),
 "bumper": preload("res://assets/audio/runners/bumper.wav"),
 "score": preload("res://assets/audio/runners/score.wav"),
 "feature": preload("res://assets/audio/runners/feature.wav"),
 "unlock": preload("res://assets/audio/runners/unlock.wav"),
 "drain": preload("res://assets/audio/runners/drain.wav"),
 "act": preload("res://assets/audio/runners/act.wav"),
 "win": preload("res://assets/audio/runners/win.wav"),
}
const COOLDOWNS := {"ring": 65, "enemy": 80, "bumper": 65, "score": 100, "feature": 120}
const LEVELS := {"ring": -18.0, "ring_b": -18.0, "enemy": -14.0, "bumper": -20.0,
 "score": -25.0, "feature": -19.0, "unlock": -16.0, "drain": -18.0, "act": -17.0, "win": -17.0}
var game: Node
var enabled := false:
 set(value):
  enabled = value
  if not enabled:
   for player: AudioStreamPlayer in players: player.stop()
   if is_instance_valid(status_player): status_player.stop()
var players: Array[AudioStreamPlayer] = []
var status_player: AudioStreamPlayer
var last_ticks: Dictionary = {}
var next_voice := 0
var next_ring := false
var previous_unlocked := false
var previous_ball := 1
var previous_act := 0
var completed := false

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 for i in 8:
  var player := AudioStreamPlayer.new()
  player.process_mode = Node.PROCESS_MODE_PAUSABLE
  add_child(player)
  players.append(player)
 # Run results pause the tree; their cue must still play to completion.
 status_player = AudioStreamPlayer.new()
 add_child(status_player)
 previous_unlocked = game.exit_unlocked
 previous_ball = game.ball_number
 previous_act = game.active_sequence
 if is_instance_valid(game.scorecraft): game.scorecraft.score_awarded.connect(_on_award)
 game.completed.connect(_on_completed)

func _play(cue: String, status := false) -> void:
 if not enabled: return
 var now := Time.get_ticks_msec()
 if now - int(last_ticks.get(cue, -10000)) < int(COOLDOWNS.get(cue, 0)): return
 last_ticks[cue] = now
 if cue == "ring":
  cue = "ring_b" if next_ring else "ring"
  next_ring = not next_ring
 var player := status_player
 if not status:
  player = players[next_voice]
  for offset in players.size():
   var index := (next_voice + offset) % players.size()
   if not players[index].playing:
    player = players[index]
    next_voice = index
    break
  next_voice = (next_voice + 1) % players.size()
 player.stream = CUES[cue]
 player.volume_db = LEVELS[cue]
 player.play()

func _on_award(details: Dictionary) -> void:
 if completed or not game.started or game.closing or game.drafting or get_tree().paused: return
 if is_instance_valid(game.transfer): return
 match String(details.kind):
  "ring": _play("ring")
  "enemy": _play("enemy")
  "bumper": _play("bumper")
  "ring_rack", "switch_bank", "spinner_goal", "lane_set", "loop": _play("feature")
  _: _play("score")

func _on_completed(result: Dictionary) -> void:
 if completed or game.closing: return
 completed = true
 for player: AudioStreamPlayer in players: player.stop()
 _play("win" if result.won else "drain", true)

func _process(_delta: float) -> void:
 if completed or not game.started or game.closing or get_tree().paused: return
 if game.ball_number > previous_ball:
  _play("drain", true)
 elif game.active_sequence > previous_act:
  _play("act", true)
 elif game.exit_unlocked and not previous_unlocked:
  _play("unlock", true)
 previous_unlocked = game.exit_unlocked
 previous_ball = game.ball_number
 previous_act = game.active_sequence
