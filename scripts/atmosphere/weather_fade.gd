extends Node
## One controller per active weather layer. Idle layers do no frame processing.
var material: ShaderMaterial
var current := {}
var durations := {}
var pending := {}
var dry_shader: Shader
var clock := 0.0
var motion := {}

func _ready() -> void:
 clock = Time.get_ticks_usec()*0.000001
 set_process(false)

func set_motion(effect: String, speed: float) -> void:
 # Keep the visible phase continuous as a slider moves or two Zones blend.
 var offset := -clock * speed if effect == "color_pulse" else 0.0
 if motion.has(effect):
  var prior: Vector2 = motion[effect]
  if is_equal_approx(speed, prior.x): return
  offset = prior.y + clock * (prior.x - speed)
 motion[effect] = Vector2(speed, offset)
 material.set_shader_parameter(effect + "_motion", motion[effect])

func set_amount(effect: String, amount: float, seconds: float, immediate: bool) -> void:
 var previous: float = current.get(effect,0.0)
 if seconds >= 0.0: durations[effect] = seconds
 var duration: float = durations.get(effect,0.0)
 if not immediate and duration > 0.0 and amount < previous:
  pending[effect] = Vector2(amount,1.0/duration)
  set_process(true)
  return
 pending.erase(effect)
 if amount != previous: _write(effect,amount)

func _write(effect: String, amount: float) -> void:
 material.set_shader_parameter(effect,amount)
 if amount > 0.0: current[effect] = amount
 else:
  current.erase(effect)
  motion.erase(effect)

func finish_update() -> void:
 get_parent().set("visible",not current.is_empty())
 if dry_shader != null and not current.has("ripples") and material.shader != dry_shader:
  material.shader = dry_shader
 material.set_shader_parameter("weather_clock",clock)
 var moving := motion.values().any(func(rate: Vector2): return rate.x > 0.0)
 set_process(moving or not pending.is_empty())

func _process(delta: float) -> void:
 clock += delta
 if pending.is_empty():
  material.set_shader_parameter("weather_clock",clock)
  return
 for effect: String in pending.keys():
  var fade: Vector2 = pending[effect]
  var amount := move_toward(float(current[effect]),fade.x,fade.y*delta)
  _write(effect,amount)
  if amount == fade.x: pending.erase(effect)
 finish_update()
