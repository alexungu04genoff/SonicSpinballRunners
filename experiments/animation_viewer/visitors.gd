extends Node3D
## Non-player characters use the default Act placement scale and their live clocks.
const Badnik = preload("res://scripts/enemies/buzz_bomber_model.gd")
const Animal = preload("res://scripts/decor/act_flicky.gd")
const Fishing = preload("res://scripts/decor/fishing_visitor.gd")
const ENEMIES := {"beeton": "Buzz Bomber", "ganigani": "Ganigani", "eggpawn": "Egg Pawn"}
const PATROL := {
 "idle": "Idle left", "idle_right": "Idle right", "move": "Patrol left",
 "move_right": "Patrol right", "hit": "Defeat", "return": "Respawn",
}
var table := TablePresentation.new()
var animal: Animal
var fishing: Fishing
var enemy: Dictionary
var id: String
var action: String
var duration := 4.8
var focus := Vector3.ZERO
var source := ""
var missing := false

static func visitors() -> Dictionary:
 var names := {}
 for species: String in Animal.SPECIES: names[species] = species.capitalize()
 names.froggy = "Froggy"
 names.fishing = "Big fishing"
 return names

func prepare(subject: String, camera: Camera3D) -> void:
 id = subject
 table.process_mode = Node.PROCESS_MODE_DISABLED
 add_child(table)
 var cell := table.authored_cell_size
 if ENEMIES.has(id):
  table.camera = camera
  var item := {"object_id": id, "skin": id, "properties": ActGameplayObjects.defaults("buzz_bomber"),
   "position": Vector2.ZERO, "anchor": Vector2.ZERO, "alive": true, "direction": -1.0, "death_remaining": 0.0}
  enemy = Badnik.build(table, table, item)
  Badnik.bind(enemy, table)
  missing = not enemy.has("player")
  focus.y = Badnik.HOVER_HEIGHT * table.SCALE
 elif id in ["froggy", "fishing"]:
  fishing = Fishing.new()
  table.add_child(fishing)
  fishing.setup(id == "froggy")
  fishing.set_process(false)
  fishing.scale = Vector3.ONE * cell * table.SCALE * (0.25 if id == "froggy" else 0.4)
  missing = fishing.get_child_count() == 0
  focus.y = 0.05 if id == "froggy" else 0.15
 else:
  animal = Animal.new()
  table.add_child(animal)
  animal.enter(table, {"perch": Vector2.ZERO, "yaw": 0.0, "phase": 0.0, "species": id}, cell)
  animal.set_process(false)
  animal.position = Vector3.ZERO
  focus.y = 0.09
  missing = not animal.player

func select(next: String) -> void:
 action = next
 if missing: return
 if animal:
  duration = animal.player.current_animation_length
  source = Animal.CLIP
 elif fishing:
  source = "Breathe / Blink" if id == "froggy" else "Fishing rod / Breathing"
 else:
  var item: Dictionary = enemy.item
  item.direction = 1.0 if action.ends_with("right") else -1.0
  item.previous_position = Vector2.LEFT if action.begins_with("move") else Vector2.ZERO
  item.alive = true
  item.respawn_ready = false
  enemy.erase("last_turn_time")
  enemy.player.stop()
  Badnik.update(enemy, 0.0, table)
  enemy.player.advance(Badnik.Runners.BLEND_SECONDS)
  source = enemy.player.current_animation
  duration = enemy.player.current_animation_length
  if action in ["hit", "return"]:
   duration = 1.0
   source = "Death flash" if action == "hit" else "Respawn fade"
 sample(0.0)

func sample(seconds: float) -> void:
 if missing: return
 if animal: animal.set_animation_time(seconds)
 elif fishing:
  fishing._time = seconds
  fishing._pose()
 else:
  var time := fposmod(seconds, duration) if action in ["hit", "return"] else seconds
  var item: Dictionary = enemy.item
  item.alive = action != "hit" or time < 0.72
  item.death_remaining = 0.0 if item.alive else 1.0 - time
  item.respawn_ready = action == "return" and time < 0.35
  item.respawn_fade = maxf(time, 0.0001)
  Badnik.update(enemy, time, table)
  enemy.player.seek(fposmod(time, enemy.player.current_animation_length), true)
