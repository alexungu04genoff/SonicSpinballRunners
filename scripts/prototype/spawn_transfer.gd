extends Node
## Presentation-only checkpoint travel; the run owns the inert physics ball.
signal arrived
const SageActor = preload("res://experiments/visual_lab/sage/actor.gd")
const Chaos = preload("res://experiments/visual_lab/chaos/actor.gd")
var game: Node
var proxy: Node3D
var start := Vector2.ZERO
var destination := Vector2.ZERO
var elapsed := 0.0
var drain := false
var upright_roll: MeshInstance3D
var trailing_tails: MeshInstance3D
var cyber_ball: SageActor
var water: Chaos
var start_energy_time := 0.0
var start_roll_angle := 0.0
var start_tail_time := 0.0
var guest_visual: Node3D
var guest_axle: Node3D
const DURATION := 1.25

func begin(owner_game: Node, target: Vector2, drained: bool) -> void:
 game = owner_game
 start = game.ball.position
 destination = target
 drain = drained
 process_mode = Node.PROCESS_MODE_PAUSABLE
 var pose = game.combo_celebration.character_pose
 pose.restore_ball()
 pose._stop_motion()
 pose._process(0.0)
 pose.finish_shell_fade()
 start_roll_angle = game.character.roll_angle
 start_energy_time = game.character.energy_time
 proxy = Node3D.new() if pose.sage or pose.guest else game.character.spin_root.duplicate()
 game.presentation.add_child(proxy)
 if pose.character != "eggman":
  var heading: Vector2 = game.character.roll_heading
  if not drain and not start.is_equal_approx(destination): heading = start.direction_to(destination)
  proxy.basis = game.character.flat_roll_frame(heading)
 if pose.character == "chaos":
  water = Chaos.new()
  water.gameplay = true
  proxy.add_child(water)
  water.configure(1, .68, .65)
  water.scale = pose.guest.scale
  water.position = Vector3.DOWN * Chaos.PLAY_RADIUS * water.scale.y
  guest_visual = water
 elif pose.guest:
  guest_visual = pose.guest_snapshot()
  if pose.character == "eggman":
   proxy.add_child(guest_visual)
  else:
   guest_axle = Node3D.new()
   proxy.add_child(guest_axle)
   guest_axle.add_child(guest_visual)
   if pose.guest.rig:
    # Strip the captured heading and roll so the transfer can replay both.
    guest_visual.basis = Basis.IDENTITY.scaled(guest_visual.scale)
    var shell := MeshInstance3D.new()
    shell.mesh = game.character.rolling_mesh.mesh
    shell.material_override = game.character.spin_surface
    shell.transparency = 1.0 - float(pose.settings.opacity)
    shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    guest_axle.add_child(shell)
 elif pose.sage:
  cyber_ball = SageActor.new()
  proxy.add_child(cyber_ball)
  cyber_ball.prepare_ball()
  cyber_ball.play(SageActor.BALL)
  cyber_ball.scale = Vector3.ONE * float(pose.radius) / cyber_ball.ball_radius
  cyber_ball.shell.set_shader_parameter("opacity", pose.sage.shell.get_shader_parameter("opacity"))
 elif preload("res://experiments/visual_lab/runners_sonic_assets.gd").CURLS.has(game.character.character_id):
  upright_roll = proxy.get_child(game.character.rolling_mesh.get_index())
  if game.character.character_id == "tails":
   trailing_tails = proxy.get_node_or_null("TrailingTails")
   start_tail_time = game.combo_celebration.character_pose.tail_time
 game.character.hide()
 _draw(0.0)

func _process(delta: float) -> void:
 elapsed = minf(elapsed + delta, DURATION)
 _draw(elapsed / DURATION)
 if elapsed >= DURATION:
  set_process(false)
  proxy.queue_free()
  proxy = null
  game.character.show()
  arrived.emit()
  queue_free()

func _draw(progress: float) -> void:
 var point := start
 var size := 1.0
 var lift := 0.0
 if drain:
  # Shrink completely before moving the inert body. Never sweep through geometry.
  if progress < 0.35: size = 1.0 - smoothstep(0.0, 0.35, progress)
  else:
   point = destination
   size = smoothstep(0.65, 1.0, progress)
 else:
  point = start.lerp(destination, smoothstep(0.0, 1.0, progress))
  lift = sin(progress * PI) * game.ball.radius * TablePresentation.SCALE * 3.0
 game.ball.position = point
 proxy.position = TablePresentation.map_point(point, game.presentation.ball_height() + lift)
 proxy.scale = Vector3.ONE * maxf(0.001, size)
 proxy.visible = size > 0.001
 var angle := start_roll_angle + progress * TAU * float(game.character.roll_speed_scale)
 if water or cyber_ball:
  var clock: float = start_energy_time + elapsed * game.character.energy_rate(0.0)
  if not drain: clock += minf(start.distance_to(destination) / game.ball.radius, 36.0 * DURATION) * smoothstep(0.0, 1.0, progress) / 24.0
  game.character.energy_time = clock
  if water: water.sample(Chaos.Clip.SPHERE, fposmod(clock, Chaos.LENGTHS[Chaos.Clip.SPHERE]))
  else: cyber_ball.sample(clock)
 elif guest_axle:
  guest_axle.rotation.x = angle
 elif upright_roll:
  upright_roll.basis = Basis(Vector3.RIGHT, angle)
  if trailing_tails: preload("res://experiments/visual_lab/runners_sonic_assets.gd").sample_roll_tails(trailing_tails, start_tail_time + elapsed)
 elif not guest_visual:
  proxy.rotation.z = progress * TAU

func _exit_tree() -> void:
 if is_instance_valid(proxy): proxy.queue_free()
