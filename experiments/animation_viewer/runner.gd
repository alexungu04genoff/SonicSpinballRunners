extends Node3D
## Feed a private, off-tree Ball to the same two presenters used by ZoneRun.
## Only the viewer clock advances them. The orbit camera never drives a pose.
const Combo = preload("res://scripts/prototype/combo_celebration.gd")
const Pose = Combo.CharacterPose
const Chaos = Pose.LabCharacter.Chaos
const CONTINUOUS := ["ball", "run", "loop"]
const Preview = preload("res://scripts/prototype/runner_preview.gd")
const Tube = preload("res://scripts/authored_act/launch_tube.gd")
const Plunger = preload("res://scripts/authored_act/launch_tube_visual.gd")
const Loop = preload("res://scripts/authored_act/loop_path.gd")
const Transfer = preload("res://scripts/prototype/spawn_transfer.gd")
const Dimensions = preload("res://scripts/act_dimensions.gd")
const TRICK := Combo.MILESTONE_TRICK_SECONDS
const SMASH := CharacterSpecials.SMASH_RISE + CharacterSpecials.SMASH_DIVE
const ACTIONS := {
 "idle": "Playfield idle", "menu_idle": "Menu idle", "launch": "Launcher",
 "ball": "Ball form", "run": "Boost run",
 "loop": "Loop", "spring": "Spring", "special": "Special",
 "pose1": "Pose 1", "pose2": "Pose 2", "pose3": "Pose 3",
 "next": "Next Act", "respawn": "Respawn",
}
var ball := PlaygroundBall.new()
var specials := CharacterSpecials.new()
var presentation := TablePresentation.new()
var character := Pose.Presenter.new()
var pose: Pose
var portrait: Node3D
var menu_motion: Preview.Motion
var portrait_center := Vector3.ZERO
var portrait_view := Basis.IDENTITY
var portrait_scale := 1.0
# The Eggmobile also reads the game’s transfer and Loop state.
var transfer: Transfer
var combo_celebration := Combo.new()
var active := {"runtime": {"mechanics": {"progress": 0.0}}}
var tube := Tube.new()
var hardware: Dictionary
var target := Node2D.new()
var id: String
var action := ""
var duration := 2.0
var focus := Vector3.ZERO
var source := ""
var missing := false
var direction := 1.0

static func actions_for(runner: String) -> Dictionary:
 var actions := ACTIONS.duplicate()
 if runner == "eggman": actions.pose4 = "Pose 4"
 return actions

func prepare(runner: String, camera: Camera3D) -> void:
 id = runner
 ball.radius = presentation.authored_cell_size * Dimensions.BALL_RADIUS_CELLS
 ball.controls = PlaygroundInput.new()
 presentation.ring_field = RingField.new()
 for node: Node in [ball.controls, specials, presentation.ring_field, tube, target]:
  ball.add_child(node)
 specials.game = self
 specials.character_id = id
 specials.definition = CharacterSpecials.CHARACTERS[id]
 presentation.ball = ball
 presentation.authored_mode = true
 presentation.process_mode = Node.PROCESS_MODE_DISABLED
 add_child(presentation)
 presentation.ball_visual = MeshInstance3D.new()
 presentation.add_child(presentation.ball_visual)
 presentation.camera = camera
 character.specials = specials
 character.ball = ball
 character.table = presentation
 character.study_enabled = false
 presentation.add_child(character)
 character.process_mode = Node.PROCESS_MODE_DISABLED
 character.marker.hide()
 pose = Combo.attach_character_pose(character)
 ball.add_child(combo_celebration)
 combo_celebration.character_pose = pose
 tube.configure(ActGameplayObjects.defaults("launch_tube"))
 target.position = Vector2.DOWN * specials.action.target_range

func _exit_tree() -> void:
 ball.free()

func _prepare_portrait() -> void:
 # The menu keeps full-detail rigs with the runner's posed skeleton. Reuse
 # the live motion sampler, including eye materials and Chaos's water surface.
 if not portrait:
  var scene := load(Preview.RIG_PATH % id) as PackedScene
  if not scene:
   missing = true
   return
  portrait = Node3D.new()
  add_child(portrait)
  var model := scene.instantiate() as Node3D
  portrait.add_child(model)
  menu_motion = Preview.Motion.new(model, id)
  var camera: Transform3D = model.get_meta("portrait_camera")
  # bake_runner_portraits.gd places the camera six units from the pivot.
  portrait_center = camera.origin - camera.basis.z * 6.0
  portrait_view = camera.basis.inverse()
  # Preserve the gameplay conversion from source units to table units.
  # Portrait framing in the menu itself varies with silhouette size.
  if pose.runners_roll:
   portrait_scale = pose.radius / float(pose.motion_fit.runners_source_radius)
  elif pose.sage:
   portrait_scale = pose.radius / pose.sage.ball_radius
  else:
   pose._process(0.0)
   portrait_scale = pose.guest.art.scale.x if id == "eggman" else pose.guest.scale.x
 portrait.show()
 source = "Run Setup / Results"
 # Two breaths cover the longest gesture cycle across the roster.
 duration = 9.6

func select(next: String) -> void:
 if transfer:
  transfer.proxy.free()
  transfer.free()
  transfer = null
  character.show()
 action = next
 presentation.visible = action != "menu_idle"
 if portrait: portrait.hide()
 duration = 2.0
 missing = not (pose.runners_roll or (pose.sage and pose.sage.animated) or pose.guest)
 if missing: return
 ball.loop_item = {}
 ball.has_track_frame = false
 ball.serve_pending = action in ["idle", "launch"]
 ball.linear_velocity = Vector2.ZERO
 ball.launch_tube = tube if ball.serve_pending else null
 ball.position = Vector2.ZERO
 specials.homing_remaining = 0.0
 specials.windup_remaining = 0.0
 specials.flight_remaining = 0.0
 specials.smash_remaining = 0.0
 character.state = character.State.SPIN
 character.roll_heading = Vector2.DOWN
 character.roll_angle = 0.0
 pose.tail_time = 0.0
 pose.flight_heading = Vector2.RIGHT
 pose.restore_ball()
 pose._stop_motion()
 if pose.sage: pose.sage.play(Pose.Sage.BALL)
 if pose.guest and id == "eggman":
  pose.guest.headed = false
  pose.guest.yaw = 0
  pose.guest.pitch = 0
  pose.guest.bank = 0
 if not hardware.is_empty(): hardware.root.visible = action == "launch"
 match action:
  "menu_idle": _prepare_portrait()
  "next", "respawn":
   duration = Transfer.DURATION
   character._process(0.0)
   pose._process(0.0)
   transfer = Transfer.new()
   presentation.add_child(transfer)
   transfer.begin(self, Vector2.UP * presentation.authored_cell_size * 3, action == "respawn")
   # begin() opts into regular gameplay processing. The viewer owns its
   # lifetime so scrubbing or looping must never deliver the arrival signal.
   transfer.set_process(false)
  "idle", "launch":
   tube.phase = Tube.Phase.DOCKED
   tube.charge = 0
   tube.speed = 0
   tube.distance = 0
   tube.contained = true
   if action == "launch" and hardware.is_empty():
    var item := {"type": "launch_tube", "object_id": "preview", "position": Vector2.ZERO,
     "rotation_degrees": 0.0, "properties": tube.properties, "tube": tube}
    hardware = preload("res://scripts/authored_act/gimmick_models.gd").build(presentation, presentation, item)
   if action == "idle": duration = 4.8
   if pose.sage: pose.sage.play(Pose.Sage.READY)
  "ball":
   if id == "chaos": duration = Chaos.LENGTHS[Chaos.Clip.SPHERE]
   ball.linear_velocity = Vector2.DOWN * ball.radius * 12.0
  "run":
   ball.linear_velocity = Vector2.DOWN * float(ActGameplayObjects.defaults("dash_panel").boost_strength)
   ball.traversal_launched.emit(&"dash_panel", ball.linear_velocity)
   missing = pose.motion != &"dash_panel"
  "loop":
   duration = Loop.RIDE_SECONDS
   ball.has_track_frame = true
   ball.track_speed = Loop.LENGTH / duration
   ball.loop_item = {"properties": ActGameplayObjects.defaults("sonic_loop")}
   missing = pose.motion != &"loop"
  "spring":
   ball.linear_velocity = Vector2.UP * float(ActGameplayObjects.defaults("spring").launch_strength)
   ball.traversal_launched.emit(&"spring", ball.linear_velocity)
   missing = pose.motion != &"spring"
  "special":
   match specials.action.kind:
    TypeAction.Kind.SPEED:
     duration = specials.action.dash_windup + specials.action.dash_duration(specials.action.target_range, 0)
     specials.homing_direction = Vector2.DOWN
     specials.pending_target = target
     specials.homing_started.emit(target, specials.homing_direction)
     missing = pose.motion != &"target_boost"
    TypeAction.Kind.FLY:
     duration = specials.action.flight_duration
     specials.flight_started.emit()
     missing = not pose.flying
    TypeAction.Kind.POWER:
     specials.smash_started.emit()
  _:
   var index := action.trim_prefix("pose").to_int() - 1
   duration = TRICK
   if pose.sage:
    pose.sage.victory_index = index - 1
    duration += Pose.Sage.MORPH_SECONDS
   elif id == "eggman": pose.guest.trick_index = index - 1
   elif pose.guest: pose.guest.victory_index = index - 1
   else: pose.trick_index = index - 1
   pose.start_trick(TRICK)
   missing = not (pose.sage or pose.guest or pose.visible)
 if not missing:
  sample(0.0)
  pose.finish_shell_fade()

func _launch(time: float) -> void:
 # Replay the real charge and release from the dock, independent of scrub direction.
 var charge_time := float(tube.properties.charge_seconds)
 var held := clampf(time - 0.25, 0.0, charge_time)
 var fired := maxf(0.0, time - 0.25 - charge_time)
 tube.phase = Tube.Phase.DOCKED
 tube.require_release = false
 tube.charge = 0
 tube.speed = 0
 tube.distance = 0
 if held > 0: tube.advance(held, true)
 if fired > 0:
  tube.advance(0.0, false)
  tube.advance(fired, false)
 ball.position = Tube.Path.sample(tube.path, tube.distance) - tube.dock_axis * tube.plunger_pullback()
 Plunger.update(hardware)
 # The rolling presenter clamps the charge speed before applying its roll multiplier.
 var acceleration := float(tube.properties.max_speed) / charge_time / ball.radius
 var ramp := minf(held, 36.0 / acceleration)
 character.roll_angle = (0.5 * ramp * ramp * acceleration + 36.0 * (held - ramp + fired)) * character.roll_speed_scale
 if pose.sage:
  pose.sage.play(Pose.Sage.READY)
  if fired > 0:
   tube.phase = Tube.Phase.CHARGING
   pose.sage.elapsed = charge_time + 0.25
   pose.sage.advance_on_ball(pose, 0.0)
   tube.phase = Tube.Phase.OUTBOUND
   pose.sage.play(Pose.Sage.BALL, true)
   pose.sage.elapsed = fired

func _special(time: float) -> float:
 var type := specials.action
 match type.kind:
  TypeAction.Kind.SPEED:
   specials.windup_remaining = maxf(0.0, type.dash_windup - time)
   specials.homing_remaining = type.dash_duration(type.target_range, 0.0)
   if time >= type.dash_windup:
    ball.linear_velocity = Vector2.DOWN * type.dash_speed
    ball.position = target.position * minf(1.0, (time - type.dash_windup) * type.dash_speed / type.target_range)
   else:
    ball.position = Vector2.ZERO
    ball.linear_velocity = Vector2.ZERO
   # Target Boost doubles stride only during wind-up.
   return time + minf(time, type.dash_windup)
  TypeAction.Kind.FLY:
   specials.flight_remaining = maxf(0.001, type.flight_duration - time)
   ball.controls.steering = direction
   ball.linear_velocity = Vector2.DOWN * 210.0
  TypeAction.Kind.POWER:
   specials.smash_remaining = maxf(0.00001, SMASH - time)
   if pose.guest: return time
   character.roll_angle = 0.0
   if pose.runners_roll: character._update_upright_roll(minf(time, CharacterSpecials.SMASH_RISE))
   if time < CharacterSpecials.SMASH_RISE:
    if pose.motion == &"smash": specials.smash_started.emit()
   elif pose.motion != &"smash" and pose.motion_player:
    specials.smash_diving.emit()
   return maxf(0.0, time - CharacterSpecials.SMASH_RISE)
 return time

func sample(seconds: float) -> void:
 if missing: return
 # Stride, spin and water each have their own period. Only repeat the
 # track or scripted event at the boundary of the review interval.
 var time := seconds if action in CONTINUOUS else fposmod(seconds, duration)
 if action == "menu_idle":
  focus = Vector3.UP * presentation.ball_height()
  var frame := (presentation.camera.global_basis * portrait_view).scaled(Vector3.ONE * portrait_scale)
  portrait.transform = Transform3D(frame, focus - frame * portrait_center)
  menu_motion.sample(time)
  return
 if transfer:
  transfer.elapsed = time
  transfer._draw(time / duration)
  focus = transfer.proxy.position
  source = "Spawn transfer" if not transfer.drain else "Drain recovery"
  return
 var phase := time
 if action == "launch": _launch(time)
 elif action == "special": phase = _special(time)
 elif action == "loop":
  var distance := Loop.LENGTH * fposmod(time, duration) / duration
  ball.track_frame = Loop.local_frame(distance, true)
  active.runtime.mechanics.progress = distance
 elif action == "ball":
  character.roll_angle = 0
  if pose.runners_roll: character._update_upright_roll(time)
 character._pose_time = time
 character._process(0.0)
 character.target_marker.hide()
 focus = character.spin_root.global_position
 if action in ["run", "special", "spring"]: focus.y += pose.radius * 0.45
 if action == "loop": focus += ball.track_frame.y * pose.radius * 0.35
 if action == "launch": focus += Vector3.BACK * pose.radius * 0.8
 if action.begins_with("pose"):
  var remaining := maxf(0.00001, TRICK - time)
  if pose.visible: pose.place_trick(time / TRICK)
  if pose.guest: pose.guest.victory_hold = remaining
  if pose.sage: pose.sage.victory_hold = TRICK
 if pose.guest:
  var guest = pose.guest
  guest.elapsed = phase
  if id == "eggman":
   guest.clip_elapsed = time
   guest.headed = false
  guest.advance_on_ball(pose, 0)
  if id == "eggman":
   if action == "loop": focus = guest.global_position
   # On a clip change the Eggmobile resets its clock. Seek the chosen
   # clip immediately when scrubbing across that boundary.
   if guest.clip_elapsed != time:
    guest.clip_elapsed = time
    guest.advance_on_ball(pose, 0)
 elif pose.sage:
  var sage := pose.sage
  if action != "launch" or tube.phase != Tube.Phase.OUTBOUND:
   sage.elapsed = time
  sage.morph = sage.morph_duration > sage.elapsed and action not in ["ball", "idle"]
  sage.advance_on_ball(pose, 0.0)
 else:
  pose.tail_time = time
  if pose.motion != &"":
   var player := pose.motion_player
   player.seek(fposmod(phase * player.speed_scale, player.current_animation_length), true)
  pose._process(0.0)
  pose.finish_shell_fade()
 source = _current_source()

func _current_source() -> String:
 if pose.sage: return pose.sage.action
 if id == "eggman": return pose.guest.player.current_animation
 if pose.guest:
  if pose.guest.rig: return pose.guest.current_clip
  if action.begins_with("pose"): return ["Idle", "Tidal glide", "Stretch strike"][pose.guest.victory_index]
  if ball.serve_pending: return "Idle"
  return "Tidal glide" if pose.motion != &"" else "Water sphere"
 if pose.visible: return Pose.Assets.trick_names(id)[pose.trick_index]
 if pose.motion != &"": return pose.motion_player.current_animation
 return Pose.Assets.CURLS[id]
