extends MeshInstance3D
## Collisionless character animations at the live Ball.
const Assets = preload("res://experiments/visual_lab/runners_sonic_assets.gd")
const Motion = preload("res://experiments/visual_lab/runner_motion.gd")
const LEGACY_POSE := "res://experiments/visual_lab/local/runtime/sonic_sa1_combo.glb"
const Presenter = preload("res://experiments/visual_lab/sonic_presenter.gd")
const ShellFade = preload("res://experiments/visual_lab/round_shell_fade.gd")
const Sage = preload("res://experiments/visual_lab/sage/gameplay_actor.gd")
const LabCharacter = preload("res://scripts/prototype/lab_character.gd")
const Eggmobile = preload("res://experiments/character_reels/eggmobile_presenter.gd")
const FLIGHT_TURN := PI / 6.0
const VictoryTurn = preload("res://scripts/prototype/victory_turn.gd")
const DEFAULTS := {"model": 1.0, "ball": 1.0, "blur": 1.0, "speed": Presenter.RUNNERS_ROLL_SPEED, "opacity": 0.45}
var settings := DEFAULTS.duplicate()
var boost_speed := Assets.BOOST_SPEED
var presenter: Node3D
var radius: float
var tricks: Array[Mesh] = []
var trick_index := -1
var runners_roll: MeshInstance3D
var trailing_tails: MeshInstance3D
var tail_time := 0.0
var original_shadow: GeometryInstance3D.ShadowCastingSetting
var character := ""
var sets := {}
var sonic_fallback: Mesh
var motion_rig: Node3D
var motion_player: AnimationPlayer
var motion_fit := {}
var motion_center := Vector3.ZERO
var source_radius := 1.0
var motion: StringName = &""
var motion_direction := Vector2.UP
var boost_remaining := 0.0
var launch_serial := 0
var flight_heading := Vector2.RIGHT
var flying: bool:
 get: return motion == &"flight"
var inspecting := false
var shell_fade := ShellFade.new()
var action_shell: MeshInstance3D
var sage: Sage
var guest: Node3D

func prepare(actor: Node3D, fallback: Texture2D, path := Assets.SONIC_POSES) -> void:
 presenter = actor
 radius = presenter.ball.radius * TablePresentation.SCALE
 set_process(false)
 set_physics_process(false)
 if path == Assets.SONIC_POSES:
  var legacy := Assets.static_meshes(LEGACY_POSE)
  if legacy.size() == 1: sonic_fallback = legacy.values()[0]
 if sonic_fallback == null:
  var material := StandardMaterial3D.new()
  material.albedo_texture = fallback
  material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
  material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
  var quad := QuadMesh.new()
  quad.material = material
  sonic_fallback = quad
 mesh = sonic_fallback
 cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 hide()
 if path != Assets.SONIC_POSES and not FileAccess.file_exists(path): return
 action_shell = MeshInstance3D.new()
 action_shell.name = "ActionTransitionShell"
 action_shell.mesh = presenter.rolling_mesh.mesh
 action_shell.material_override = presenter.spin_surface
 action_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 action_shell.hide()
 presenter.add_child(action_shell)
 original_shadow = presenter.rolling_mesh.cast_shadow
 presenter.specials.character_changed.connect(_select_roll)
 presenter.specials.flight_started.connect(_start_flight)
 presenter.specials.flight_ended.connect(_end_flight)
 presenter.specials.homing_started.connect(_start_target_boost)
 presenter.specials.homing_ended.connect(_end_target_boost)
 presenter.specials.smash_started.connect(_start_smash)
 presenter.specials.smash_diving.connect(_dive_smash)
 presenter.specials.smash_ended.connect(_stop_motion)
 presenter.ball.traversal_launched.connect(_on_traversal_launch)
 presenter.ball.loop_changed.connect(_on_loop_changed)
 presenter.ball.reposition_requested.connect(_stop_motion)
 _select_roll(presenter.character_id, path)

func _select_roll(id: String, sonic_path := Assets.SONIC_POSES) -> void:
 restore_ball()
 if is_instance_valid(runners_roll): runners_roll.hide()
 _stop_motion()
 if sage:
  sage.victory_hold = 0.0
  sage.hide()
 if guest:
  guest.victory_hold = 0.0
  guest.hide()
 if trailing_tails: trailing_tails.hide()
 if id == "sage" and not sets.has(id):
  var actor := Sage.new()
  actor.name = "SagePresentation"
  presenter.add_child(actor)
  actor.prepare_gameplay()
  var sage_settings := DEFAULTS.duplicate()
  sage_settings.opacity = Sage.CORE_OPACITY
  sets[id] = {"sage": actor, "settings": sage_settings}
 elif id in ["emerl", "marine", "chaos", "eggman"] and not sets.has(id):
  var actor: Node3D = Eggmobile.new() if id == "eggman" else LabCharacter.new()
  actor.name = id.capitalize() + "Presentation"
  presenter.add_child(actor)
  var loaded: bool = actor.setup(presenter.specials.game, "res://assets/models/guests", self) if id == "eggman" else actor.prepare(id)
  if loaded: sets[id] = {"guest": actor, "settings": DEFAULTS.duplicate()}
  else: actor.queue_free()
 elif Assets.BOOST.has(id) and not sets.has(id):
  sets[id] = _load_character(id, sonic_path)
 character = id
 var selected: Dictionary = sets.get(id, {})
 sage = selected.get("sage")
 guest = selected.get("guest")
 if sage: sage.play(Sage.BALL)
 var markings: Texture2D = selected.get("shell_markings")
 presenter.spin_surface.set_shader_parameter("use_shell_markings", markings != null)
 presenter.spin_surface.set_shader_parameter("runners_shell", markings)
 runners_roll = selected.get("roll")
 trailing_tails = selected.get("trailing_tails")
 motion_rig = selected.get("motion_rig")
 motion_player = selected.get("motion_player")
 motion_fit = selected.get("motion_fit", {})
 tricks.assign(selected.get("tricks", []))
 settings = selected.get("settings", DEFAULTS.duplicate())
 trick_index = selected.get("trick_index", -1)
 mesh = tricks[maxi(trick_index, 0)] if not tricks.is_empty() else sonic_fallback
 if runners_roll: runners_roll.show()
 set_process(runners_roll != null or sage != null or guest != null)
 _apply_roll_settings()
 _sync_visibility(false)

func _load_character(id: String, sonic_path: String) -> Dictionary:
 var poses := {}
 if Assets.CURLS.has(id):
  var path := sonic_path if id == "sonic" else Assets.poses_path(id)
  poses = Assets.load_set(path, presenter.spin_surface, id)
  if poses.is_empty(): return poses
  presenter.rolling_mesh.add_child(poses.roll)
  poses.trick_index = -1
  poses.motion_fit = poses.roll.mesh.get_meta("bake", {})
  if id == "tails": presenter.spin_root.add_child(poses.trailing_tails)
 if not poses.has("motion_fit"): return poses
 poses.settings = DEFAULTS.duplicate()
 var rig := Assets.animated_scene(id)
 if not rig: return poses
 var player: AnimationPlayer = rig.find_child("AnimationPlayer", true, false)
 if not player:
  rig.free()
  return poses
 var pivot := Node3D.new()
 pivot.name = "%sMotion" % id.capitalize()
 pivot.hide()
 presenter.add_child(pivot)
 pivot.add_child(rig)
 player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 poses.motion_rig = pivot
 poses.motion_player = player
 if id == "espio": Motion.complete_espio_turn(player, poses.motion_fit)
 if id == "silver": poses.esp = _create_esp(rig, pivot)
 return poses

func _create_esp(rig: Node3D, pivot: Node3D) -> Dictionary:
 var rim := ShaderMaterial.new()
 rim.shader = preload("res://experiments/visual_lab/psychokinesis.gdshader")
 rim.set_shader_parameter("tint", Presenter.ESP_COLOR)
 var glow := rim.duplicate() as ShaderMaterial
 glow.set_shader_parameter("palm", true)
 var sk := rig.find_child("Skeleton3D", true, false) as Skeleton3D
 var hands := {}
 for side: String in ["L", "R"]:
  var light := MeshInstance3D.new()
  light.mesh = QuadMesh.new()
  light.material_override = glow
  light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  pivot.add_child(light)
  hands[sk.find_bone("Middle1_" + side)] = light
 return {"rim": rim, "glow": glow, "skin": rig.find_children("*", "MeshInstance3D", true, false)[0],
  "skeleton": sk, "hands": hands}

func _place_esp(camera: Camera3D) -> void:
 var esp: Dictionary = sets.silver.esp
 esp.skin.material_overlay = esp.rim if flying else null
 for light: MeshInstance3D in esp.hands.values(): light.visible = flying
 if not flying: return
 esp.rim.set_shader_parameter("phase", presenter._pose_time)
 esp.glow.set_shader_parameter("phase", presenter._pose_time)
 var sk: Skeleton3D = esp.skeleton
 var view := camera.global_basis.orthonormalized()
 for index: int in esp.hands:
  var at := sk.to_global(sk.get_bone_global_pose(index).origin)
  esp.hands[index].global_transform = Transform3D(view.scaled(Vector3.ONE * radius * .53), at + view.z * radius * .19)

func _apply_roll_settings() -> void:
 var sphere: SphereMesh = presenter.rolling_mesh.mesh
 sphere.radius = radius * float(settings.ball)
 sphere.height = sphere.radius * 2.0
 presenter.trail.silhouette_scale = float(settings.ball)
 presenter.roll_speed_scale = float(settings.speed) if Presenter.uses_upright_roll(character) else 1.0
 if runners_roll or character in ["marine", "emerl"]:
  var shell_scale := float(settings.ball) if float(settings.opacity) > 0.0 else 0.0
  presenter.trail.silhouette_scale = maxf(float(settings.model), shell_scale)
  if runners_roll: runners_roll.scale = Vector3.ONE * radius * float(settings.model)
  if trailing_tails: trailing_tails.scale = runners_roll.scale
  presenter.rolling_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  presenter.rolling_mesh.transparency = 1.0 - float(settings.opacity)
  _process(0.0)
 else:
  presenter.rolling_mesh.transparency = 0.0
  presenter.rolling_mesh.cast_shadow = original_shadow

func boost_stride_scale() -> float:
 return 2.0 if motion == &"target_boost" and presenter.specials.windup_remaining > 0.0 else 1.0

func _process(delta: float) -> void:
 var elapsed := delta if is_inside_tree() and not get_tree().paused else 0.0
 if runners_roll or character in ["marine", "emerl"]:
  var ball: PlaygroundBall = presenter.ball
  var speed: float = absf(ball.track_speed) if ball.has_track_frame and not ball.serve_pending else presenter.roll_velocity().length()
  var exposure := smoothstep(5.0, 32.0, speed / ball.radius) * float(settings.blur)
  if runners_roll: runners_roll.set_instance_shader_parameter("roll_exposure", exposure)
  presenter.rolling_mesh.set_instance_shader_parameter("roll_exposure", exposure)
 if guest:
  if not inspecting: guest.advance_on_ball(self, elapsed * boost_stride_scale())
  return
 if sage:
  if not inspecting: sage.advance_on_ball(self, elapsed)
  return
 if shell_fade.elapsed < ShellFade.DURATION:
  shell_fade.advance(elapsed)
  _draw_shell()
 if trailing_tails and trailing_tails.visible:
  tail_time = fposmod(tail_time + elapsed, Assets.TAIL_WEAVE_DURATION)
  Assets.sample_roll_tails(trailing_tails, tail_time)
 if motion != &"":
  motion_player.advance(elapsed * boost_stride_scale())
  _place_motion()

func _play_motion(kind: StringName, clip: String) -> void:
 if motion_player == null or not motion_player.has_animation(clip):
  _stop_motion()
  return
 var center: Array = motion_fit.get("preview_centers", {}).get(clip, [])
 source_radius = motion_fit.get("runners_source_radius", 0.0)
 if center.size() != 3 or source_radius <= 0.0:
  _stop_motion()
  return
 motion = kind
 if kind in [&"loop", &"target_boost"]: restore_ball()
 if motion_player.current_animation != clip:
  motion_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
  Assets.start_clip(motion_rig, motion_player, clip)
 Assets.set_playback_speed(motion_player, character, boost_speed, motion == &"loop")
 _place_motion()
 set_process(true)
 set_physics_process(kind in [&"spring", &"dash_panel"])
 _sync_visibility()

func _start_common_motion(kind: StringName, clips: Dictionary) -> void:
 if sage or guest:
  motion = kind
  set_physics_process(kind in [&"spring", &"dash_panel"])
 elif clips.has(character): _play_motion(kind, clips[character])

func _on_traversal_launch(kind: StringName, velocity: Vector2) -> void:
 if (not motion_rig and not sage and not guest) or presenter.ball.in_loop or motion == &"target_boost" or presenter.specials.smash_remaining > 0.0: return
 launch_serial = presenter.ball.transfer_serial
 motion_direction = velocity.normalized()
 if kind == &"spring":
  if velocity.y < -0.0001: _start_common_motion(kind, Assets.DASH_RING)
  else: _stop_motion()
 elif kind == &"dash_panel":
  boost_remaining = 1.0
  _start_common_motion(kind, Assets.BOOST)

func _on_loop_changed(riding: bool) -> void:
 if riding and (motion_rig or sage or guest):
  _start_common_motion(&"loop", Assets.BOOST)
 elif motion == &"loop": _stop_motion()

func _physics_process(delta: float) -> void:
 if get_tree().paused: return
 var ball: PlaygroundBall = presenter.ball
 if ball.serve_pending or ball._teleport_pending or ball.transfer_serial != launch_serial:
  _stop_motion()
  return
 if motion == &"dash_panel":
  boost_remaining -= delta
  if boost_remaining <= 0.000001:
   _stop_motion()
   return
 elif motion == &"spring" and (ball.on_ramp or ball.linear_velocity.y >= 0.0):
  _stop_motion()
  return
 if not ball.linear_velocity.is_zero_approx(): motion_direction = ball.linear_velocity.normalized()

func _start_flight() -> void:
 if flying or presenter.ball.in_loop or (not sage and not Assets.FLIGHT_CLIPS.has(character)): return
 flight_heading = initial_flight_heading()
 _start_common_motion(&"flight", Assets.FLIGHT_CLIPS)

func _start_target_boost(_target: Node2D, direction: Vector2) -> void:
 if guest and presenter.specials.action.kind == TypeAction.Kind.SPEED:
  motion_direction = direction
  motion = &"target_boost"
  return
 if motion_rig and presenter.specials.action.kind == TypeAction.Kind.SPEED:
  motion_direction = direction
  _play_motion(&"target_boost", Assets.BOOST[character])

func _end_target_boost(_reason: String) -> void:
 if motion == &"target_boost": _stop_motion()

func _start_smash() -> void:
 restore_ball()
 _stop_motion()

func _dive_smash() -> void:
 if motion_rig and Assets.POWER_DIVE.has(character):
  _play_motion(&"smash", Assets.POWER_DIVE[character])

static func smash_basis(heading: Vector2) -> Basis:
 return Presenter.flat_roll_frame(heading) * Basis(Vector3.RIGHT, PI / 2.0)

func smash_lift(scale_factor: float) -> float:
 # At zero jump height the leading glove meets the surface below the Ball.
 var curl_radius: float = motion_fit.runners_source_radius
 return float(motion_fit.get("slam_front", curl_radius)) * radius * scale_factor / curl_radius - radius

func initial_flight_heading() -> Vector2:
 var horizontal: float = presenter.roll_heading.x
 return flight_heading if is_zero_approx(horizontal) else Vector2(signf(horizontal), 0)

static func player_facing_basis(camera: Camera3D, steering_side := 0.0) -> Basis:
 return camera.global_basis.orthonormalized() * Basis(Vector3.UP, steering_side * FLIGHT_TURN)

static func flight_lift(half_height: float, ball_radius: float) -> float:
 return maxf(0.0, half_height - ball_radius) + ball_radius * 0.3

static func spring_basis(camera: Camera3D, at: Vector3, direction: Vector2) -> Basis:
 var view := player_facing_basis(camera)
 var screen := camera.unproject_position(at + TablePresentation.map_point(direction)) - camera.unproject_position(at)
 var elevation := asin(clampf(view.z.y, -1.0, 1.0))
 var facing := view * Basis(Vector3.RIGHT, 0.1 * elevation)
 return facing * Basis(Vector3.BACK, -Vector2.UP.angle_to(screen)) if not screen.is_zero_approx() else facing

func _place_motion() -> void:
 motion_center = Assets.pose_center(motion_fit, motion_player)
 var camera: Camera3D = presenter.table.camera
 var anchor: Vector3 = presenter.spin_root.global_position
 var frame: Basis
 var body_scale := float(settings.model) * Motion.body_scale(character)
 var fit := radius * body_scale / source_radius
 var lift := Vector3.UP * flight_lift(motion_center.y * fit, radius)
 match motion:
  &"smash":
   frame = smash_basis(presenter.roll_heading)
   lift = Vector3.UP * smash_lift(body_scale)
  &"spring": frame = spring_basis(camera, anchor, motion_direction)
  &"target_boost", &"dash_panel":
   if motion == &"target_boost" and not presenter.specials.homing_direction.is_zero_approx():
    motion_direction = presenter.specials.homing_direction
   frame = Presenter.flat_roll_frame(motion_direction)
   # The original stride is authored around a floor at local Y = 0.
   lift = Vector3.UP * (motion_center.y * fit - radius)
  &"loop":
   var ball: PlaygroundBall = presenter.ball
   var forwards := -ball.track_frame.z if ball.track_speed >= 0.0 else ball.track_frame.z
   frame = Basis.looking_at(forwards, ball.track_frame.y, true)
   lift = ball.track_frame.y * maxf(0.0, motion_center.y * fit - radius)
  &"flight":
   var steer: float = presenter.ball.controls.steering
   if not is_zero_approx(steer): flight_heading = Vector2(signf(steer), 0)
   frame = player_facing_basis(camera, flight_heading.x)
   # Silver's dash is authored almost horizontal. Lift his chest into the
   # same camera-relative flight plane as the other Fly characters.
   if character == "silver": frame *= Basis(Vector3.RIGHT, Motion.SILVER_FLIGHT_PITCH)
 var yaw := flight_heading.x * FLIGHT_TURN if flying else atan2(frame.z.x, frame.z.z)
 motion_rig.get_child(0).position = -Assets.pose_center(motion_fit, motion_player, yaw)
 motion_rig.global_transform = Transform3D(frame.scaled(Vector3.ONE * fit), anchor + lift)
 if character == "silver": _place_esp(camera)

func _end_flight(_reason: String) -> void:
 if flying: _stop_motion()

func _stop_motion() -> void:
 if motion == &"": return
 motion = &""
 boost_remaining = 0.0
 if motion_player: motion_player.stop()
 set_process(runners_roll != null or sage != null or guest != null)
 set_physics_process(false)
 _sync_visibility()

func inspect(enabled: bool) -> void:
 inspecting = enabled
 _sync_visibility(false)

func _sync_visibility(animate := true) -> void:
 var regular := not inspecting and not visible
 var rolling := regular and motion == &""
 if not animate or inspecting or (is_inside_tree() and get_tree().paused): shell_fade.elapsed = ShellFade.DURATION
 elif runners_roll and presenter.rolling_mesh.visible != rolling:
  var base := float(settings.opacity)
  shell_fade.start(shell_fade.opacity(base if presenter.rolling_mesh.visible else 0.0, base))
 presenter.rolling_mesh.visible = rolling and not sage and (not guest or (character in ["marine", "emerl"] and guest.victory_hold <= 0.0))
 if sage: sage.visible = not inspecting
 if guest: guest.visible = not inspecting
 if trailing_tails: trailing_tails.visible = presenter.rolling_mesh.visible
 if motion_rig: motion_rig.visible = regular and motion != &""
 _draw_shell()

func _draw_shell() -> void:
 if not action_shell: return
 if not runners_roll:
  action_shell.hide()
  return
 var rolling: bool = presenter.rolling_mesh.visible
 var base := float(settings.opacity)
 var opacity := shell_fade.opacity(base if rolling else 0.0, base)
 presenter.rolling_mesh.transparency = 1.0 - (opacity if rolling else base)
 action_shell.visible = not inspecting and not rolling and opacity > 0.0
 if action_shell.visible:
  action_shell.global_transform = presenter.rolling_mesh.global_transform
  action_shell.transparency = 1.0 - opacity

func finish_shell_fade() -> void:
 shell_fade.elapsed = ShellFade.DURATION
 _draw_shell()

func guest_snapshot() -> Node3D:
 var snapshot := guest.duplicate(0) as Node3D
 snapshot.set_script(null)
 for child: Node in snapshot.find_children("*", "", true, false):
  if child.get_script(): child.set_script(null)
 snapshot.position = guest.global_position - presenter.spin_root.global_position
 snapshot.show()
 return snapshot

func apply_settings(values: Dictionary, boost_scale: float) -> void:
 settings.merge(values, true)
 boost_speed = boost_scale
 if motion_player and motion != &"":
  Assets.set_playback_speed(motion_player, character, boost_speed, motion == &"loop")
 _apply_roll_settings()

func start_trick(duration := 0.40) -> void:
 if guest:
  if motion not in [&"loop", &"target_boost"] and presenter.specials.smash_remaining <= 0.0: guest.celebrate(duration)
  return
 if sage:
  if motion != &"loop": sage.celebrate(duration)
  return
 if not tricks.is_empty():
  trick_index = (trick_index + 1) % tricks.size()
  sets[character].trick_index = trick_index
  mesh = tricks[trick_index]
 if motion in [&"loop", &"target_boost"] or presenter.specials.smash_remaining > 0.0: return
 show()
 _sync_visibility()
 place_trick(0.0)

static func trick_basis(camera: Camera3D, progress: float) -> Basis:
 return VictoryTurn.basis(camera.global_basis, progress)

func place_trick(progress: float) -> void:
 if not visible: return
 var model_scale := radius * float(settings.model) if not tricks.is_empty() else radius * 4.4
 model_scale *= Motion.body_scale(character)
 var facing := trick_basis(presenter.table.camera, progress)
 global_transform = Transform3D(facing.scaled(Vector3.ONE * model_scale), presenter.spin_root.global_position)

func restore_ball() -> void:
 if sage: sage.victory_hold = 0.0
 if guest: guest.victory_hold = 0.0
 if not visible: return
 hide()
 _sync_visibility()
