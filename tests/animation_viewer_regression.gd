extends SceneTree
## Exercise the same interactive scene without a live Act, profile or save.
const Viewer = preload("res://experiments/animation_viewer/viewer.gd")
const Card = Viewer.Card
const Runner = Viewer.Runner
var viewer: Viewer
var failures := 0
var checks := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(message)

func ready_grid() -> void:
 while not viewer.pending.is_empty(): await process_frame
 await process_frame

func choose(key: String) -> void:
 viewer._action(viewer.actions.keys().find(key))

func run() -> void:
 if DisplayServer.get_name() == "headless": root.size = Vector2i(1920, 1200)
 viewer = preload("res://experiments/animation_viewer/viewer.tscn").instantiate()
 # A live review may resume in a different group. Keep the runner fixture
 # independent of the developer's current session and notes.
 viewer.review.book.last = {}
 root.add_child(viewer)
 viewer._toggle_play()
 await ready_grid()
 check(viewer.cards.size() == CharacterSpecials.CHARACTERS.size(), "Roster matches the run picker")
 check(viewer.actions.size() == 14 and viewer.actions.has("menu_idle"), "Twelve shared gameplay states, menu idle and Eggman's extra pose")
 var valid := 0
 for key: String in viewer.actions.keys():
  choose(key)
  if key in ["next", "respawn"]:
   viewer._seek(Runner.Transfer.DURATION - 0.00001)
   for frame in 3: await process_frame
   check(viewer.cards.all(func(c: Card): return is_instance_valid(c.actor.transfer) and not c.actor.transfer.is_processing()), "Paused transfers survive their last frame")
  for t: float in [0.2, 0.96, 1.53, 0.1]: viewer._seek(t)
  for card in viewer.cards:
   var runner: Runner = card.actor
   var absent := key == "pose4" and card.id != "eggman"
   check(card.unavailable == absent, "%s / %s availability" % [card.id, key])
   if absent: continue
   valid += 1
   check(not runner.source.is_empty() and runner.focus.is_finite(), "%s / %s sampled" % [card.id, key])
   check(not runner.ball.is_inside_tree() and runner.pose.settings.model == 1.0, "Physics and scale remain independent")
   if key == "launch": check(runner.tube.charge == 0 and not runner.hardware.pulse.visible, "Reverse scrub restores dock")
   if key == "run" and runner.pose.motion_player: check(runner.source == Runner.Pose.Assets.BOOST[card.id], "Live boost clip")
   if key == "respawn": check(runner.transfer.drain and runner.transfer.proxy.visible, "Drain recovery")
  if key == "special":
   viewer._seek(1.14)
   check(viewer.roster.knuckles.actor.pose.motion == &"smash", "Power dive")
   check(viewer.roster.eggman.actor.pose.guest.bomb.visible, "Eggmobile drops the bomb")
   check(viewer.roster.chaos.actor.source == "Water sphere", "Chaos keeps the actual Power visual")
   check(viewer.roster.silver.actor.source == "sv_dash_loop", "Silver uses his airborne dash")
   var esp: Dictionary = viewer.roster.silver.actor.pose.sets.silver.esp
   check(esp.skin.material_overlay == esp.rim and esp.hands.size() == 2 and esp.hands.values().all(func(h): return h.visible), "Silver's rim and hand effects follow Flight")
   viewer._seek(0.25)
   check(viewer.roster.knuckles.actor.pose.motion == &"", "Reverse scrub returns to the Power rise")
   check(viewer.roster.sonic.actor.pose.boost_stride_scale() == 2, "Boost wind-up")
 check_body_scale()
 check_roll_states()
 check_spring_launch()
 check_continuous_playback()
 choose("idle")
 check(viewer.roster.sonic.actor.source == "sn_ball_loop", "Waiting uses the curl")
 check(viewer.roster.sage.actor.source == Runner.Pose.Sage.BALL, "Sage waits in the cyber ball")
 check(viewer.roster.marine.actor.source == "Spin Ball", "Marine waits in her curl")
 choose("run")
 await check_camera()
 viewer._group(Viewer.Group.BADNIKS)
 await ready_grid()
 for key: String in viewer.actions.keys():
  choose(key)
  viewer._seek(0.84)
  for card in viewer.cards: check(not card.unavailable and not card.actor.source.is_empty(), "Badnik " + key)
 viewer._group(Viewer.Group.VISITORS)
 await ready_grid()
 viewer._seek(0.53)
 for card in viewer.cards: check(not card.unavailable, "Visitor " + card.id)
 viewer.free()
 await process_frame
 print("ANIMATION_VIEWER | ", valid, " runner states | ", checks, " checks | ", failures, " failures")
 quit(1 if failures else 0)

func check_body_scale() -> void:
 choose("menu_idle")
 var fits := {}
 for id: String in Runner.Pose.Motion.BODY_SCALE:
  var runner: Runner = viewer.roster[id].actor
  var unscaled := runner.pose.radius / float(runner.pose.motion_fit.runners_source_radius)
  fits[id] = unscaled * Runner.Pose.Motion.body_scale(id)
  check(is_equal_approx(runner.portrait_scale, fits[id]), id + " uses its standing scale in the viewer")
 choose("run")
 for id: String in fits:
  var runner: Runner = viewer.roster[id].actor
  check(is_equal_approx(runner.pose.motion_rig.global_basis.x.length(), fits[id]), id + " uses the same scale on the table")
 choose("ball")
 for id: String in fits:
  var runner: Runner = viewer.roster[id].actor
  check(is_equal_approx(runner.pose.runners_roll.scale.x, runner.pose.radius), id + " keeps its original Ball radius")

func check_roll_states() -> void:
 var sonic: Runner = viewer.roster.sonic.actor
 var eggman: Runner = viewer.roster.eggman.actor
 for action: String in ["idle", "launch", "ball", "next", "respawn"]:
  choose(action)
  for time: float in [.0, .13, .52, .93]:
   viewer._seek(time)
   if action == "launch" and eggman.tube.phase == Runner.Tube.Phase.CHARGING:
    check(eggman.source == "egm_idle_loop", "Charging does not trigger a fast cruise")
   for id: String in ["marine", "emerl"]:
    var runner: Runner = viewer.roster[id].actor
    if runner.transfer:
     check(runner.transfer.guest_axle.basis.is_equal_approx(sonic.transfer.upright_roll.basis), id + " follows Sonic through " + action)
    else:
     var shell := runner.character.rolling_mesh
     check(runner.source == "Spin Ball" and shell.visible and is_equal_approx(shell.transparency, .55), id + " has a curl and translucent shell during " + action)
     check(runner.pose.guest.global_basis.orthonormalized().is_equal_approx(sonic.character.rolling_mesh.global_basis.orthonormalized()), id + " rolls on Sonic's axle during " + action)
   for id: String in ["sage", "chaos"]:
    var runner: Runner = viewer.roster[id].actor
    if runner.transfer:
     var orb: Node3D = runner.transfer.cyber_ball.ball_root if id == "sage" else runner.transfer.water.ball
     check(orb.visible and orb.global_basis.y.normalized().is_equal_approx(Vector3.UP), id + " transfers without tumbling")
    else:
     var orb: Node3D = runner.pose.sage.ball_root if id == "sage" else runner.pose.guest.chaos.ball
     check(orb.visible and orb.global_basis.orthonormalized().is_equal_approx(sonic.character.spin_root.global_basis.orthonormalized()), id + " steers without tumbling during " + action)
 choose("ball")
 for id: String in ["sage", "chaos"]:
  var runner: Runner = viewer.roster[id].actor
  var previous := 0.0
  for speed: float in [0.0, 12.0, 36.0]:
   var start := runner.character.energy_time
   runner.ball.linear_velocity = Vector2.LEFT * runner.ball.radius * speed
   runner.character._update_upright_roll(.1)
   runner.pose._process(.1)
   var advanced := runner.character.energy_time - start
   check(advanced > previous, id + " accelerates its animated surface at higher speeds")
   if id == "sage":
    check(is_equal_approx(runner.pose.sage.circuitry.get_shader_parameter("clock"), runner.character.energy_time), "Sage samples the speed-adjusted circuitry clock")
   else:
    var phase := fposmod(runner.character.energy_time / Runner.Chaos.LENGTHS[Runner.Chaos.Clip.SPHERE], 1.0)
    check(is_equal_approx(runner.pose.guest.chaos.vortex.get_shader_parameter("phase"), phase * TAU), "Chaos samples the speed-adjusted vortex clock")
   previous = advanced
  var orb: Node3D = runner.pose.sage.ball_root if id == "sage" else runner.pose.guest.chaos.ball
  check(orb.global_basis.z.normalized().is_equal_approx(Vector3.LEFT), id + " steers into the direction of play")
 choose("loop")
 for i in 12:
  eggman.sample(eggman.duration * i / 12.0)
  check(eggman.pose.guest.art.global_basis.y.normalized().dot(eggman.ball.track_frame.y) > .999, "Eggmobile stays upright relative to the Loop surface")
 for i in 3:
  choose("pose%d" % (i + 1))
  var runner: Runner = viewer.roster.chaos.actor
  runner.sample(.2)
  check(runner.source == Runner.Chaos.VICTORIES[i] and runner.pose.guest.chaos.body.visible, "Chaos celebrates with " + runner.source)

func check_spring_launch() -> void:
 choose("spring")
 var sonic: Runner = viewer.roster.sonic.actor
 var period := sonic.pose.motion_player.current_animation_length
 var espio: Runner = viewer.roster.espio.actor
 check(is_equal_approx(espio.pose.motion_player.current_animation_length, period), "Espio completes the full 20-frame spring turn")
 var reference: Node3D = espio.pose.motion_rig.find_child("Reference", true, false)
 espio.sample(0.0)
 var initial := reference.basis
 for i in range(1, 21):
  espio.sample(period * float(i) / 20.0)
  var actual := reference.basis
  check((actual * initial.inverse()).is_equal_approx(Basis(Vector3.UP, TAU * float(i) / 20.0)), "Espio keeps turning through frame %d" % i)
 for id: String in ["chaos", "sage", "emerl", "marine"]:
  var runner: Runner = viewer.roster[id].actor
  var pose := runner.pose
  var frame := Runner.Pose.spring_basis(runner.presentation.camera, runner.character.spin_root.global_position, pose.motion_direction)
  for i in 5:
   runner.sample(i * period / 4.0)
   var forward: Vector3
   if id == "chaos":
    var water: Runner.Chaos = pose.guest.chaos
    check(water.body.visible and not water.ball.visible and runner.source == "Dash Ring", "Chaos uses the spring pose")
    forward = water.body.global_basis.orthonormalized().z
   else:
    var sk: Skeleton3D = pose.sage.skeleton if pose.sage else pose.guest.rig.skeleton
    var head := sk.find_bone("Head")
    var rotation := sk.get_bone_global_pose(head).basis * sk.get_bone_global_rest(head).basis.inverse()
    forward = sk.global_basis.orthonormalized() * rotation.z
    check(frame.y.dot(forward) > .3, id + " looks up on springs")
    for side: String in ["L", "R"]:
     var shoulder := sk.get_bone_global_pose(sk.find_bone("UpperArm_" + side)).origin
     var hand := sk.get_bone_global_pose(sk.find_bone("Hand_" + side)).origin
     check(hand.y < shoulder.y, id + " lowers both hands")
    if pose.sage: check(not pose.sage.ball_root.visible, "Sage emerges on the launch frame")
   var facing := (frame.inverse() * forward).slide(Vector3.UP).normalized()
   check(facing.dot(Vector3.BACK.rotated(Vector3.UP, i * PI / 2)) > .999, id + " follows Sonic through each quarter turn")

func check_continuous_playback() -> void:
 var runner: Runner = viewer.roster.chaos.actor
 var water: Runner.Chaos = runner.pose.guest.chaos
 choose("run")
 var height := water.shell.mesh.get_aabb().size.y * water.global_basis.y.length()
 check(height > runner.pose.radius * 2.0 and height < runner.pose.radius * 2.6, "Chaos fits the running lineup")
 choose("ball")
 var period: float = Runner.Chaos.LENGTHS[Runner.Chaos.Clip.SPHERE]
 check(is_equal_approx(runner.duration, period), "Full water cycle on the timeline")
 var dt := 1.0 / 60.0
 viewer._seek(viewer.timeline.max_value - dt * .5)
 var bubble := water.bubbles[0].global_position
 var angles := {}
 for card in viewer.cards:
  if card.actor.pose.runners_roll or card.id in ["marine", "emerl"]: angles[card.id] = card.actor.character.roll_angle
 viewer._step(1)
 for id: String in angles:
  var presenter = viewer.roster[id].actor.character
  var advance := wrapf(float(presenter.roll_angle) - angles[id], -PI, PI)
  check(advance > 0.0 and advance < PI*.5, "Forward spin through the timeline wrap: " + id)
 check(water.bubbles[0].global_position.distance_to(bubble) < runner.pose.radius * .05, "Water wraps without a bubble jump")
 viewer._step(-1)
 check(water.bubbles[0].global_position.is_equal_approx(bubble), "Reverse step restores the last frame")
 for t in [0.0, .24, .93, 1.99, 2.01, 3.59]:
  viewer._seek(t)
  check(water.ball.global_position.is_equal_approx(runner.character.spin_root.global_position), "Water centered on the Ball")
  check(water.ball.global_basis.get_scale().is_equal_approx(Vector3.ONE * runner.pose.radius * 2), "Constant water diameter")

func projected_width(camera: Camera3D, at: Vector3, diameter: float) -> float:
 var edge := camera.global_basis.x * diameter * 0.5
 return camera.unproject_position(at + edge).distance_to(camera.unproject_position(at - edge))

func check_scale(card: Card) -> void:
 var ref := viewer.reference
 var expected := projected_width(ref.camera, ref.anchor, ref.diameter)
 var actual := projected_width(card.stage.camera, ref.anchor, ref.diameter)
 actual *= card.image_area.size.x / card.stage.size.x
 check(absf(actual - expected) < 0.5, "Gameplay projection in view %d at %s: %.2f vs %.2f" % [viewer.view, viewer.cameras.text, actual, expected])
 check(absf(expected - card.pixels_per_ball) < 0.5, "Grid spacing equals one Ball diameter")

func check_camera() -> void:
 for i in viewer.cameras.item_count:
  viewer._camera(i)
  check_scale(viewer.roster.sonic)
 viewer._camera(0)
 var first: Card = viewer.roster.sonic
 var at := first.get_global_rect().get_center()
 var wheel := InputEventMouseButton.new()
 wheel.position = at
 wheel.pressed = true
 wheel.button_index = MOUSE_BUTTON_WHEEL_UP
 root.push_input(wheel, true)
 check(viewer.cards.all(func(c: Card): return c.zoom > 1.0 and c.zoom == first.zoom), "Shared zoom")
 wheel.shift_pressed = true
 root.push_input(wheel, true)
 check(first.zoom > viewer.roster.shadow.zoom, "Independent zoom")
 var press := InputEventMouseButton.new()
 press.position = at
 press.pressed = true
 press.button_index = MOUSE_BUTTON_LEFT
 root.push_input(press, true)
 var motion := InputEventMouseMotion.new()
 motion.relative = Vector2(30, 20)
 motion.position = at + motion.relative
 motion.button_mask = MOUSE_BUTTON_MASK_LEFT
 root.push_input(motion, true)
 check(viewer.cards.all(func(c: Card): return c.angles == first.angles) and first.angles.x != 0, "Shared orbit")
 press.pressed = false
 root.push_input(press, true)
 press.shift_pressed = true
 press.pressed = true
 root.push_input(press, true)
 root.push_input(motion, true)
 check(first.angles != viewer.roster.shadow.angles, "Independent orbit")
 press.pressed = false
 root.push_input(press, true)
 viewer._reset_view()
 press.pressed = true
 press.double_click = true
 press.shift_pressed = false
 root.push_input(press, true)
 press.pressed = false
 root.push_input(press, true)
 await ready_grid()
 check(viewer.view == Viewer.View.SOLO and viewer.cards.size() == 1, "Double click isolates a model")
 check_scale(first)
 viewer.modes[Viewer.View.ACTIONS].pressed.emit()
 await ready_grid()
 check(viewer.cards.size() == 13 and viewer.sheet.has("menu_idle"), "All gameplay actions and menu idle together")
 check_scale(viewer.sheet.run)
 var paused := viewer.seconds
 await process_frame
 check(viewer.seconds == paused, "Paused playback")
 viewer._step(1)
 check(is_equal_approx(viewer.seconds, paused + 1.0 / 60.0), "Frame advance")
