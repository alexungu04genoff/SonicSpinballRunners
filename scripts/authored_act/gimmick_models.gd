extends RefCounted
## Original procedural low-poly hardware. This file creates no physics objects.
const Print = preload("res://scripts/authored_act/hardware_print.gd")
const Hardware := preload("res://scripts/atmosphere/hardware_palette.gd")
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const Shadows = preload("res://scripts/authored_act/gimmick_shadows.gd")
const STYLES := {
 "green_hill": ["705339", "f5c65c", "69e4a3", "flap"],
 "rooftop_run": ["384b55", "e0ba77", "fff0be", "ironwork"],
 "casino_night": ["302667", "ffd052", "ff55c8", "neon"],
 "aquarium_park": ["263f5b", "eacb96", "62e9fa", "lantern"],
 "ice_cap": ["658ec1", "c8eeff", "87f5ff", "crystal"],
}

static func build(p, parent: Node3D, item: Dictionary) -> Dictionary:
 var root := Node3D.new()
 root.name = item.type.to_pascal_case() + "_" + str(item.object_id)
 root.position = p.map_point(item.position)
 root.rotation.y = -deg_to_rad(float(item.rotation_degrees))
 root.set_meta("object_id", item.object_id)
 parent.add_child(root)
 var palette: Array = STYLES.get(p._pinball_theme_id(), STYLES.green_hill)
 var style := {"body": Hardware.material(p, "mechanism_body", Color(palette[0])), "trim": Hardware.material(p, "mechanism_trim", Color(palette[1])), "light": Hardware.material(p, "mechanism_light", Color(palette[2]), 1.8), "kind": palette[3]}
 var entry := _build_parts(p, root, item, style)
 # Slingshot rubber is the one independently scaled mesh leaf. Other movement
 # belongs to a parent (gate panel, spring pad, switch pad, diverter arm).
 Shadows.combine(root, p.has_method("stream_checkpoint"), [entry.rubber] if entry.get("kind") == "slingshot" else [])
 return entry

static func _build_parts(p, root: Node3D, item: Dictionary, style: Dictionary) -> Dictionary:
 match item.type:
  "launch_tube": return preload("res://scripts/authored_act/launch_tube_visual.gd").build(p, root, item, style)
  "moving_bumper": return _moving_bumper(p, root, item, style)
  "score_chute": return _score_chute(p, root, item, style)
  "one_way_gate": return _gate(p, root, item, style)
  "switch_target": return _switch(p, root, item, style)
  "wall_switch":
   var mount := Node3D.new()
   mount.position.y = Objects.switch_radius(item) * p.SCALE
   mount.rotation.x = -PI / 2.0
   root.add_child(mount)
   var entry := _switch(p, mount, item, style)
   entry.pad.rotation.y = PI
   mount.scale.y *= 0.4
   entry["root"] = root
   return entry
  "drop_target_bank": return _drop_bank(p, root, item, style)
  "slingshot": return _slingshot(p, root, item, style)
  "spring": return _spring(p, root, item)
  "lane_barrier": return _lanes(p, root, item, style)
  "diverter": return _diverter(p, root, item, style)
  "dash_panel": return _dash_panel(p, root, item, style)
 return {}

static func _box(p, parent: Node3D, size: Vector3, at: Vector3, mat: Material, label: String) -> MeshInstance3D:
 var mesh := BoxMesh.new()
 mesh.size = size
 var node: MeshInstance3D = p.mesh_node(mesh, mat, at, parent)
 node.name = label
 return node

static func _disc(p, parent: Node3D, radius: float, height: float, at: Vector3, mat: Material, label: String, segments := 16) -> MeshInstance3D:
 var mesh: CylinderMesh = p.cylinder(radius, height)
 mesh.radial_segments = segments
 var node: MeshInstance3D = p.mesh_node(mesh, mat, at, parent)
 node.name = label
 return node

static func _moving_bumper(p, root: Node3D, item: Dictionary, _style: Dictionary) -> Dictionary:
 var width: float = float(item.properties.width) * p.SCALE
 var puck := Node3D.new()
 puck.name = "Sidewinder"
 root.add_child(puck)
 var ink := Print.enamel(p, Print.INK)
 var red := Print.enamel(p, Print.RED)
 var gold := Print.enamel(p, Print.GOLD)
 var blue := Print.enamel(p, Print.BLUE)
 for layer in [[.5, .029, .058, ink], [.5, .09, .064, red], [.46, .13, .022, gold], [.412, .146, .015, ink]]:
  var disc := _disc(p, puck, width * layer[0], layer[2], Vector3.UP * layer[1], layer[3], "Oval")
  disc.scale.z = .48
 var bearing := Node3D.new()
 puck.add_child(bearing)
 _disc(p, bearing, width * .16, .026, Vector3.UP * .164, Print.enamel(p, Print.PEARL), "Hub", 12)
 _disc(p, bearing, width * .113, .01, Vector3.UP * .181, ink, "Socket", 10)
 _disc(p, bearing, width * .077, .018, Vector3.UP * .191, red, "Nut", 6)
 _box(p, bearing, Vector3(width * .108, .003, width * .024), Vector3.UP * .201, ink, "Slot")
 var arrows := []
 for side: float in [-1.0, 1.0]:
  var at := Vector3(width * .285 * side, .154, 0)
  var panel := PackedVector2Array([Vector2(-.11,-.123), Vector2(.022,-.107),
      Vector2(.142,0), Vector2(.022,.107), Vector2(-.11,.123)])
  for i in panel.size(): panel[i] *= Vector2(side,1) * width / p.SCALE
  p.mesh_node(p._prism(panel,.021,blue,blue), null, at, puck)
  var arrow := Print.label(p, puck, at + Vector3.UP * .023, Vector2(.19,.16) * width, Print.CHEVRON)
  arrow.rotation.y = -side * PI / 2
  arrows.append(arrow)
 return {"kind": "moving_bumper", "item": item, "root": root, "puck": puck,
  "bearing": bearing, "arrows": arrows, "lead": Print.enamel(p, Print.GOLD, Print.CHEVRON),
  "trail": Print.enamel(p, Print.STEEL.darkened(.32), Print.CHEVRON),
  "last_offset": 0.0, "heading": -1 if item.properties.starting_direction == "left" else 1}

static func _score_chute(p, root: Node3D, item: Dictionary, _style: Dictionary) -> Dictionary:
 var width: float = float(item.properties.width) * p.SCALE
 var height := minf(.044, width * .08)
 var red := Print.enamel(p, Print.RED)
 var gold := Print.enamel(p, Print.GOLD)
 var steel := Print.enamel(p, Print.STEEL)
 var rows := []
 var handles := []
 _box(p, root, Vector3(width, height * .42, width * .89), Vector3.UP * height * .21,
     Print.enamel(p, Print.INK), "CrownMint")
 for side: float in [-1, 1]:
  var at := Vector3(side * width * .48, .0, .0)
  _box(p, root, Vector3(.14*width, height*1.65, .94*width), at + Vector3.UP*height*.825, red, "ChuteGuide")
  Print.label(p, root, at + Vector3.UP * (height*1.65+.001), Vector2(.12,.9)*width, Print.MARQUEE)
  var lever := Node3D.new()
  lever.position = at + Vector3.UP * height
  root.add_child(lever)
  _box(p, lever, Vector3(.124*width,.02,.025), Vector3.RIGHT * side * width * .091, gold, "Arm")
  _disc(p, lever, width * .052, .042, Vector3.RIGHT * side * width * .162, red, "Handle", 8)
  handles.append(lever)
 # Each bank of three symbols shares a printed strip and a short mechanical stroke.
 for i in 3:
  var row := Node3D.new()
  row.position = Vector3(0, height * .64, (i - 1) * width * .30)
  root.add_child(row)
  _box(p, row, Vector3(.8*width, height*.71, .28*width), Vector3.ZERO, steel, "Reel")
  var face := Print.label(p, row, Vector3.UP * (height*.36+.001), Vector2(.8,.275)*width, Print.REELS)
  var active := Print.label(p, row, face.position, Vector2(.8,.275)*width, Print.REELS)
  for strip: MeshInstance3D in [face, active]:
   var material: StandardMaterial3D = strip.material_override.duplicate()
   material.uv1_scale = Vector3(1,.245,1)
   material.uv1_offset.y = .0025 + .25 * (3 if strip == active else i)
   if strip == active:
    material.emission_enabled = true
    material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
    material.emission = Color("fff3dc")
    material.emission_texture = Print.REELS
    material.emission_energy_multiplier = .38
   strip.material_override = material
  active.visible = false
  rows.append({"root": row, "idle": face, "lit": active, "stroke": 0.0})
 return {"kind": "score_chute", "item": item, "root": root, "rows": rows, "handles": handles, "height": height}


static func _gate(p, root: Node3D, item: Dictionary, style: Dictionary) -> Dictionary:
 var width: float = float(item.properties.width) * p.SCALE
 root.set_meta("gate_style", style.kind)
 var panel := Node3D.new()
 panel.name = "StopBars"
 root.add_child(panel)
 var arms := []
 var ink := Print.enamel(p, Print.INK)
 var red := Print.enamel(p, Print.RED)
 var gold := Print.enamel(p, Print.GOLD)
 var blue := Print.enamel(p, Print.BLUE)
 var span := width * .434
 for side: float in [-1.0, 1.0]:
  var hinge := Vector3(side * width * .45,0,0)
  _box(p, root, Vector3(width*.108,.07,.124), hinge + Vector3.UP*.035, style.body, "HingeSeat")
  _disc(p, root, minf(.05,width*.06),.145,hinge+Vector3.UP*.103,blue,"Hinge",8)
  _disc(p, root, minf(.04,width*.05),.022,hinge+Vector3.UP*.186,red,"PivotCap",8)
  var arm := Node3D.new()
  arm.position = hinge + Vector3.UP * .096
  root.add_child(arm)
  arms.append(arm)
  _box(p, arm, Vector3(span,.103,.059), Vector3(-side*span*.5,0,0), gold, "Counterweight")
  for i in 4:
   var offset := span * (.16 + i * .179)
   var band := _box(p, arm, Vector3(.087*span,.107,.063), Vector3(-side*offset,0,0), ink, "Band")
   band.rotation.y = side * .14
  _box(p, arm, Vector3(span*.24,.126,.08), Vector3(-side*span*.89,0,0), red, "EndStop")
  _box(p, arm, Vector3(span*.16,.004,.021), Vector3(-side*span*.89,.065,0), Print.enamel(p, Print.PEARL), "Bar")
  _box(p, panel, Vector3(span*.16,.022,.005), Vector3(hinge.x-side*span*.89,.105,.041), style.light, "StateLight")
 for i in 2:
  var size := minf(.24, width * .47)
  Print.label(p,root,Vector3(0,.006,.081+size*(.25+i*.49)),Vector2(size,size*.44),
      Print.CHEVRON,Print.MINT,"AllowedDirection")
 return {"item": item, "root": root, "panel": panel, "arms": arms, "kind": "gate",
  "opening": 1.0 if item.get("open", false) else 0.0}

static func _switch(p, root: Node3D, item: Dictionary, _style: Dictionary) -> Dictionary:
 root.scale = Vector3.ONE * float(Objects.properties(item).scale)
 var radius: float = Objects.SWITCH_RADIUS * p.SCALE
 var color: Color = Objects.COLORS[item.properties.color]
 _disc(p, root, radius, .042, Vector3.UP*.021, Print.enamel(p,Print.INK), "OctagonalHousing", 10)
 _disc(p, root, radius*.89, .014, Vector3.UP*.049, Print.enamel(p,Print.GOLD), "Bezel", 12)
 _disc(p, root, radius*.81, .009, Vector3.UP*.0605, Print.enamel(p,Print.INK), "Gasket", 12)
 var pad := Node3D.new()
 pad.name = "PressPad"
 root.add_child(pad)
 var material: StandardMaterial3D = p.material(color.darkened(.3))
 Hardware.protect(material)
 material.emission_enabled = true
 material.emission = color
 material.emission_energy_multiplier = 0.0
 var button := _disc(p, pad, radius*.74, .055, Vector3.ZERO, material, "ColoredButton", 12)
 button.mesh.top_radius *= .91
 var size := Vector2.ONE * radius * 1.03
 var power := Print.label(p, pad, Vector3.UP*.029, size, Print.POWER, Print.PEARL, "Power")
 var check := Print.label(p, pad, Vector3.UP*.029, size, Print.CHECK, Print.PEARL, "Latched")
 check.visible = false
 return {"item": item, "root": root, "pad": pad, "material": material, "color": color,
  "kind": "switch", "emitters": [button], "power": power, "check": check}

static func _spring(p, root: Node3D, item: Dictionary) -> Dictionary:
 var red := Print.enamel(p, Objects.COLORS[item.properties.color])
 var blue := Print.enamel(p, Print.BLUE)
 var yellow := Print.enamel(p, Print.GOLD)
 var steel := Print.enamel(p, Print.STEEL)
 var radius: float = float(item.properties.width) * p.SCALE * .5
 var seat := Vector3.BACK * radius * .25
 _disc(p, root, radius*.65, radius*.18, seat+Vector3.UP*radius*.09, blue, "SpringFoot", 12)
 _disc(p, root, radius*.59, radius*.056, seat+Vector3.UP*radius*.2, yellow, "CoilSeat", 12)
 var shaft := Node3D.new()
 root.add_child(shaft)
 shaft.position = seat + Vector3.UP * radius * .21
 _disc(p,shaft,radius*.24,radius*.72,Vector3.UP*radius*.36,Print.enamel(p, Print.INK),"Piston",8)
 var spring := preload("res://scripts/authored_act/launch_tube_visual.gd").coil_mesh(radius*.43,radius*.71,radius*.058)
 var coil: MeshInstance3D = p.mesh_node(spring,steel,Vector3.ZERO,shaft)
 coil.name = "MetalCoil"
 coil.rotation.x = -PI*.5
 var pad := Node3D.new()
 pad.name = "SpringPad"
 pad.position = Vector3.UP * radius * .93
 pad.rotation.x = deg_to_rad(-12.0)
 pad.scale.z = .83
 root.add_child(pad)
 _disc(p,pad,radius,radius*.24,Vector3.UP*radius*.02,red,"RoundedPad",12)
 _disc(p,pad,radius*.89,radius*.055,Vector3.UP*radius*.164,yellow,"YellowRim",12)
 _disc(p,pad,radius*.763,radius*.108,Vector3.UP*radius*.237,blue,"BlueInset",12)
 Print.label(p,pad,Vector3.UP*radius*.30,Vector2.ONE*radius*1.21,Print.STAR,Print.GOLD,"StarPrint")
 for side: float in [-1,1]:
  _box(p,pad,Vector3(.1,.04,.32)*radius,Vector3(side*.865,.20,0)*radius,Print.enamel(p,Print.PEARL),"Key")
 Print.label(p,root,Vector3(0,.005,-radius*1.22),Vector2(.6,.335)*radius,Print.CHEVRON,Print.GOLD,"LaunchDirection")
 return {"item": item, "root": root, "pad": pad, "rest": pad.position, "shaft": shaft, "kind": "spring"}

static func update(entry: Dictionary, delta := 0.0) -> void:
 var item: Dictionary = entry.item
 match entry.kind:
  "launch_tube": preload("res://scripts/authored_act/launch_tube_visual.gd").update(entry)
  "teleporter": preload("res://scripts/authored_act/teleporter.gd").animate(entry, delta)
  "moving_bumper":
   var offset := float(item.patrol_offset)
   entry.puck.position = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(item.rotation_degrees))) * offset * TablePresentation.SCALE
   entry.bearing.rotation.y = -offset * .12
   if not is_equal_approx(offset,entry.last_offset):
    entry.heading = signf(offset - entry.last_offset)
    entry.last_offset = offset
   entry.arrows[0].material_override = entry.lead if entry.heading < 0 else entry.trail
   entry.arrows[1].material_override = entry.lead if entry.heading > 0 else entry.trail
  "score_chute":
   var kick := 0.0
   for i in entry.rows.size():
    var row: Dictionary = entry.rows[i]
    var active: bool = i < int(item.lit_bars)
    if active != row.lit.visible:
     row.stroke = 1.0 if active else 0.0
     row.lit.visible = active
     row.idle.visible = not active
    row.stroke = maxf(0.0, row.stroke - delta * 7.5)
    var press := sin(PI * float(row.stroke))
    row.root.position.y = float(entry.height) * (.64 - .21 * press)
    kick = maxf(kick,press)
   for handle: Node3D in entry.handles: handle.rotation.y = signf(handle.position.x) * kick * .83
  "drop_target_bank":
   for i in entry.pads.size():
    var progress := float(item.targets[i].retraction)
    entry.pads[i].scale.y = maxf(.04, 1.0 - progress)
    entry.pads[i].visible = progress < 1.0
    entry.lamps[i].visible = progress > .5
  "slingshot":
   var stroke := sin(PI * clampf(float(item.pulse) / .2, 0.0, 1.0))
   entry.rubber.scale.y = 1.0 + stroke * .35
   entry.shoe.position.z = .029 * stroke
   for brace: Node3D in entry.braces:
    brace.rotation.y = signf(brace.position.x) * stroke * .12
  "gate":
   entry.panel.visible = not item.open
   entry.opening = move_toward(entry.opening, 1.0 if item.open else 0.0, delta * 8.0 if delta > 0 else 1.0)
   for arm: Node3D in entry.arms:
    arm.rotation.y = -signf(arm.position.x) * entry.opening * 1.49
  "switch":
   entry.power.visible = not item.active
   entry.check.visible = item.active
   entry.pad.position.y = 0.052 if item.active else 0.105
   entry.material.albedo_color = entry.color if item.active else Color(entry.color).darkened(0.3)
   entry.material.emission_energy_multiplier = 1.0 if item.active else 0.0
  "spring":
   var compression := sin(clampf(float(item.pulse) / .2, 0.0, 1.0) * PI) * .40
   entry.pad.position.y = entry.rest.y * (1.0 - compression)
   entry.shaft.scale.y = 1.0 - compression * 1.29
  "lanes":
   for i in entry.lights.size():
    var light: StandardMaterial3D = entry.lights[i]
    var lit: bool = item.lanes[i].lit and item.properties.completion_mode == "light_all"
    light.albedo_color = Color("b6fff1") if item.complete else (Color("4affaa") if lit else Color("286876"))
    light.emission = light.albedo_color
    light.emission_energy_multiplier = 2.8 if item.complete else (1.6 if lit else 0.25)
   entry.label.visible = item.complete
  "diverter":
   entry.arm.rotation.y = -deg_to_rad(float(item.properties.state_a_angle if item.state == "a" else item.properties.state_b_angle))
   entry.route.rotation.y = PI*.5 if item.state == "a" else -PI*.5
   entry.indicator.albedo_color = Color("ffc84c") if item.pending_state != "" else Color("5af1cb")
  "dash_panel":
   # Attachment may replace the material with a Zone-owned palette copy.
   for mesh: MeshInstance3D in entry.emitters:
    for surface in mesh.mesh.get_surface_count():
     var material := mesh.get_active_material(surface) as StandardMaterial3D
     if material != null: material.emission_energy_multiplier = (3.5 if item.pulse > 0.0 else 1.5) * float(material.get_meta("atmosphere_emission_multiplier", 1.0))

static func _lanes(p, root: Node3D, item: Dictionary, style: Dictionary) -> Dictionary:
 var dark := Hardware.fixed(p, "mechanism_body", 0.0, false, "lane_chassis")
 var radius: float = float(item.properties.post_radius) * p.SCALE
 var blue := Print.enamel(p, Print.BLUE)
 var gold := Print.enamel(p, Print.GOLD)
 var red := Print.enamel(p, Print.RED)
 var lights: Array[StandardMaterial3D] = []
 var emitters: Array[MeshInstance3D] = []
 for point: Vector2 in item.properties.points:
  var at := Vector3(point.x * p.SCALE, 0, point.y * p.SCALE)
  _disc(p,root,radius,.055,at+Vector3.UP*.0275,dark,"PostFoot",8)
  _disc(p,root,radius*.81,.162,at+Vector3.UP*.132,blue,"BarrierPost",8)
  _disc(p,root,radius*.92,.038,at+Vector3.UP*.214,dark,"Rubber",8)
  _disc(p,root,radius*.92,.042,at+Vector3.UP*.254,gold,"BellRim",8)
  var bell := _disc(p,root,radius*.82,.067,at+Vector3.UP*.308,red,"Bell",8)
  bell.mesh.top_radius *= .74
  for side: float in [-1,1]:
   _box(p,root,Vector3(radius*.55,.107,.009),at+Vector3(0,.132,radius*.774*side),style.light,"PostStatusStrip")
 for i in item.properties.points.size() - 1:
  var a: Vector2 = item.properties.points[i]
  var b: Vector2 = item.properties.points[i + 1]
  var center := (a + b) * 0.5
  var material: StandardMaterial3D = p.material(Color("286876"), 0.25)
  Hardware.protect(material)
  lights.append(material)
  var span := maxf(.01, a.distance_to(b) * p.SCALE - 2.0 * radius)
  var bed := _box(p, root, Vector3(span+.024,.012,.135),p.map_point(center,.007),dark,"LaneFrame")
  bed.rotation.y = -(b-a).angle()
  var strip := _box(p, root, Vector3(span,.006,.097),p.map_point(center,.016),material,"PassingLane_%d" % (i+1))
  strip.rotation.y = -(b - a).angle()
  emitters.append(strip)
 var label := Label3D.new()
 label.text = "LANE SET COMPLETE"
 label.font_size = 36
 label.pixel_size = 0.002
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.modulate = Color("a3ffe0")
 var midpoint: Vector2 = (item.properties.points[0] + item.properties.points[-1]) * 0.5
 label.position = Vector3(midpoint.x * p.SCALE, 0.66, midpoint.y * p.SCALE)
 root.add_child(label)
 return {"item": item, "root": root, "lights": lights, "label": label, "kind": "lanes", "emitters": emitters}

static func _diverter(p, root: Node3D, item: Dictionary, style: Dictionary) -> Dictionary:
 var length: float = float(item.properties.length) * p.SCALE
 var red := Print.enamel(p, Print.RED)
 var gold := Print.enamel(p, Print.GOLD)
 var ink := Print.enamel(p, Print.INK)
 var radius := minf(.09, length*.165)
 _disc(p, root, radius*1.12, .085, Vector3.UP*.044, style.body, "RoutingHub", 10)
 var arm := Node3D.new()
 arm.name = "RoutingArm"
 root.add_child(arm)
 _box(p, arm, Vector3(length-.08,.15,.08), Vector3.UP*.088, ink, "PhysicalBarrier")
 _box(p, arm, Vector3(length-.08,.057,.085), Vector3.UP*.181, red, "ArmCap")
 for side: float in [-1,1]:
  _disc(p,arm,.04,.196,Vector3(side*(length*.5-.04),.112,0),red,"RoundedEnd",8)
  var direction := Print.label(p,arm,Vector3(side*length*.274,.211,0),
      Vector2(length*.32,.078),Print.CROSSING)
  if side < 0: direction.rotation.y = PI
  for i in 3:
   var along := side * length * (.16+i*.115)
   _box(p,arm,Vector3(length*.045,.107,.084),Vector3(along,.10,0),gold,"KickPlate")
 _disc(p,arm,radius,.045,Vector3.UP*.223,gold,"Dial",10)
 var indicator: StandardMaterial3D = p.material(Color("5af1cb"), .24)
 Hardware.protect(indicator)
 var indicator_mesh := _disc(p,arm,radius*.77,.023,Vector3.UP*.257,indicator,"PendingStateIndicator",10)
 var route := Print.label(p,arm,Vector3.UP*.271,Vector2(1.05,.82)*radius,Print.CHEVRON,Print.INK)
 root.set_meta("diverter_style", style.kind)
 return {"item": item, "root": root, "arm": arm, "indicator": indicator, "route": route, "kind": "diverter", "emitters": [indicator_mesh]}

static func _dash_panel(p, root: Node3D, item: Dictionary, style: Dictionary) -> Dictionary:
 # Keep the authored footprint and a single luminous print across the conveyor.
 var width: float = float(item.properties.width) * p.SCALE
 var dark := Hardware.fixed(p, "dash_chassis")
 var violet := Hardware.fixed(p, "dash_frame", 0.15)
 var cyan := Hardware.fixed(p, "dash_chevrons", 1.5, true)
 var emitters: Array[MeshInstance3D] = []
 _box(p, root, Vector3(width, 0.035, 0.36), Vector3(0, 0.0175, 0), dark, "DashChassis")
 for side: float in [-1.0, 1.0]:
  var axle := side * (width * .5 - .0175)
  _box(p,root,Vector3(.035,.025,.32),Vector3(axle,.0425,0),violet,"VioletFrame")
  for end: float in [-1.0,1.0]:
   var roller := _disc(p,root,.026,.035,Vector3(axle,.034,end*.153),violet,"BeltRoller",8)
   roller.rotation.z = PI*.5
  _box(p,root,Vector3(.018,.007,.13),Vector3(axle,.057,0),dark,"RailSlot")
  for offset: float in [-0.12, 0.12]:
   _disc(p, root, 0.011, 0.006, Vector3(side * (width * 0.5 - 0.0175), 0.058, offset), style.trim, "FrameBolt", 6)
 var belt_width := minf(width * .78, width-.076)
 var axle := _disc(p,root,.022,width-.068,Vector3(0,.026,.153),Print.enamel(p,Print.STEEL),"RearAxle",8)
 axle.rotation.z = PI * .5
 # Keep the belt and its pulse on separate palette controls.
 cyan.albedo_color = dark.albedo_color
 Hardware.Palette.tag(cyan, "albedo_color", "dash_chassis")
 cyan.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
 cyan.emission_texture = Print.DASH
 var belt := PlaneMesh.new()
 belt.size = Vector2(belt_width,.294)
 var print_mesh: MeshInstance3D = p.mesh_node(belt,cyan,Vector3(0,.038,-.014),root)
 print_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 print_mesh.name = "DashBelt"
 emitters.append(print_mesh)
 return {"item": item, "root": root, "material": cyan, "kind": "dash_panel", "emitters": emitters}

static func bind_instance_materials(entry: Dictionary) -> void:
 # Baked meshes may share immutable materials, but state lights belong to one
 # resident Act. Animation must update the exact materials used by its meshes.
 if entry.kind == "lanes":
  entry.lights = entry.lights.duplicate()
  for i in entry.lights.size():
   entry.lights[i] = entry.lights[i].duplicate()
   entry.emitters[i].material_override = entry.lights[i]
 elif entry.kind in ["switch", "dash_panel", "diverter"]:
  var key := "indicator" if entry.kind == "diverter" else "material"
  entry[key] = entry[key].duplicate()
  for mesh: MeshInstance3D in entry.emitters: mesh.material_override = entry[key]

static func _slingshot(p, root: Node3D, item: Dictionary, _style: Dictionary) -> Dictionary:
 var width: float = float(item.properties.width) * p.SCALE
 var blue := Print.enamel(p, Print.BLUE)
 var gold := Print.enamel(p, Print.GOLD)
 var red := Print.enamel(p, Print.RED)
 var ink := Print.enamel(p, Print.INK)
 var radius := minf(.04, width*.072)
 _box(p,root,Vector3(width-radius,.043,.075),Vector3.UP*.022,ink,"Chassis")
 var rubber := _box(p,root,Vector3(width-radius*2,.051,.023),Vector3(0,.067,-.03),red,"ActiveRubber")
 var braces := []
 for side: float in [-1, 1]:
  var at := Vector3(side*(width*.5-radius),0,0)
  _disc(p,root,radius,.107,at+Vector3.UP*.054,blue,"Spool",10)
  _disc(p,root,radius*.84,.018,at+Vector3.UP*.116,gold,"Clamp",8)
  _disc(p,root,radius*.43,.01,at+Vector3.UP*.13,ink,"Socket",6)
  var brace := Node3D.new()
  brace.position = at
  root.add_child(brace)
  braces.append(brace)
  _box(p,brace,Vector3(width*.37,.025,.027),Vector3(-side*width*.224,.093,-.018),red,"Band")
  var rod := _box(p,brace,Vector3(width*.28,.018,.02),Vector3(-side*width*.25,.09,.013),
      Print.enamel(p, Print.STEEL),"SpringRod")
  rod.rotation.z = -side * .13
  var x := side * width * .341
  _box(p,root,Vector3(width*.115,.09,.081),Vector3(x,.073,0),blue,"Cleat")
  Print.label(p,root,Vector3(x,.12,0),Vector2(width*.09,.059),Print.CHEVRON,Print.PEARL)
 var shoe := Node3D.new()
 root.add_child(shoe)
 _box(p,shoe,Vector3(width*.217,.07,.08),Vector3.UP*.09,red,"ReleaseShoe")
 _box(p,shoe,Vector3(width*.205,.014,.078),Vector3.UP*.132,gold,"ShoeCap")
 Print.label(p,shoe,Vector3.UP*.141,Vector2(width*.174,.069),Print.CHEVRON,Print.BLUE)
 return {"kind": "slingshot", "item": item, "root": root, "rubber": rubber, "braces": braces, "shoe": shoe}

static func _drop_bank(p, root: Node3D, item: Dictionary, _style: Dictionary) -> Dictionary:
 var pads := []
 var lamps := []
 var width: float = float(item.properties.target_size) * p.SCALE
 var blue := Print.enamel(p,Print.BLUE)
 var ink := Print.enamel(p,Print.INK)
 var trim := Print.enamel(p,Objects.COLORS[item.properties.color])
 var height := clampf(width,.145,.265)
 var points := PackedVector2Array([Vector2(-.49,-.28),Vector2(-.37,-.5),Vector2(.37,-.5),
     Vector2(.49,-.28),Vector2(.47,.18),Vector2(0,.54),Vector2(-.47,.18)])
 for i in points.size(): points[i] *= Vector2(width,height) / p.SCALE
 var shield: ArrayMesh = p._prism(points,.055,blue,blue)
 for offset: Vector2 in Objects.drop_positions(item):
  var at: Vector3 = p.map_point(offset)
  _box(p,root,Vector3(width+.016,.024,.138),at+Vector3.UP*.012,ink,"TargetSocket")
  _box(p,root,Vector3(width*.78,.006,.02),at+Vector3(0,.026,.053),trim,"BankColor")
  var lamp := Node3D.new()
  lamp.position = at
  root.add_child(lamp)
  _box(p,lamp,Vector3(width*.78,.006,.02),Vector3(0,.031,.053),Print.enamel(p,Print.MINT),"Down")
  lamps.append(lamp)
  var pad := Node3D.new()
  pad.position = at
  root.add_child(pad)
  var face := Node3D.new()
  face.position.y = height*.54+.016
  face.rotation.x = PI*.37
  pad.add_child(face)
  p.mesh_node(shield,null,Vector3.DOWN*.0275,face).name = "Kite"
  _box(p,face,Vector3(width*.58,.06,.021),Vector3(0,0,-height*.48),Print.enamel(p,Print.RED),"Cap")
  for side: float in [-1,1]:
   var crest := Print.label(p,face,Vector3.UP*side*.029,Vector2(width*.82,height*.84),Print.CREST)
   if side < 0: crest.rotation.z = PI
  pads.append(pad)
 return {"kind": "drop_target_bank", "root": root, "item": item, "pads": pads, "lamps": lamps}
