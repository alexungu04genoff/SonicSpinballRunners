extends Node
## One controller per active weather layer. Idle layers do no frame processing.
var material: ShaderMaterial
var current := {}
var durations := {}
var pending := {}
var dry_shader: Shader

func _ready() -> void:
 set_process(not pending.is_empty())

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
 else: current.erase(effect)

func finish_update() -> void:
 get_parent().set("visible",not current.is_empty())
 if dry_shader != null and not current.has("ripples") and material.shader != dry_shader:
  material.shader = dry_shader
 set_process(not pending.is_empty())

func _process(delta: float) -> void:
 for effect: String in pending.keys():
  var fade: Vector2 = pending[effect]
  var amount := move_toward(float(current[effect]),fade.x,fade.y*delta)
  _write(effect,amount)
  if amount == fade.x: pending.erase(effect)
 finish_update()
