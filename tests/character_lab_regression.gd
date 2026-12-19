extends "res://tests/act_game_fixture.gd"
## Controlled trajectory fixtures use actual 120 Hz collisions and score callbacks.
var target_body: StaticBody2D
var wall: StaticBody2D
var homing_events: Array[String] = []
var homing_start: Dictionary = {}

func collider(at: Vector2, shape: Shape2D, bumper: bool) -> StaticBody2D:
 var body := StaticBody2D.new()
 body.position = at
 var collision := CollisionShape2D.new()
 collision.shape = shape
 body.add_child(collision)
 if bumper:
  body.set_meta("bumper", true)
 game.world.add_child(body)
 return body

func place(at: Vector2, velocity: Vector2 = Vector2.ZERO) -> void:
 game.specials.reset(true)
 # Let native contacts from the previous shot retire before placing this case.
 game.ball.teleport_to(Vector2(6000, 6000))
 await frames(2)
 game.ball.teleport_to(at, velocity)
 await frames(3)

func run() -> void:
 game = create_game()

 root.add_child(game)
 await frames(5)
 game.specials.homing_started.connect(func(body: Node2D, direction: Vector2):
  homing_events.append("start")
  homing_start = {"target": body, "direction": direction, "remaining": game.specials.homing_remaining}
 )
 game.specials.homing_ended.connect(func(reason: String):
  homing_events.append("end:" + reason)
  check(game.specials.pending_target == null and game.specials.homing_remaining == 0 and game.specials.homing_direction == Vector2.ZERO, "Homing end observes cleared state: " + reason)
 )
 game.specials.special_hit.connect(func(_body: Node2D, _multiplier: int): homing_events.append("hit"))
 game.set_physics_process(false)
 game.ring_field.set_physics_process(false)
 var circle := CircleShape2D.new()
 circle.radius = 30
 target_body = collider(Vector2(4200, 2000), circle, true)
 var target_visual := Node3D.new()
 game.presentation.add_child(target_visual)
 game.presentation.bumper_visuals[target_body.get_instance_id()] = target_visual
 game.playfield._add_bumper(target_body, 30.0)
 var box := RectangleShape2D.new()
 box.size = Vector2(25, 500)
 wall = collider(Vector2(4100, 2000), box, false)
 await place(Vector2(4000, 2000))
 game.special_meter = 100
 check(game.specials.find_target() == null and not game.specials.activate() and game.special_meter == 100, "Wall blocks full-ball homing sweep; failed activation keeps charge")
 wall.position.y = 3000
 await frames(2)
 game.special_meter = 99
 check(not game.specials.activate() and game.special_meter == 99, "Insufficient charge cannot activate or spend")
 check(homing_events.is_empty(), "Failed activation emits no homing lifecycle events")
 var cases := [
  {"distance": 48.0, "velocity": Vector2.ZERO},
  {"distance": 200.0, "velocity": Vector2.ZERO},
  {"distance": 398.0, "velocity": Vector2.ZERO},
  {"distance": 200.0, "velocity": Vector2(350, 0)},
  {"distance": 200.0, "velocity": Vector2(-250, -200)},
  {"distance": 200.0, "velocity": Vector2(0, 1200)}]
 for sample: Dictionary in cases:
  var incoming: Vector2 = sample.velocity
  await place(target_body.position - Vector2(sample.distance, 0), incoming)
  homing_events.clear()
  game.special_meter = 100
  var before: int = game.score
  check(game.specials.activate() and game.special_meter == 0, "Clear target starts guided approach: " + str(incoming))
  check(homing_start.target == target_body and homing_start.direction.is_equal_approx(game.ball.position.direction_to(target_body.position)) and homing_start.remaining > 0.0 and homing_start.remaining <= game.specials.action.dash_max_duration, "Homing start supplies target, direction and active duration")
  var fastest := 0.0
  check(game.score == before, "Activation never scores remotely")
  for tick in 210:
   await frames(1)
   fastest = maxf(fastest, game.ball.linear_velocity.length())
   if game.score > before:
    break
  if sample.distance == 398.0:
   check(fastest > 800.0, "A long boost accelerates past 800 px/s")
  check(fastest <= game.specials.action.dash_speed + 5.0, "Close/far and incoming motion stay under the dash speed cap")
  check(game.ball.linear_velocity.length() <= game.specials.action.dash_exit_speed + 5.0, "Physical hit returns with bounded exit velocity")
  check(game.score - before == 525 and game.scorecraft.last_award.normal_total == 500 and game.specials.pending_target == null, "Physical contact awards one base + 400 cash-out plus Team Sonic: " + str(incoming))
  check(game.special_meter == 2, "Special hit uses ordinary bumper recharge")
  check(homing_events == ["start", "end:Hit", "hit"], "Actual hit ends homing once before impact feedback")
 await place(Vector2(3000, 2000))
 game.special_meter = 100
 check(not game.specials.activate() and game.special_meter == 100, "No nearby target keeps meter")
 # A wall introduced after activation must still stop the physical ball.
 await place(Vector2(4000, 2000))
 game.special_meter = 100
 check(game.specials.activate(), "Activate before a path closes")
 wall.position.y = 2000
 var before_block: int = game.score
 await frames(85)
 check(game.score == before_block and game.specials.pending_target == null, "Blocked shot expires without remote scoring or tunneling")
 check(homing_events.back() in ["end:Blocked", "end:Collision"], "Closing route cancels without an impact award")
 wall.position.y = 3000
 for reason: String in ["Drain", "Reset", "New run", "Character changed", "Act complete"]:
  await place(Vector2(4000, 2000))
  game.special_meter = 100
  homing_events.clear()
  game.specials.activate()
  if reason == "Act complete":
   game.specials.clear_homing(reason)
  else:
   game.specials.reset(false, reason)
  game.specials.reset(false, reason)
  check(homing_events == ["start", "end:" + reason], "Cancellation emits once with reason: " + reason)
 game.specials.select_character("tails")
 game.character_id = "tails"
 var control_modifier := PhysicsModifier.new()
 control_modifier.multipliers = {"steering_acceleration": 1.5, "counter_steering_deceleration": 1.75, "max_steering_speed": 1.25}
 game.tuning.set_temporary("control_test", control_modifier)
 var ordinary: Dictionary = game.tuning.effective.duplicate()
 await place(Vector2(3000, 2000), Vector2(0, 600))
 var ordinary_start: float = game.ball.position.y
 await frames(45)
 var ordinary_drop: float = game.ball.position.y - ordinary_start
 await place(Vector2(3000, 2000), Vector2(0, 600))
 game.special_meter = 100
 var flight_start: float = game.ball.position.y
 check(game.specials.activate() and game.special_meter == 0, "Tail Flight consumes full charge")
 check(game.tuning.effective.gravity_scale < ordinary.gravity_scale and game.tuning.effective.max_steering_speed > ordinary.max_steering_speed, "Flight combines with a control modifier through the shared stat resolver")
 game.tuning.set_temporary("control_test", control_modifier)
 check(game.tuning._temporary.size() == 2 and game.tuning.effective.gravity_scale < ordinary.gravity_scale, "Refreshing a control modifier preserves the independent flight effect")
 await frames(45)
 var flight_drop: float = game.ball.position.y - flight_start
 print("FLIGHT RECOVERY | ordinary_drop=", ordinary_drop, " flight_drop=", flight_drop)
 check(flight_drop < ordinary_drop - 150, "Flight changes an actual falling trajectory")
 var remaining: float = game.specials.flight_remaining
 paused = true
 await frames(15)
 check(game.specials.flight_remaining == remaining, "Pause preserves remaining flight duration")
 paused = false
 await frames(120)
 var fading: float = game.tuning.effective.gravity_scale
 check(fading > ordinary.gravity_scale * 0.25 and fading < ordinary.gravity_scale, "Gravity smoothly restores during the final flight fraction")
 await frames(35)
 check(game.tuning.effective == ordinary and game.tuning._temporary.size() == 1 and game.tuning._temporary.has("control_test"), "Expiration removes the temporary modifier and preserves the control modifier")
 game.special_meter = 100
 check(game.specials.activate(), "Flight can activate again after recharge")
 game.specials.charge(12)
 game.reset_ball()
 check(game.specials.flight_remaining == 0 and game.special_meter == 12 and game.tuning.effective == ordinary, "Reset ends flight without refilling meter or losing the control modifier")
 await frames(5)
 game.specials.select_character("sonic")
 game.character_id = "sonic"
 check(game.tuning.base == PhysicsTuning.BALANCED and game.tuning._temporary.get("control_test") == control_modifier and game.special_meter == 0, "Character change restores starting profile, retains independent modifiers and clears meter")
 target_body.free()
 wall.free()
 # Exercise the same UI entry points used by players, including replay.
 var ui: Control = game.debug_panel.act_controls
 ui.character_selector.select(1)
 paused = true
 ui.character_selector.select(1)
 check(ui.start_run(), "UI replays the Act as Tails")
 await frames(8)
 check(game.character_id == "tails" and game.specials.character_id == "tails" and game.special_meter == 0 and game.tuning._temporary.size() == 1 and game.tuning._temporary.has("control_test"), "Fresh character state on Act replay")
 check(game.debug_panel.spinboxes.steering_acceleration.value == 2400, "Editable physics fields show Tails baseline")
 paused = false
 game.set_physics_process(true)
 game.ring_field.set_physics_process(true)
 # Authored drains retain the same temporary-modifier cleanup.
 game.ball.teleport_to(Vector2(game.playfield.spawn.x, game.playfield.bounds.end.y - 10), Vector2(0, 400))
 game.special_meter = 100
 await frames(3)
 game.specials.activate()
 await frames(8)
 check(game.respawn_time > 0 and game.specials.flight_remaining == 0 and game.tuning._temporary.size() == 1 and game.tuning._temporary.has("control_test"), "Authored drain ends flight and queues retry")
 paused = true
 check(game.request_replay(), "Authored replay is accepted")
 await frames(8)
 check(game.special_meter == 0 and game.specials.target == null, "Act replay resets meter and targeting")
 paused = false
 await frames(5)
 check(game.character.visible and game.character.character_id == "tails" and game.character.spin_material.albedo_color.r > game.character.spin_material.albedo_color.b, "Green Hill presents the selected Tails character with its orange spinball")
 game.special_meter = 100
 game.launch_ball()
 await frames(12)
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://test-results/character-lab-ready.png")
 game.controls.special_requested.emit()
 await frames(30)
 check(game.specials.flight_remaining > 0 and game.special_meter < 100, "Mapped Special request activates equipped Tails after replay")
 if DisplayServer.get_name() != "headless":
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://test-results/character-lab-tails.png")
 paused = false
 game.free()
 await frames(3)
 print("RESULT | Character Lab | %d checks | %d failures" % [checks, failures])
 quit(0 if failures == 0 else 1)
