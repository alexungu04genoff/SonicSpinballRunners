extends RefCounted
## One collisionless camera route shared by all board backgrounds. Positions
## use the presentation's world units. Track objects use Act pixels.
const Presentation = preload("res://scripts/themes/themed_presentation.gd")
const Mechanics = preload("res://scripts/authored_act/mechanics_presentation.gd")
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const RailPath = preload("res://scripts/authored_act/rail_path.gd")
const Visitor = preload("res://scripts/decor/fishing_visitor.gd")
const PERIOD := 24.0

# The first three landmarks are the upright, span and round setting. Keep
# additional medium and edge-only models in their own spots along the route.
# Each slot is [base position, maximum width and height, yaw].
const SLOTS := {
	"landmark": [
		[Vector3(-3.85, -.29, -.36), Vector2(3.88, 3.92), .24],
		[Vector3(0, -2.04, -1.42), Vector2(5.18, 2.45), .0],
		[Vector3(14.55, .28, -2.11), Vector2(3.32, 3.62), -.28],
	],
	"large": [
		[Vector3(4.32, -.38, -.43), Vector2(2.08, 2.42), -.38],
		[Vector3(11.57, .04, -1.25), Vector2(2.05, 2.16), .3],
		[Vector3(17.16, -.25, -.9), Vector2(1.7, 2.55), -.22],
		[Vector3(5.73, -.38, .52), Vector2(1.14, 1.86), -.14],
	],
	"medium": [
		[Vector3(-3.76, 0, 1.5), Vector2(1.02, .87), .14],
		[Vector3(4.4, 0, 1.48), Vector2(.98, .83), -.18],
		[Vector3(17.48, 0, 1.46), Vector2(1.31, 1.26), .24],
		[Vector3(6.08, 0, 1.54), Vector2(.91, .86), -.3],
	],
	"small": [
		[Vector3(-2.66, 0, 1.58), Vector2(.6, .61), .22],
		[Vector3(5.47, 0, 1.54), Vector2(.67, .7), -.35],
		[Vector3(10.24, 0, 1.55), Vector2(.6, .89), .19],
	],
}

var table: Presentation
var strip := Node3D.new()
var used := {}

func build(p: Presentation, deck: Array) -> bool:
	table = p
	table.authored_mode = true
	table.terrain_root.add_child(strip)
	strip.name = "BoardPromenade"
	_land(Vector2(18, 2.04), Vector2(PERIOD, .98), 0, true)
	_land(Vector2(2.48, 1.29), Vector2(.71, .54), .39)
	_land(Vector2(-3.78, -.37), Vector2(2.22, 1.51), -.29)
	_land(Vector2(4.18, -.35), Vector2(2.08, 1.53), -.38)
	_land(Vector2(11.57, -1.17), Vector2(1.31, 1.21), .04)
	_land(Vector2(14.55, -2.09), Vector2(1.99, 1.65), .28)
	_land(Vector2(17.16, -.9), Vector2(1.1, 1.03), -.25)
	if table.theme_definition.theme_id == "rooftop_run":
		for i in 24:
			if i not in [7, 8, 9, 12, 13, 14, 15]:
				table.decor_skin.railing(strip, .95, Vector3(i - 5.5, 0, 1.1))
	if not _dress():
		return false
	await _track()
	# Only static scenery repeats. The visitor is a separate live decoration
	# between the two cameras' end positions and cannot pop at the wrap.
	var repeat := strip.duplicate(0) as Node3D
	table.terrain_root.add_child(repeat)
	repeat.position.x = PERIOD
	if "froggy" in deck:
		var big := Visitor.new()
		table.add_child(big)
		big.setup(false)
		big.scale = Vector3.ONE * .87
		big.position = Vector3(PERIOD + 2.48, .38, 1.22)
		# The Spinball fishing rig already turns his head by 0.42 radians.
		big.rotation.y = PI - .42
	return true

func seek(phase: float) -> void:
	var x := 10.0 + PERIOD * phase
	table.camera.position = Vector3(x, 2.12, 8.85)
	table.camera.look_at(Vector3(x, 1.12, 0))
	# The Rooftop district repeats in world space. Keep the other Zones'
	# bounded backdrops centered on the camera, with a gentle distant drift.
	if table.theme_definition.theme_id != "rooftop_run":
		table.scenery_root.position.x = x - 1.15 * sin(TAU * phase)

func _land(center: Vector2, half_size: Vector2, top: float, street := false) -> void:
	var polygon := PackedVector2Array()
	var shape := [Vector2(-1,-1), Vector2(1,-1), Vector2(1,1), Vector2(-1,1)]
	if not street:
		shape = [Vector2(-1,-1), Vector2(.83,-1), Vector2(1,-.79), Vector2(1,.70),
			Vector2(.86,1), Vector2(-.80,1), Vector2(-1,.72)]
	for corner: Vector2 in shape:
		polygon.append((center + corner * half_size) / table.SCALE)
	var zone := table.theme_definition
	table._grass = zone.top_material
	# Carry the Act's exterior facade down to the bottom of the frame. The
	# Rooftop masonry bank shares its continuous brick finish with the hills.
	table._cliff = zone.cliff_material
	if street:
		table._cliff = zone.side_material if zone.theme_id == "rooftop_run" else (
			Presentation.TerrainFacade.material(zone.cliff_material, 0, zone.side_material))
	var parent := table.terrain_root if street else strip
	table._make_land(polygon, 4.5, parent, top, 0 if street else .06)
	if street and zone.has_method("wrap_facade_mesh"):
		var cliff := parent.get_node("CheckerCliff") as MeshInstance3D
		cliff.mesh = zone.wrap_facade_mesh(cliff.mesh, polygon)

func _track() -> void:
	var track := Mechanics.new()
	strip.add_child(track)
	var loop := {"type": "sonic_loop", "object_id": "Promenade", "position": Vector2(784, 168),
		"rotation_degrees": 88.0, "properties": {"scale": 1.68, "direction": "clockwise"}}
	loop.properties = Objects.properties(loop)
	var hill := _hill("Crest", 1020, 1680, 139)
	var rise := _hill("Lookout", -242, 149, 63)
	await track.build(table, {"objects": [{"mechanic": loop}, {"mechanic": hill}, {"mechanic": rise}]}, false)

func _hill(id: String, start: float, end: float, height: float) -> Dictionary:
	var points := PackedVector2Array([Vector2(start, 236), Vector2((start + end) / 2, 236), Vector2(end, 236)])
	var ramp := {"type": "elevated_rail", "object_id": id,
		"properties": {"points": points, "terrain_ramp": true, "width": 114.0, "height": height}}
	ramp.properties = Objects.properties(ramp)
	ramp.path = RailPath.build(ramp.properties.points, ramp.properties.terrain_ramp)
	return ramp

func _dress() -> bool:
	var skin := table.decor_skin
	for tier: String in skin.pools:
		var slots: Array = SLOTS.get(tier, [])
		var models := {}
		for hint in ["either", "surface", "edge"]:
			var choices: Array = skin.variants_for({"slot_type": tier, "placement_hint": hint})
			for index in choices.size():
				var id: String = choices[index]
				if not models.has(id):
					models[id] = {"slot_type": tier, "placement_hint": hint, "slot_id": id,
						"variant_mode": "fixed", "variant_index": index}
		if models.size() > slots.size() or models.is_empty():
			push_error("Check board slots for %s / %s" % [skin.skin_id, tier])
			return false
		var index := 0
		for id: String in models:
			var prop: Node3D = skin.instantiate_slot("Board", models[id])
			if prop == null or not _place(prop, slots[index]):
				push_error("Cannot place %s / %s" % [skin.skin_id, id])
				return false
			used[tier + "/" + id] = true
			index += 1
	return true

func _place(prop: Node3D, slot: Array) -> bool:
	# Fit the complete model uniformly. Keep the proportions, materials and
	# internal transforms supplied by the editor's slot factory.
	strip.add_child(prop)
	prop.rotate_y(slot[2])
	var bounds := AABB()
	var parts: Array[Node] = [prop]
	parts.append_array(prop.find_children("*", "VisualInstance3D", true, false))
	for part in parts:
		if part is not VisualInstance3D:
			continue
		var box: AABB = part.global_transform * part.get_aabb()
		if box.has_surface():
			bounds = bounds.merge(box) if bounds.has_surface() else box
	if not bounds.has_surface():
		return false
	var size: Vector2 = slot[1]
	var factor := minf(size.x / maxf(.05, bounds.size.x), size.y / maxf(.05, bounds.size.y))
	var base := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	prop.scale *= factor
	prop.position = slot[0] + (prop.position - base) * factor
	return true
