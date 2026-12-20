extends RefCounted
## Model IDs stay independent of lighting. Each record describes one editable
## source item, even if several placement hints offer the same decor variant.
const Registry = preload("res://scripts/themes/theme_registry.gd")
const Variants = preload("res://scripts/atmosphere/variants.gd")
const Slots = preload("res://scripts/act_editor/decor_slots.gd")
const Shapes = preload("res://scripts/act_editor/terrain_shapes.gd")
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const Plan = preload("res://scripts/prototype/run_plan.gd")
const SHOWCASE := "res://data/acts/Experiments/atmosphere_review.tres"
const COURTS := ["Traversal", "Routing", "Scoring", "Launch"]

static func decor(skin: RefCounted) -> Dictionary:
 var entries := {}
 for size: String in Slots.TYPES:
  for hint: String in Slots.HINTS:
   var slot := {"slot_id": "preview", "slot_type": size, "placement_hint": hint,
    "position": Vector2.ZERO, "rotation_degrees": 0.0, "variant_mode": "fixed"}
   var pool: Array = skin.variants_for(slot)
   for index in pool.size():
    var key := size + "/" + str(pool[index])
    if entries.has(key): continue
    var fixed := slot.duplicate()
    fixed.variant_index = index
    entries[key] = {"title": str(pool[index]).capitalize(), "family": Slots.display_name(size), "slot": fixed}
 return entries

static func geometry() -> Dictionary:
 var entries := {"deck": {"title": "Playfield deck", "family": "Floor and facade"}}
 for shape: Dictionary in Shapes.definitions():
  entries[shape.id] = {"title": shape.label, "family": shape.family, "shape": shape}
 return entries

static func acts() -> Dictionary:
 var entries := {}
 var paths := Plan.source_paths()
 paths.sort_custom(func(a: String, b: String): return a.naturalnocasecmp_to(b) < 0)
 for path: String in paths:
  entries[path] = {"title": path.get_file().get_basename(), "family": "Act terrain", "path": path}
 return entries

static func courts() -> Dictionary:
 var entries := {}
 for section in COURTS.size():
  entries["court_%d" % section] = {"title": COURTS[section], "family": "Court %d" % (section + 1),
   "path": SHOWCASE, "section": section}
 return entries

static func backgrounds() -> Dictionary:
 var entries := {}
 var labels := {"scene": "Full backdrop", "near": "Near scenery", "far": "Distant scenery", "sky": "Sky"}
 for key: String in labels: entries[key] = {"title": labels[key], "family": "Background", "layer": key}
 return entries

## The Lab's review Act has four equal courts. Slice a fresh in-memory copy
## at their existing seams. The linked gates and bank stay on the routing court.
static func slice_court(act: ActGeometry, section: int) -> void:
 var rows := floori(float(act.grid_size.y) / COURTS.size())
 var origin := Vector2(0, section * rows * act.cell_size)
 var area := Rect2(origin, Vector2(act.grid_size.x, rows) * act.cell_size)
 act.grid_size.y = rows
 act.activation_y = null
 act.spawn_position = act.spawn_position - origin if area.has_point(act.spawn_position) else Vector2(460, 560)
 act.goal_position = act.goal_position - origin if area.has_point(act.goal_position) else null
 act.placements = act.placements.filter(func(item): return area.has_point(Vector2(item.anchor) * act.cell_size))
 for item: Dictionary in act.placements: item.anchor.y -= section * rows
 for key in ["gameplay_objects", "decor_slots"]:
  act[key] = act[key].filter(func(item): return area.has_point(item.position))
  for item: Dictionary in act[key]: item.position -= origin
 act.ring_trails = act.ring_trails.filter(func(item): return area.has_point(item.start))
 for item: Dictionary in act.ring_trails:
  item.start -= origin
  item.end -= origin
 var ids: Array = act.gameplay_objects.map(func(item): return item.object_id)
 act.switch_banks = act.switch_banks.filter(func(bank): return bank.members[0] in ids)

## The original showcase targets two skins. Reassign only duplicate slots when
## another Zone has an additional model in the same size class.
static func cover_decor(act: ActGeometry, skin: RefCounted) -> void:
 var seen := {}
 var spare := {}
 var seed := act.decor_identity()
 for slot: Dictionary in act.decor_slots:
  var key: String = slot.slot_type + "/" + skin.resolve(seed, slot)
  if seen.has(key):
   if not spare.has(slot.slot_type): spare[slot.slot_type] = []
   spare[slot.slot_type].append(slot)
  seen[key] = true
 var entries := decor(skin)
 for key: String in entries:
  if seen.has(key): continue
  var fixed: Dictionary = entries[key].slot
  if spare.get(fixed.slot_type, []).is_empty(): continue
  var slot: Dictionary = spare[fixed.slot_type].pop_back()
  slot.placement_hint = fixed.placement_hint
  slot.variant_mode = "fixed"
  slot.variant_index = fixed.variant_index

static func mechanics() -> Dictionary:
 var entries := {}
 for model: Dictionary in Objects.definitions():
  var kind: String = model.id
  var label: String = model.label.trim_suffix(" (optional)")
  var options := {}
  match kind:
   "switch_target", "wall_switch", "spring", "drop_target_bank":
    var first: String = Objects.defaults(kind).color
    options[first] = {"color": first}
    for color: String in Objects.COLORS:
     if kind != "spring" or color != "green": options[color] = {"color": color}
   "triangle_bumper": options = {"standard": {}, "mirrored": {"mirror_x": true}}
   "magnetic_field": options = {"attract": {}, "repel": {"mode": "repel"}}
   "launch_tube": options = {"exposed": {}, "tunnel": {"presentation": "tunnel"}}
   "elevated_rail": options = {"rail": {}, "terrain ramp": {"terrain_ramp": true}}
   "sonic_loop": options = {"clockwise": {}, "counter-clockwise": {"direction": "counter-clockwise"}}
   _: options = {"": {}}
  for option: String in options:
   var id := kind if option.is_empty() else kind + "/" + option
   entries[id] = {"title": label, "family": label, "kind": kind, "option": option.capitalize(), "properties": options[option]}
 entries.ring = {"title": "Ring", "family": "Ring", "kind": "ring", "option": "", "properties": {}}
 entries.goal = {"title": "Goal ring", "family": "Goal ring", "kind": "goal"}
 return entries

static func effects() -> Dictionary:
 var entries := {}
 var labels := {"explosion": "Badnik defeat", "pickup": "Ring pickup", "warning": "Exit warning",
  "smash": "Table Smash", "wave": "Smash with shockwave"}
 for key: String in labels: entries[key] = {"title": labels[key], "family": "Effect", "effect": key}
 return entries
