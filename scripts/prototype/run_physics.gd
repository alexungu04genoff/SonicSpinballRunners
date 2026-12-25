extends RefCounted
## Percentages are relative to the runner's shared Type profile.
const SLIDERS := {
 "fall_speed": {"label": "Fall speed limit", "min": 50, "max": 200, "default": 100},
 "gravity": {"label": "Gravity", "min": 50, "max": 200, "default": 100},
 "roll_speed": {"label": "Table roll speed", "min": 50, "max": 200, "default": 100},
 "bumper_boost": {"label": "Bumper boost", "min": 0, "max": 100, "default": 0},
 "flipper_boost": {"label": "Flipper boost", "min": 0, "max": 100, "default": 0},
 "loop_boost": {"label": "Loop-de-loop boost", "min": 0, "max": 100, "default": 100},
 "combo_boost": {"label": "Extra speed per tier", "min": 1, "max": 25, "default": 10},
}

static func preferences(saved: Variant = {}) -> Dictionary:
 var source: Dictionary = saved if saved is Dictionary else {}
 var enabled: Variant = source.get("scale_with_combo", false)
 var values := {"scale_with_combo": enabled is bool and enabled}
 for key: String in SLIDERS:
  var spec: Dictionary = SLIDERS[key]
  var value: Variant = source.get(key, spec.default)
  if not (value is int or value is float) or not is_finite(value): value = spec.default
  var step := 1 if key == "combo_boost" else 5
  values[key] = clampi(snappedi(roundi(value), step), spec.min, spec.max)
 return values

static func modifier(values: Dictionary, tier: int) -> PhysicsModifier:
 var pace := 1.0
 if values.scale_with_combo:
  pace += (tier - 1) * int(values.combo_boost) / 100.0
 var flipper := (1.0 + int(values.flipper_boost) / 100.0) * pace
 var result := PhysicsModifier.new()
 result.display_name = "Run physics"
 result.multipliers = {
  "max_downward_speed": int(values.fall_speed) / 100.0 * pace,
  "gravity_scale": int(values.gravity) / 100.0,
  "table_roll_scale": int(values.roll_speed) / 100.0 * pace,
  "bumper_rebound_multiplier": (1.0 + int(values.bumper_boost) / 100.0) * pace,
  "flipper_launch_strength": flipper,
  "flipper_upward_speed_limit": flipper,
  "loop_speed_multiplier": (1.0 + int(values.loop_boost) / 100.0) * pace,
 }
 return result
