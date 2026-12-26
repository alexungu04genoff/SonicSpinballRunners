extends SceneTree
const Gimmicks := preload("res://scripts/authored_act/gimmick_models.gd")
const Objects := preload("res://scripts/act_editor/gameplay_objects.gd")
const Bindings := preload("res://scripts/atmosphere/material_bindings.gd")
const Spin := preload("res://scripts/ring_spin.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(label)

func check_shared_paint(fixture: Node3D, colors: Dictionary, theme: String) -> void:
 # Check visible parts by name. Testing each registered picker on its own
 # missed spinners that still had their own independent red paddle.
 var parts := {
  "rubber": ["SpinnerPaddle", "Journal", "RoundedPad", "DriveRail", "GridStartBrace", "ChuteGuide", "ArmCap"],
  "trim": ["Bearing", "CoilSeat", "Bolt", "BellRim"],
  "face": ["Stanchion", "BlueInset", "SpringFoot", "BarrierPost"],
  "base": ["Anchor", "DashChassis", "HingeSeat", "LaneFrame", "RoutingHub"],
  "mark": ["Axle", "MetalCoil", "EdgePinstripe"],
 }
 for role: String in parts:
  var expected: Color = colors["palette/hardware_" + role]
  for part: String in parts[role]:
   var mesh := fixture.find_child(part, true, false) as MeshInstance3D
   var mat := mesh.get_active_material(0) as StandardMaterial3D if mesh else null
   check(mat != null and mat.albedo_color.is_equal_approx(expected), theme + " " + part + " shares " + role)
  for print_name: String in ["Thunderwing", "Hazard", "Reels", "Marquee", "Crossing"]:
   var meshes := fixture.find_children(print_name, "MeshInstance3D", true, false)
   var ink := meshes[0].material_override as ShaderMaterial if not meshes.is_empty() else null
   check(ink != null and ink.get_shader_parameter(role).is_equal_approx(expected), theme + " " + print_name + " ink shares " + role)

func run() -> void:
 var game = load("res://experiments/lighting_lab/lighting_lab.tscn").instantiate()
 root.add_child(game)
 paused = true
 for theme: String in game.ThemeRegistry.IDS:
  game.set_theme(theme)
  var fixture := Node3D.new()
  root.add_child(fixture)
  var pinball: Dictionary = preload("res://scripts/pinball_models.gd").materials(theme)
  var bumper := Node3D.new()
  fixture.add_child(bumper)
  preload("res://scripts/pinball_models.gd").round_bumper(game.presentation, bumper, .2, .5, pinball)
  for slot: String in pinball:
   var mesh := MeshInstance3D.new()
   mesh.mesh = BoxMesh.new()
   mesh.material_override = pinball[slot]
   fixture.add_child(mesh)
  var entries := []
  for type: String in ["one_way_gate", "switch_target", "wall_switch", "spring", "lane_barrier", "diverter", "dash_panel", "moving_bumper", "launch_tube", "score_chute"]:
   var item := {"type": type, "object_id": type, "position": Vector2.ZERO, "rotation_degrees": 0.0, "properties": Objects.defaults(type), "pulse": 0.0, "active": false, "open": false, "state": "a", "pending_state": "", "complete": false, "lanes": [{"lit": false}]}
   if type == "moving_bumper": item.patrol_offset = 0.0
   if type == "score_chute": item.lit_bars = 0
   entries.append(Gimmicks.build(game.presentation, fixture, item))
  var mechanics := preload("res://scripts/authored_act/mechanics_presentation.gd").new()
  fixture.add_child(mechanics)
  mechanics.table = game.presentation
  var rail_properties := Objects.defaults("elevated_rail")
  await mechanics._rail({"object_id": "palette_test", "properties": rail_properties, "path": preload("res://scripts/authored_act/rail_path.gd").build(rail_properties.points)})
  mechanics._spinner({"position": Vector2.ZERO, "rotation_degrees": 0.0, "properties": Objects.defaults("spinner"), "angle": 0.0})
  for mode: String in ["attract", "repel"]:
   mechanics._field({"position": Vector2.ZERO, "properties": {"mode": mode, "radius": 100.0}})
  for field: Dictionary in mechanics.fields:
   for mesh: Node in field.arcs.get_parent().find_children("*", "GeometryInstance3D", true, false):
    check(mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and is_equal_approx(mesh.material_override.albedo_color.a, 0.2), "Magnetic visuals are 20% opaque and shadowless")
  var ring := MeshInstance3D.new()
  ring.mesh = TorusMesh.new()
  ring.material_override = game.presentation.material(Color("ffd568"), 0.08)
  fixture.add_child(ring)
  check(Spin.prepare([ring]) == 1, theme + " ring fixture uses GPU spin")
  var ring_source := ring.material_override
  var bindings := Bindings.new()
  bindings.collect(fixture, theme)
  var stars := fixture.find_children("StarPrint", "MeshInstance3D", true, false)
  check(stars.size() == 2 and stars[0].material_override == stars[1].material_override,
      theme + " spring and bumper share the star print")
  check(bindings.palette_originals.get("palette/hardware_star") == Color("ffce17"),
      theme + " star starts gold independently of the Zone trim")
  var star := stars[0].material_override as ShaderMaterial
  var spin := ring.material_override as ShaderMaterial
  var wing := fixture.find_children("Thunderwing", "MeshInstance3D", true, false)[0].material_override as ShaderMaterial
  var sun: DirectionalLight3D = game.presentation._key_light
  check(bindings.palette_originals.get("palette/hardware_glow") == 0.0, theme + " gameplay emission defaults off")
  check(Spin.is_material(spin) and spin != ring_source, theme + " private light change preserves GPU spin")
  for scale in [0.5, 0.0, 0.5]:
   bindings.apply(scale)
   bindings.apply_palette({"palette/hardware_glow": 1.0, "emission": scale}, sun, false)
   check(is_equal_approx(star.get_shader_parameter("emission_energy"), scale) and
       star.get_shader_parameter("emission_texture") == Gimmicks.Print.STAR, theme + " star lights only its print")
   check(is_equal_approx(wing.get_shader_parameter("signal_energy"), scale), theme + " spinner follows master emission")
   check(is_equal_approx(spin.get_shader_parameter("emission_scale"), 0.72 * scale), theme + " ring keeps its base glow without accumulating")
  bindings.apply(1.0)
  bindings.apply_palette({}, sun, false)
  check(is_zero_approx(star.get_shader_parameter("emission_energy")) and
      is_zero_approx(wing.get_shader_parameter("signal_energy")) and
      is_equal_approx(spin.get_shader_parameter("emission_scale"), 0.08), theme + " daylight resets all signals")
  var values := {}
  check_shared_paint(fixture, bindings.palette_originals, theme)
  for key: String in bindings.palette_originals:
   values[key] = 0.75 if bindings.palette_originals[key] is float else Color("c98e30")
  # Distinct swatches expose accidental cross-wiring. Older records can
  # still contain spinner and dash overrides alongside the shared colors.
  values.merge({"palette/hardware_rubber": Color("4c95ce"), "palette/hardware_trim": Color("cbe8b6"),
      "palette/hardware_mark": Color("f5dec7"), "palette/hardware_face": Color("332397"),
      "palette/hardware_base": Color("1e1623"), "palette/spinner_paddle": Color.RED,
      "palette/dash_frame": Color.GREEN}, true)
  bindings.apply_palette(values, game.presentation._key_light, false)
  check_shared_paint(fixture, values, theme)
  var color_shaders := {}
  for entry: Dictionary in bindings.palette_parameters:
   var actual: Variant = entry.target.get_shader_parameter(entry.property) if entry.shader else entry.target.get(entry.property)
   var expected: Variant = values[entry.key]
   if entry.shader and expected is Color: color_shaders[entry.target] = true
   # Theme-owned tint roles multiply their authored color instead of replacing it.
   if entry.mode == "emission_scale" or entry.mode == "tint": expected = entry.base * expected
   elif entry.mode == "emission_add": expected = entry.base + entry.amount * expected
   elif entry.mode == "haze": expected = entry.unhazed.lerp(expected, entry.amount)
   elif entry.base is Vector3:
    var linear: Color = expected.srgb_to_linear()
    expected = Vector3(linear.r, linear.g, linear.b)
   var matches: bool = is_equal_approx(actual, expected) if expected is float else actual.is_equal_approx(expected)
   check(matches, theme + " cosmetic slot responds: " + entry.key)
  values["ranges/enabled"] = true
  values["ranges/yellow/hue"] = 0.3
  # Hue stacking is a color control. Emission multipliers have numeric values.
  for key: String in bindings.palette_originals:
   if bindings.palette_originals[key] is Color: values["stack/" + key] = false
  bindings.apply_palette(values, game.presentation._key_light, false)
  for material: ShaderMaterial in bindings.range_materials:
   if not str(material.get_meta("atmosphere_hue", "")).is_empty(): continue
   if color_shaders.has(material):
    check(not material.get_shader_parameter("atmosphere_ranges_enabled"), "Cosmetic palette can opt out of selective Hue")
   else:
    check(material.get_shader_parameter("atmosphere_ranges_enabled"), "Numeric emission controls leave selective Hue enabled")
  values.merge({"hue/ramps": 0.4, "saturation/ramps": 0.5, "brightness/ramps": 1.5, "stack/ramps": false})
  bindings.apply_palette(values, game.presentation._key_light, false)
  var ramp_count := 0
  for entry: Dictionary in bindings.hue_parameters:
   if entry.group != "ramps": continue
   ramp_count += 1
   if entry.material is ShaderMaterial:
    check(is_equal_approx(entry.material.get_shader_parameter("atmosphere_hue"), 0.4) and is_equal_approx(entry.material.get_shader_parameter("atmosphere_saturation"), 0.5) and is_equal_approx(entry.material.get_shader_parameter("atmosphere_brightness"), 1.5), theme + " ramp adjustments reach deck")
    check(not entry.material.get_shader_parameter("atmosphere_ranges_enabled"), theme + " ramp can opt out of selective Hue")
  check(ramp_count > 0, theme + " has a ramp surface binding")
  var registry := preload("res://scripts/atmosphere/variants.gd").new()
  registry.directory = "user://hardware-palette-regression"
  var record: Dictionary = registry.baseline()
  record.values = values
  var records: Array[Dictionary] = [record]
  check(registry.save(theme, records, registry.revision(theme)) and registry.read(theme) == records, theme + " cosmetic palette saves and reloads")
  for entry: Dictionary in entries:
   Gimmicks.update(entry)
   if entry.kind == "switch":
    check(entry.material.albedo_color == Color(entry.color).darkened(0.3), "Authored switch identity survives")
    var idle_height: float = entry.pad.position.y
    check(entry.power.visible and is_zero_approx(entry.material.emission_energy_multiplier), "Idle switch retains its unlit power icon")
    entry.item.active = true
    Gimmicks.update(entry)
    check(entry.power.visible and entry.pad.position.y < idle_height and entry.material.emission_energy_multiplier > 0, "Pressed switch lights and lowers without changing its icon")
   if entry.kind == "moving_bumper":
    for role in ["rubber", "base", "face", "trim", "mark"]:
     var source := Gimmicks.Print.finish(game.presentation, role)
     check(bindings.materials.has(source) and bindings.materials[source].albedo_color.is_equal_approx(values["palette/hardware_" + role]), theme + " moving bumper shares " + role)
    entry.item.patrol_offset = -1.0
    Gimmicks.update(entry)
    check(entry.arrows[0][1].visible and not entry.arrows[1][1].visible, "Left arrow leads on return")
    entry.item.patrol_offset = 1.0
    Gimmicks.update(entry)
    check(not entry.arrows[0][1].visible and entry.arrows[1][1].visible, "Right arrow leads on departure")
   if entry.kind == "gate":
    entry.item.open = true
    Gimmicks.update(entry, 0.06)
    check(entry.arms[0].rotation.y > 0 and entry.arms[1].rotation.y < 0 and not entry.panel.visible, "Gate arms open in opposite directions")
    entry.item.open = false
    Gimmicks.update(entry, 0.15)
    check(entry.panel.visible and is_zero_approx(entry.arms[0].rotation.y) and is_zero_approx(entry.arms[1].rotation.y), "Gate returns to its closed pose")
   if entry.kind == "diverter":
    check(entry.indicator.albedo_color == Color("5af1cb"), "Normal diverter identity")
    entry.item.pending_state = "b"
    Gimmicks.update(entry)
    check(entry.indicator.albedo_color == Color("ffc84c"), "Pending diverter identity")
   if entry.kind == "lanes":
    entry.item.complete = true
    Gimmicks.update(entry)
    check(entry.lights[0].albedo_color == Color("b6fff1"), "Completed lane identity")
   if entry.kind == "dash_panel":
    Gimmicks.update(entry, .1)
    var idle_travel: float = entry.travel
    entry.item.pulse = 0.1
    Gimmicks.update(entry, .1)
    var belt := entry.emitters[0].get_active_material(0) as StandardMaterial3D
    check(belt.albedo_color.is_equal_approx(values["palette/hardware_base"]) and belt.emission.is_equal_approx(values["palette/hardware_trim"]), "Moving belt keeps chassis and trim colors")
    check(idle_travel > 0 and belt.uv1_offset.y > idle_travel * 2, "Tread moves forward and speeds up on boost")
    check(belt != null and belt.emission_texture == Gimmicks.Print.DASH and is_equal_approx(belt.emission_energy_multiplier, 3.5), "Edited dash chevrons keep their print and pulse")
  bindings.restore()
  check(ring.material_override == ring_source and is_equal_approx(ring_source.get_shader_parameter("emission_scale"), 0.08),
      theme + " ring source remains at its original energy")
  fixture.free()
 for i in 6: await process_frame
 game.free()
 print("HARDWARE_PALETTE | checks=%d failures=%d" % [checks, failures])
 quit(1 if failures else 0)
