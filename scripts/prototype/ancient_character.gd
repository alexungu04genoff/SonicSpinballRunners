extends Node3D
## Collisionless playback of the existing Emerl and Chaos studies at the real Ball.
const Emerl = preload("res://experiments/visual_lab/emerl/actor.gd")
const Chaos = preload("res://experiments/visual_lab/chaos/actor.gd")
const VictoryTurn = preload("res://scripts/prototype/victory_turn.gd")
var emerl: Emerl
var chaos: Chaos
var animated := false
var elapsed := 0.0
var victory_hold := 0.0
var victory_duration := 0.0
var victory_index := -1
var source_radius := 1.0
var current_clip := ""

func prepare(id: String) -> bool:
 if id == "emerl":
  emerl = Emerl.new()
  add_child(emerl)
  if not emerl.prepare(): return false
  emerl.play(emerl.clips.find("Spin Ball"))
  # Maximum authored curl radius over a full turn, in baked GLB units.
  source_radius = 0.375232
 else:
  chaos = Chaos.new()
  add_child(chaos)
  chaos.configure(1, 0.68, 0.65)
  source_radius = Chaos.RADIUS
 animated = source_radius > 0.0
 return animated

func celebrate(duration: float) -> void:
 victory_index = (victory_index + 1) % 3
 victory_duration = duration
 victory_hold = duration

func advance_on_ball(controller: Node, delta: float) -> void:
 elapsed += delta
 var presenter: Node3D = controller.presenter
 var ball: PlaygroundBall = presenter.ball
 var frame := Basis.IDENTITY
 var anchor: Vector3 = presenter.spin_root.global_position
 var radius: float = controller.radius * float(controller.settings.model)
 var clip := "Spin Ball" if emerl else "Water sphere"
 var phase := 0.0
 if controller.motion in [&"loop", &"target_boost"] or presenter.specials.smash_remaining > 0.0:
  victory_hold = 0.0
 if victory_hold > 0.0:
  phase = clampf(1.0 - victory_hold / victory_duration, 0.0, 1.0)
  frame = VictoryTurn.basis(presenter.table.camera.global_basis, phase)
  clip = Emerl.VICTORIES[victory_index] if emerl else ["Idle", "Tidal glide", "Stretch strike"][victory_index]
  victory_hold = maxf(0.0, victory_hold - delta)
 elif controller.motion != &"":
  match controller.motion:
   &"spring":
    clip = "Dash Ring" if emerl else "Tidal glide"
    frame = controller.spring_basis(presenter.table.camera, anchor, controller.motion_direction)
   &"target_boost", &"dash_panel", &"loop":
    clip = "Boost Run" if emerl else "Tidal glide"
    var direction: Vector2 = presenter.specials.homing_direction if controller.motion == &"target_boost" else controller.motion_direction
    frame = controller.Presenter.flat_roll_frame(direction)
    if controller.motion == &"loop":
     var forward: Vector3 = -ball.track_frame.z if ball.track_speed >= 0.0 else ball.track_frame.z
     frame = Basis.looking_at(forward, ball.track_frame.y, true)
 elif ball.serve_pending:
  clip = "Battle Idle" if emerl else "Idle"
  frame = controller.Presenter.flat_roll_frame(Vector2.UP)
 elif emerl:
  frame = controller.Presenter.flat_roll_frame(presenter.roll_heading)
 if emerl:
  _sample_emerl(clip, phase, controller.boost_speed)
  # The baked curl revolves around Y=.431. Upright clips keep their original floor.
  emerl.position = Vector3(0, -0.431 if clip == "Spin Ball" else -source_radius, 0)
 else:
  var index := ["Idle", "Tidal glide", "Stretch strike", "Gather into ball", "Water sphere"].find(clip)
  chaos.sample(index, phase * Chaos.LENGTHS[index] if victory_hold > 0.0 else fposmod(elapsed, Chaos.LENGTHS[index]))
  chaos.position = -chaos.ball.position if clip == "Water sphere" else Vector3.DOWN * source_radius
 global_transform = Transform3D(frame.scaled(Vector3.ONE * radius / source_radius), anchor)

func _sample_emerl(clip: String, phase: float, boost_speed: float) -> void:
 if current_clip != clip:
  current_clip = clip
  emerl.play(emerl.clips.find(clip))
  elapsed = 0.0
 var time := fposmod(elapsed, emerl.duration)
 if clip == "Boost Run":
  time = fposmod(elapsed * emerl.Assets.BOOST_CYCLES_PER_SECOND * boost_speed, 1.0) * emerl.duration
 elif clip in Emerl.VICTORIES:
  time = phase * emerl.duration
 emerl.sample(time)
 emerl.basis = Basis.IDENTITY
