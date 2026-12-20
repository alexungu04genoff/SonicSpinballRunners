extends Node3D
## Collisionless playback of custom Visual Lab characters at the real Ball.
const Emerl = preload("res://experiments/visual_lab/emerl/actor.gd")
const Marine = preload("res://experiments/visual_lab/marine/actor.gd")
const Chaos = preload("res://experiments/visual_lab/chaos/actor.gd")
const Assets = preload("res://experiments/visual_lab/runners_sonic_assets.gd")
const VictoryTurn = preload("res://scripts/prototype/victory_turn.gd")
var rig: Node3D
var clips: Array
var victories: Array
var curl_height: float
var spring_center: float
var clip_duration := 1.0
var chaos: Chaos
var animated := false
var elapsed := 0.0
var victory_hold := 0.0
var victory_duration := 0.0
var victory_index := -1
var source_radius := 1.0
var current_clip := ""

func prepare(id: String) -> bool:
 if id == "chaos":
  chaos = Chaos.new()
  chaos.gameplay = true
  add_child(chaos)
  chaos.configure(1, 0.68, 0.65)
  source_radius = Chaos.PLAY_RADIUS
  victories = Chaos.VICTORIES
  spring_center = 1.10
 elif id in ["marine", "emerl"]:
  var marine := id == "marine"
  rig = Marine.new() if marine else Emerl.new()
  add_child(rig)
  if not rig.prepare("res://assets/models/%s/motion.low.glb" % id): return false
  clips = Marine.CLIPS if marine else rig.clips
  victories = Marine.VICTORIES if marine else Emerl.VICTORIES
  # Authored spin pivot and maximum curl radius, in baked GLB units.
  curl_height = 0.473 if marine else 0.431
  spring_center = .485 if marine else .534
  source_radius = 0.403126 if marine else 0.375232
  _sample_rig("Spin Ball", 0.0, Assets.BOOST_SPEED)
 else:
  return false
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
 var clip := "Spin Ball" if rig else "Water sphere"
 var phase := 0.0
 if controller.motion in [&"loop", &"target_boost"] or presenter.specials.smash_remaining > 0.0:
  victory_hold = 0.0
 var celebrating := victory_hold > 0.0
 if celebrating:
  phase = clampf(1.0 - victory_hold / victory_duration, 0.0, 1.0)
  frame = VictoryTurn.basis(presenter.table.camera.global_basis, phase)
  clip = victories[victory_index]
  victory_hold = maxf(0.0, victory_hold - delta)
 elif controller.motion != &"":
  match controller.motion:
   &"spring":
    clip = "Dash Ring"
    frame = controller.spring_basis(presenter.table.camera, anchor, controller.motion_direction)
    anchor.y += controller.flight_lift(spring_center * radius / source_radius, controller.radius)
   &"target_boost", &"dash_panel", &"loop":
    clip = "Boost Run" if rig else "Tidal glide"
    var direction: Vector2 = presenter.specials.homing_direction if controller.motion == &"target_boost" else controller.motion_direction
    frame = controller.Presenter.flat_roll_frame(direction)
    if controller.motion == &"loop":
     var forward: Vector3 = -ball.track_frame.z if ball.track_speed >= 0.0 else ball.track_frame.z
     frame = Basis.looking_at(forward, ball.track_frame.y, true)
 var center := spring_center if clip == "Dash Ring" else source_radius
 if celebrating and controller.character == "marine":
  # Her raised knee lifts the silhouette above the spin pivot in all three poses.
  center = .516
 if rig:
  # The same axle drives the charge, shell and tucked model, even on rollback.
  presenter.rolling_mesh.visible = clip == "Spin Ball"
  if clip == "Spin Ball": frame = presenter.rolling_mesh.global_basis.orthonormalized()
  _sample_rig(clip, phase, controller.boost_speed, delta)
  rig.position = Vector3.DOWN * (curl_height if clip == "Spin Ball" else center)
 else:
  if clip != current_clip:
   current_clip = clip
   if clip == "Dash Ring": elapsed = delta
  var index := Chaos.Clip.IDLE if celebrating else Chaos.CLIPS.find(clip)
  var length: float = Chaos.LENGTHS[index]
  var time := fposmod(elapsed, length)
  if celebrating:
   time = phase * length
  elif index == Chaos.Clip.SPHERE:
   frame = presenter.spin_root.global_basis.orthonormalized()
   time = fposmod(presenter.energy_time, length)
  elif index == Chaos.Clip.GLIDE and controller.motion in [&"dash_panel", &"target_boost", &"loop"]:
   var cadence := Assets.BOOST_CYCLES_PER_SECOND * float(controller.boost_speed)
   if controller.motion == &"loop":
    cadence = Assets.DEFAULT_LOOP_CYCLES_PER_SECOND * float(controller.boost_speed) / Assets.BOOST_SPEED
   time = fposmod(elapsed * cadence, 1.0) * length
  chaos.sample(index, time, victory_index if celebrating else -1)
  chaos.position = Vector3.DOWN * center
 global_transform = Transform3D(frame.scaled(Vector3.ONE * radius / source_radius), anchor)

func _sample_rig(clip: String, phase: float, boost_speed: float, delta := 0.0) -> void:
 if current_clip != clip:
  current_clip = clip
  clip_duration = rig.play(clips.find(clip))
  # Include the launch frame just as the Runners AnimationPlayer does.
  elapsed = delta if clip == "Dash Ring" else 0.0
 var time := fposmod(elapsed, clip_duration)
 if clip == "Spin Ball":
  time = 0.0
 elif clip == "Boost Run":
  time = fposmod(elapsed * Assets.BOOST_CYCLES_PER_SECOND * boost_speed, 1.0) * clip_duration
 elif clip in victories:
  time = phase * clip_duration
 rig.sample(time)
 rig.basis = Basis.IDENTITY
