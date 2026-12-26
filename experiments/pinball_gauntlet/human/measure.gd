extends RefCounted
const Hands = preload("res://experiments/pinball_gauntlet/human/hands.gd")
const Exposure = preload("res://experiments/pinball_gauntlet/human/exposure.gd")
var exposure: RefCounted
var pressed := [false,false]
var current := [{},{}]

func begin(t: SceneTree) -> void:
 if t.row.profile != "original" and t.row.acts.is_empty():
  t.player = Hands.new(t.row.style)
  t.player.configure(t.row)
 t.obs.inputs = Hands.counters()
 if t.row.profile != "original": t.player.start_act(t.obs.inputs)
 exposure = Exposure.new()
 exposure.begin(t.game,t.obs)
 pressed = [false,false]
 current = [{},{}]
 for pad: PlaygroundFlipper in t.game.active.runtime.flippers:
  pad.shot_fired.connect(_shot.bind(0 if pad.side > 0 else 1,t.obs))

func _shot(_contact: Vector2, _impulse: Vector2, _fraction: float, side: int, obs: Dictionary) -> void:
 var cmd: Dictionary = current[side]
 if not cmd.is_empty() and cmd.shot == null: cmd.shot = obs.ticks

func observe(t: SceneTree) -> void:
 exposure.observe(t.game,t.obs)

func sent(t: SceneTree) -> void:
 var c: PlaygroundInput = t.game.controls
 var log: Dictionary = t.obs.inputs
 for i in 2:
  var down: bool = c.virtual_left if i == 0 else c.virtual_right
  if down and not pressed[i]:
   var side := "left" if i == 0 else "right"
   if t.row.profile == "original":
    var tick: int = t.obs.ticks - 1
    log.flips += 1
    log.delivered += 1
    current[i] = {"kind":"flip","seen":tick,"decided":tick,"delay":0,"due":tick,"delivered":tick,
     "side":side,"jitter":0,"error":"","hold":0,"shot":null,"predicted":null}
    if log.plans.size() < 1400: log.plans.append(current[i])
    else: log.dropped_logs += 1
   else:
    for j in range(log.plans.size()-1,-1,-1):
     var p: Dictionary = log.plans[j]
     if p.kind == "flip" and p.delivered == t.obs.ticks - 1:
      current[i] = p
      break
  if not down: current[i] = {}
  elif t.row.profile == "original": current[i].hold += 1
  pressed[i] = down

func record(t: SceneTree) -> void:
 if t.row.profile != "original": t.player.clear_inputs()
 exposure.record(t.game,t.obs)
