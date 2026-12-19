extends SceneTree
## Small presentation-contract regression: all pools, fixed/Auto, transforms,
## collision isolation, and primitive resource sharing.
const AquariumTheme = preload("res://scripts/themes/aquarium_park_theme.gd")
const Presentation = preload("res://scripts/themes/themed_presentation.gd")
var failures := 0
var checks := 0

func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(message)

func only_visual(node: Node) -> bool:
 if node is CollisionObject2D or node is CollisionObject3D or node is CollisionShape2D or node is CollisionShape3D: return false
 for child: Node in node.get_children():
  if not only_visual(child): return false
 return true

func _initialize() -> void:
 var theme := AquariumTheme.new()
 var skin: RefCounted = theme.create_decor(null)
 var built: Dictionary = {}
 for size: String in ["small", "medium", "large", "landmark"]:
  for hint: String in ["surface", "edge", "either"]:
   var slot := {"slot_id": "exact-angle", "slot_type": size, "placement_hint": hint, "position": Vector2(25, 25), "rotation_degrees": 37.125, "scale": 1.07}
   var pool: Array = skin.variants_for(slot)
   check(pool.size() == (4 if size == "medium" else 3), size + "/" + hint + " has the published variants")
   var automatic: String = skin.resolve("act", slot)
   check(automatic == skin.resolve("act", slot), "Auto is deterministic")
   for i in pool.size():
    slot.variant_mode = "fixed"
    slot.variant_index = i
    check(skin.resolve("different_seed", slot) == pool[i], "Fixed index selects the exact pool entry")
    if not built.has(pool[i]):
     var prop: Node3D = skin.instantiate_slot("act", slot)
     check(only_visual(prop) and prop.get_child_count() > 0, "Original prop is populated and collisionless: " + pool[i])
     built[pool[i]] = true
     prop.free()
   slot.variant_index = 99
   check(not skin.variant_warning(slot).is_empty() and skin.resolve("act", slot) == automatic, "Missing fixed index warns and retains deterministic fallback")
 check(built.size() == 13, "Thirteen distinct original props")
 check(skin.primitive("roof") == skin.primitive("roof"), "Repeated curved roofs share one mesh")
 for variant: String in ["moon_bridge", "moon_gate", "waterside_pavilion"]:
  var near_model: Node3D = skin.build_variant(variant)
  var far_model: Node3D = skin.build_variant(variant, true)
  var close_parts := near_model.find_children("*", "MeshInstance3D", true, false)
  var far_parts := far_model.find_children("*", "MeshInstance3D", true, false)
  check(only_visual(far_model) and far_parts.size() < close_parts.size(), variant + " simplifies only its backdrop")
  var lamps := func(part: MeshInstance3D) -> bool: return part.material_override == skin.materials.paper
  var positions := func(part: MeshInstance3D) -> Vector3: return part.position
  var close_lights := close_parts.filter(lamps).map(positions)
  check(not close_lights.is_empty() and close_lights == far_parts.filter(lamps).map(positions), variant + " keeps the lantern positions and emissive material")
  near_model.free()
  far_model.free()
 # Exercise the actual placement path at a non-round authored angle.
 var p := Presentation.new()
 p.set_theme_definition(theme)
 p.terrain_root = Node3D.new()
 p.add_child(p.terrain_root)
 var runtime := {"decor_seed": "placement", "terrain": [{"closed": true, "points": PackedVector2Array([Vector2.ZERO, Vector2(100, 0), Vector2(100, 100), Vector2(0, 100)])}], "decor_slots": [{"slot_id": "bench", "slot_type": "medium", "placement_hint": "surface", "position": Vector2(25, 25), "rotation_degrees": 37.125, "scale": 1.07, "variant_mode": "fixed", "variant_index": 0}]}
 p._build_authored_decor(runtime, 50.0)
 check(p.decor_root.get_child_count() == 1, "Supported slot spawns once")
 if p.decor_root.get_child_count() == 1:
  var prop: Node3D = p.decor_root.get_child(0)
  check(is_equal_approx(prop.rotation.y, -deg_to_rad(37.125)), "Exact authored yaw survives")
  check(prop.scale.is_equal_approx(Vector3.ONE * 0.535), "Cell size and authored scale survive")
  check(prop.position.is_equal_approx(Vector3(0.25, 0.325, 0.25)), "Exact authored anchor survives")
  check(prop.get_meta("decor_variant") == "lantern_trio", "Manual variant is used by actual placement")
 p.free()
 print("RESULT | Aquarium Park decor | %d checks | %d failures" % [checks, failures])
 quit(0 if failures == 0 else 1)
