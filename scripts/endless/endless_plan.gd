extends RefCounted
## A reproducible, bounded stream of whole authored Acts. Never edits source data.
const PATHS := ["res://data/endless/second_simple.tres", "res://data/endless/third_complex.tres",
 "res://data/endless/first_try_smooth_decor.tres", "res://data/endless/ramp_mania.tres",
 "res://data/endless/reverse_c_spring.tres", "res://data/endless/secret_entry.tres", "res://data/endless/spring_up.tres"]
const TITLES := ["Second Simple", "Third Complex", "First Try Smooth Decor", "RampMania",
 "Reverse C Spring", "Secret Entry", "SpringUp"]
## The optional playtest reads the editable Acts directly. The snapshot pool stays fixed.
const ROTATION_PATHS := [
 "res://data/acts/Authored/Board 1.tres",
 "res://data/acts/Authored/Board 2.tres",
 "res://data/acts/Authored/Board 3.tres",
 "res://data/acts/Authored/Board 4.tres",
 "res://data/acts/Authored/Board 5.tres",
 "res://data/acts/Authored/Board 6.tres",
 "res://data/acts/Authored/Board 7.tres",
 "res://data/acts/Authored/Board 8.tres",
 "res://data/acts/Authored/Board 9.tres",
 "res://data/acts/Authored/Board 10.tres",
 "res://data/acts/Authored/Board 11.tres",
 "res://data/acts/Authored/Board 12.tres",
 "res://data/acts/Authored/Board 13.tres",
 "res://data/acts/Authored/Board 14.tres",
 "res://data/acts/Authored/Board 15.tres",
 "res://data/acts/Authored/Board 16.tres",
 "res://data/acts/Authored/Board 17.tres",
 "res://data/acts/Authored/Board 18.tres",
 "res://data/acts/Authored/Board 19.tres",
 "res://data/acts/Authored/Board 20.tres",
 "res://data/acts/Authored/Board 21.tres",
 "res://data/acts/Authored/Board 22.tres",
 "res://data/acts/Authored/Board 23.tres",
 "res://data/acts/Authored/Board 24.tres",
 "res://data/acts/Authored/Board 25.tres",
 "res://data/acts/Authored/Board 26.tres",
 "res://data/acts/Authored/Board 27.tres",
 "res://data/acts/Authored/Board 28.tres",
 "res://data/acts/Authored/Board 29.tres",
 "res://data/acts/Authored/Board 30.tres",
]
const Registry = preload("res://scripts/themes/theme_registry.gd")
var act_rotation := false
var _remaining_acts: Array = []
var run_seed := 18
var rng := RandomNumberGenerator.new()
var themes: Array = []
var previous_theme := ""
var previous_act := -1
var sequence := 0
var last_document: Resource
var last_offset := Vector2.ZERO

func _init(seed_value := 18, rotate_acts := false) -> void:
 run_seed = seed_value
 rng.seed = seed_value
 act_rotation = rotate_acts

func shuffled(values: Array) -> Array:
 var result := values.duplicate()
 for i in range(result.size() - 1, 0, -1):
  var j := rng.randi_range(0, i)
  var value: Variant = result[i]
  result[i] = result[j]
  result[j] = value
 return result

func _zone_order(count: int) -> Array:
 if not act_rotation:
  var sample := shuffled(range(count))
  sample.resize(3)
  if sample[0] == previous_act:
   var swap: Variant = sample[0]
   sample[0] = sample[1]
   sample[1] = swap
  return sample
 var order := []
 for slot in 3:
  if _remaining_acts.is_empty(): _remaining_acts = shuffled(range(count))
  # A new shuffle can start halfway through a Zone. Keep skipped Acts for later.
  var index := _remaining_acts.size() - 1
  while _remaining_acts[index] in order or (slot == 0 and _remaining_acts[index] == previous_act):
   index -= 1
  order.append(_remaining_acts.pop_at(index))
 return order

func next_zone(documents: Array, selected_themes: Array = [], overrides: Dictionary = {}, authored_only := false) -> Array[Dictionary]:
 if themes.is_empty():
  var pool := Registry.IDS if act_rotation else Registry.DEFAULT_IDS
  themes = shuffled(pool if selected_themes.is_empty() else selected_themes)
  if themes.size() > 1 and themes.back() == previous_theme:
   var swap: Variant = themes[0]
   themes[0] = themes[-1]
   themes[-1] = swap
 var theme: String = themes.pop_back()
 var atmosphere := preload("res://scripts/atmosphere/variants.gd").new().choose(theme, run_seed, sequence / 3, overrides.get(theme, ""), authored_only)
 previous_theme = theme
 var result: Array[Dictionary] = []
 for id: int in _zone_order(documents.size()):
  var document: Resource = documents[id]
  var offset := Vector2.ZERO
  if last_document != null:
   offset = aligned_offset(last_document, last_offset, document)
  result.append({"sequence": sequence, "zone": sequence / 3, "act": sequence % 3,
   "id": id, "theme": theme, "atmosphere": atmosphere.duplicate(true), "offset": offset})
  last_document = document
  last_offset = offset
  previous_act = id
  sequence += 1
 return result

static func aligned_offset(previous: Resource, offset: Vector2, next: Resource) -> Vector2:
 return offset + Vector2(previous.exit_start_x * previous.cell_size - next.entry_start_x * next.cell_size, -next.terrain_bounds().size.y)

static func pool_error(documents: Array) -> String:
 if documents.size() < 3: return "Endless mode requires at least three Acts."
 for document: Resource in documents:
  if document.spawn_position == null or document.activation_y == null:
   return "Every endless Act needs a Spawn and Activation marker."
  if float(document.activation_y) >= document.terrain_bounds().end.y:
   return "Activation must be above the Entry, inside the Act."
  for next: Resource in documents:
   if not is_equal_approx(document.cell_size, next.cell_size) or document.exit_width != next.entry_width or document.exit_width <= 0:
    return "All endless Acts must have matching physical connector widths and cell sizes."
 return ""
