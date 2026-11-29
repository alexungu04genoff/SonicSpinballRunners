extends CanvasLayer
## A storm owns a timer and one audio voice. The shared shader draws airborne marks.
var material := ShaderMaterial.new()
var interval: Timer
var rumble: AudioStreamPlayer
var strike: Tween
var strength := 0.0
var frequency := 1.0
var sparseness := 0.0
var strike_speed := 1.0
var intervals := RandomNumberGenerator.new()

func _ready() -> void:
 var copy := BackBufferCopy.new()
 copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
 add_child(copy)
 var rect := ColorRect.new()
 rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
 material.shader = preload("res://scripts/atmosphere/weather_air.gdshader")
 rect.material = material
 add_child(rect)
 rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func set_storm(value: float, rate: float, gaps: float, speed := 1.0) -> void:
 sparseness = gaps
 if strike != null and speed > 0.0: strike.set_speed_scale(speed)
 strike_speed = speed
 if speed <= 0.0: value = 0.0
 if is_equal_approx(strength, value) and is_equal_approx(frequency, rate): return
 if interval != null and not interval.is_stopped() and rate > 0.0 and frequency != rate:
  interval.start(maxf(0.05, interval.time_left * frequency / rate))
 frequency = rate
 strength = value
 if strength <= 0.0:
  if interval != null: interval.stop()
  if strike != null: strike.kill()
  if rumble != null: rumble.stop()
  material.set_shader_parameter("flash", 0.0)
  return
 if interval == null:
  interval = Timer.new()
  interval.one_shot = true
  add_child(interval)
  interval.timeout.connect(lightning)
  rumble = AudioStreamPlayer.new()
  rumble.stream = preload("res://assets/audio/atmosphere_thunder.tres")
  add_child(rumble)
 rumble.volume_db = linear_to_db(strength * .36)
 if interval.is_stopped(): interval.start(1.4 / frequency)

func lightning() -> void:
 if strength <= 0.0: return
 material.set_shader_parameter("bolt_seed",float(intervals.randi_range(0,2047)))
 if strike != null: strike.kill()
 strike = create_tween().set_speed_scale(strike_speed)
 strike.tween_method(_set_flash, 0.0, 1.0, .08)
 strike.tween_method(_set_flash, 1.0, 0.0, .55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 strike.tween_interval(.55)
 strike.tween_callback(rumble.play)
 var delay := intervals.randf_range(9.0, 15.0)
 if sparseness > 0.0 and intervals.randf() < sparseness: delay += intervals.randf_range(6.0, 30.0) * sparseness
 interval.start(delay / frequency)

func _set_flash(value: float) -> void:
 material.set_shader_parameter("flash",value)
