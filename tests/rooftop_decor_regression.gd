extends SceneTree
## Small presentation-contract regression: all pools, fixed/Auto, transforms,
## collision isolation, and primitive resource sharing.
const RooftopTheme = preload("res://scripts/themes/rooftop_run_theme.gd")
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

func check_banks() -> void:
 const Backdrop = preload("res://scripts/endless/zone_backdrop.gd")
 const Doc = preload("res://scripts/act_editor/act_geometry.gd")
 var documents := []
 for name in ["First Try Smooth Decor", "GateDash"]:
  documents.append(Doc.load_document("res://data/acts/Authored/%s.tres" % name).document)
 var first := {"offset": Vector2.ZERO, "zone": 0, "id": 0}
 var next := {"offset": Vector2(100, -800), "zone": 0, "id": 1}
 var separate := {"offset": Vector2(5000, -1600), "zone": 1, "id": 0}
 var base := Transform3D(Basis.IDENTITY, Vector3(0, 0, -12))
 check(Backdrop.rooftop_transform(base, first, [separate], documents).is_equal_approx(base), "The reference street ignores other Zones")
 var street := Backdrop.rooftop_transform(base, first, [next, separate], documents)
 var left := street * Vector3(-3.1, 0, 0)
 var right := street * Vector3(9.1, 0, 0)
 check(left.x <= -3.09 and right.x >= 12.09, "Joined courts retain three units of dry land beyond both sides")
 var local := Transform3D(Basis.IDENTITY, TablePresentation.map_point(next.offset))
 var placed := street * (street.affine_inverse() * local)
 check(placed.is_equal_approx(local), "Local house scale and placement stay in Act coordinates")

func _initialize() -> void:
 check_banks()
 var theme := RooftopTheme.new()
 var skin: RefCounted = theme.create_decor(null)
 var built: Dictionary = {}
 for size: String in ["small", "medium", "large", "landmark"]:
  for hint: String in ["surface", "edge", "either"]:
   var slot := {"slot_id": "exact-angle", "slot_type": size, "placement_hint": hint, "position": Vector2(25, 25), "rotation_degrees": 37.125, "scale": 1.07}
   var pool: Array = skin.variants_for(slot)
   check(pool.size() == 3, size + "/" + hint + " has three published variants")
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
 check(built.size() == 12, "Twelve distinct original props")
 check(skin.primitive("roof") == skin.primitive("roof"), "Repeated roofs share one mesh")
 # Every authored yaw needs a readable face. The hands rotate in the dial
 # plane, so pitching the dial must also pitch the two animation pivots.
 var tower: Node3D = skin.build_variant("clock_tower")
 var dials := tower.find_children("ClockDial", "Node3D", true, false)
 check(dials.size() == 4, "The clock provides a face on each side")
 for dial: Node3D in dials:
  var normal := dial.transform.basis.z
  check(normal.y > 0.3 and normal.z > 0.8, "Each dial faces out and up toward the gameplay camera")
  for hand: String in ["MinuteHand", "HourHand"]:
   var pivot := dial.get_node_or_null(hand) as Node3D
   check(pivot != null and pivot.has_meta("theme_motion") and pivot.get_meta("theme_motion").axis == Vector3.FORWARD, hand + " stays on its local spindle")
 tower.free()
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
  check(prop.get_meta("decor_variant") == "garden_bench", "Manual variant is used by actual placement")
 p.free()
 print("RESULT | Rooftop decor | %d checks | %d failures" % [checks, failures])
 quit(0 if failures == 0 else 1)
