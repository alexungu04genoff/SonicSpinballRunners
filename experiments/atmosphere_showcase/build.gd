extends SceneTree
## Review copy of the usual Act; production sources and pools stay untouched.
const Document = preload("res://scripts/act_editor/act_geometry.gd")
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const Themes = preload("res://scripts/themes/theme_registry.gd")
const Presentation = preload("res://scripts/themes/themed_presentation.gd")
const SOURCE := "res://data/acts/Authored/First Try Smooth Decor.tres"
const OUTPUT := "res://data/acts/Experiments/atmosphere_review.tres"
var act: Resource

func add(kind: String, section: int, at: Vector2, changes := {}) -> String:
 var item := Objects.make_placement(kind)
 item.object_id = "review_%d_%s_%d" % [section,kind,act.gameplay_objects.size()]
 item.position = at + Vector2(0,section*600)
 item.properties.merge(changes,true)
 act.gameplay_objects.append(item)
 return item.object_id

func _initialize() -> void:
 var loaded := Document.load_document(SOURCE)
 if not loaded.error.is_empty():
  push_error(loaded.error)
  quit(1)
  return
 var source: Resource = loaded.document
 act = source.copy_document()
 act.title = "First Try Smooth Decor — Full Mechanics Review"
 act.design_thesis = "Four familiar curved courts for atmosphere review; all mechanics and both theme decor libraries. Visual coverage, not a difficulty-balanced production Act."
 act.grid_size = Vector2i(12,48)
 act.placements = []
 act.gameplay_objects = []
 act.decor_slots = []
 act.ring_trails = []
 act.switch_banks = []
 act.editor_groups = []
 act.editor_hidden = {}
 act.editor_locks = {}
 act.spawn_position = Vector2(460,2360)
 act.activation_y = 2350.0
 act.goal_position = source.goal_position
 act.score_target = 0
 act.decor_seed = "full-mechanics-review-v1"
 var counts := {}
 for section in 4:
  for original: Dictionary in source.placements:
   var item := original.duplicate(true)
   item.anchor += Vector2i(0,12*section)
   act.placements.append(item)
  for original: Dictionary in source.gameplay_objects:
   if section != 3 and (original.type not in ["left_flipper","right_flipper"] or original.position.y < 390): continue
   var item := original.duplicate(true)
   item.position += Vector2(0,600*section)
   item.object_id = "court_%d_%s" % [section,original.object_id]
   act.gameplay_objects.append(item)
  for original: Dictionary in source.ring_trails:
   var item := original.duplicate(true)
   item.start += Vector2(0,600*section)
   item.end += Vector2(0,600*section)
   item.pattern_id = "court_%d_%s" % [section,item.pattern_id]
   act.ring_trails.append(item)
  for original: Dictionary in source.decor_slots:
   var item := original.duplicate(true)
   item.slot_id = "court_%d_%s" % [section,item.slot_id]
   item.position += Vector2(0,600*section)
   var pool: String = item.slot_type + "/" + item.placement_hint
   var count: int = counts.get(pool,0)
   # Common indices avoid fallback in either theme. The extra medium index
   # below supplies Casino's fourth prop without changing Green Hill's pools.
   item.variant_mode = "fixed"
   item.variant_index = count % (2 if pool == "large/edge" else 3)
   counts[pool] = count+1
   act.decor_slots.append(item)
 # One automatic slot is deterministically chosen to cover Casino's fourth
 # medium prop while resolving to an existing Green Hill medium prop.
 var probe := Presentation.new()
 probe.set_theme_definition(Themes.create("casino_night"))
 for slot: Dictionary in act.decor_slots:
  if slot.slot_type != "medium": continue
  slot.variant_mode = "auto"
  slot.erase("variant_index")
  for attempt in 1000:
   slot.slot_id = "fourth_medium_%d" % attempt
   if probe.decor_skin.resolve(act.decor_identity(),slot) == "card_fan": break
  break
 probe.free()
 add("sonic_loop",0,Vector2(350,420),{"scale":0.75})
 add("launch_tube",0,Vector2(210,530),{"presentation":"tunnel","points":PackedVector2Array([Vector2.ZERO,Vector2(0,-110),Vector2(105,-260),Vector2(200,-360)])})
 add("elevated_rail",0,Vector2(420,510),{"points":PackedVector2Array([Vector2.ZERO,Vector2(0,-90),Vector2(-45,-160)])})
 add("magnetic_field",0,Vector2(250,170),{"radius":60.0})
 var target := add("switch_target",1,Vector2(250,500))
 var wall := add("wall_switch",1,Vector2(450,220))
 var gate := add("one_way_gate",1,Vector2(250,430))
 var diverter := add("diverter",1,Vector2(400,350))
 add("lane_barrier",1,Vector2(200,300))
 add("dash_panel",1,Vector2(400,450))
 add("teleporter",1,Vector2(250,370),{"exit_x":150.0,"exit_y":-190.0})
 act.switch_banks.append({"bank_id":"review_bank","label":"Routing review","members":[target,wall],"gates":[gate],"actions":[{"object_id":diverter,"action":"toggle"}]})
 add("moving_bumper",2,Vector2(420,430),{"patrol_left":-40.0,"patrol_right":40.0})
 add("score_chute",2,Vector2(250,390))
 add("spinner",2,Vector2(350,350))
 add("spring",2,Vector2(450,200))
 add("drop_target_bank",2,Vector2(250,520))
 add("slingshot",2,Vector2(200,470))
 add("elevated_rail",2,Vector2(380,520),{"terrain_ramp":true,"terrain_clearance":true,"points":PackedVector2Array([Vector2.ZERO,Vector2(0,-70),Vector2(0,-145)])})
 for x in [160,460]:
  add("launch_tube",3,Vector2(x,560),{"width":28.0,"points":PackedVector2Array([Vector2.ZERO,Vector2(0,-80),Vector2(0,-160)])})
 var report := {"source":SOURCE,"act":OUTPUT,"mechanics":[],"decor":{},"launchers":{"classic_plungers":2,"terrain_tunnels":1},"ramps":["raised rail","terrain ramp"]}
 for definition: Dictionary in Objects.definitions():
  if not act.gameplay_objects.any(func(item: Dictionary): return item.type == definition.id):
   push_error("Missing mechanic: "+definition.id)
   quit(1)
   return
  report.mechanics.append(definition.id)
 for theme: String in ["green_hill","casino_night"]:
  var p := Presentation.new()
  p.set_theme_definition(Themes.create(theme))
  var expected := {}
  var actual := {}
  for size: String in ["small","medium","large","landmark"]:
   for hint: String in ["surface","edge","either"]:
    for variant: String in p.decor_skin.variants_for({"slot_type":size,"placement_hint":hint}): expected[variant] = true
  for slot: Dictionary in act.decor_slots: actual[p.decor_skin.resolve(act.decor_identity(),slot)] = true
  for variant: String in expected:
   if not actual.has(variant):
    push_error("Missing decor: "+theme+"/"+variant)
    quit(1)
    return
  report.decor[theme] = actual.keys()
  p.free()
 var errors: PackedStringArray = act.validation_errors()
 if not errors.is_empty():
  push_error(str(errors))
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(OUTPUT.get_base_dir())
 var result: Error = act.save_document(OUTPUT)
 DirAccess.make_dir_recursive_absolute("res://test-results/atmosphere-showcase")
 FileAccess.open("res://test-results/atmosphere-showcase/coverage.json",FileAccess.WRITE).store_string(JSON.stringify(report,"  "))
 print("SHOWCASE | 22 mechanic types | decor ",report.decor," | ",error_string(result))
 quit(0 if result == OK else 1)
