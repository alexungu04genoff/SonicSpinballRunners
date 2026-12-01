extends RefCounted
## Run-local state. Only real physical/enemy events enter the reward hooks.
signal virtual_rings_awarded(amount: int, buddy_id: String)
signal build_changed
const Catalog = preload("res://scripts/prototype/buddy_catalog.gd")
const CATALOG = Catalog.ENTRIES
const PERSISTENT_CAP := 5
const OFFER_COUNT := 3
const DEFAULT_RARITY_WEIGHTS := {"common": 1.0, "rare": 1.0, "epic": 1.0, "legendary": 1.0}
var rarity_weights: Dictionary = DEFAULT_RARITY_WEIGHTS.duplicate()
var _slots: Array[Dictionary] = [{}, {}, {}, {}, {}]
var _consumables: Dictionary = {}
# Compatibility snapshot for receipts and readers. Slot order lives only in _slots.
var levels: Dictionary:
 get:
  var result := _consumables.duplicate()
  for slot: Dictionary in _slots:
   if not slot.is_empty(): result[slot.id] = slot.level
  return result
var run_seed := 0
var draft_index := 0
var _pending: Array[Dictionary] = []
var _draft_open := false
var next_act_balls := 0
var rescues_used: Dictionary = {}
var cadence: Dictionary = {}
var run_counters: Dictionary = {}
var zone_counters: Dictionary = {}
var act_counters: Dictionary = {}
var contributions: Dictionary = {}
var act_contributions: Dictionary = {}
var zone := -1

func inventory() -> Array[Dictionary]:
 return _slots.duplicate(true)

func consumables() -> Dictionary:
 return _consumables.duplicate()

func persistent_slots() -> int:
 return PERSISTENT_CAP - _slots.count({})

func slot_of(id: String) -> int:
 for index in _slots.size():
  if _slots[index].get("id", "") == id and not id.is_empty(): return index
 return -1

func swap_slots(first: int, second: int) -> bool:
 if first < 0 or first >= PERSISTENT_CAP or second < 0 or second >= PERSISTENT_CAP or first == second: return false
 if _slots[first].is_empty() and _slots[second].is_empty(): return false
 var moved: Dictionary = _slots[first]
 _slots[first] = _slots[second]
 _slots[second] = moved
 build_changed.emit()
 return true

func remove(id: String) -> bool:
 var index := slot_of(id)
 if index < 0: return false
 _slots[index] = {}
 _count("removals")
 build_changed.emit()
 return true

func can_acquire(id: String) -> bool:
 if not CATALOG.has(id) or not CATALOG[id].get("draft_enabled", true): return false
 var index := slot_of(id)
 var level := int(_slots[index].level) if index >= 0 else int(_consumables.get(id, 0))
 return level < int(CATALOG[id].max_level)

func draft_weight(id: String) -> float:
 if not can_acquire(id): return 0.0
 var tier_weight := float(rarity_weights.get(Catalog.rarity(id), 0.0))
 var card_weight := float(CATALOG[id].get("draft_weight", 1.0))
 if tier_weight <= 0.0 or card_weight <= 0.0: return 0.0
 var rate := tier_weight * card_weight
 return rate if is_finite(rate) and rate > 0.0 else 0.0

## A detached preview. Replacement is explicit and identified by the outgoing Buddy.
func preview_pick(id: String, replace_id := "") -> Dictionary:
 if not can_acquire(id): return {}
 if _draft_open and not _pending.any(func(offer): return offer.id == id): return {}
 var slots := inventory()
 if not CATALOG[id].persistent:
  if not replace_id.is_empty(): return {}
  return {"slots": slots, "action": "consumable", "level": int(_consumables.get(id, 0)) + 1}
 var index := slot_of(id)
 if index >= 0:
  if not replace_id.is_empty(): return {}
  slots[index].level += 1
  return {"slots": slots, "action": "upgrade", "level": slots[index].level}
 index = slots.find({})
 var action := "acquire"
 if index < 0:
  index = slot_of(replace_id)
  if index < 0: return {}
  action = "replace"
 elif not replace_id.is_empty():
  return {}
 slots[index] = {"id": id, "level": 1}
 return {"slots": slots, "action": action, "level": 1}

func choose(id: String, replace_id := "") -> bool:
 var pick := preview_pick(id, replace_id)
 if pick.is_empty(): return false
 if pick.action == "consumable":
  _consumables[id] = pick.level
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id == "next_act_balls": next_act_balls += int(_value(pick.level, effect))
 else:
  _slots = pick.slots
  if pick.action == "replace": _count("replacements")
 _count("acquisitions")
 _close_draft()
 if pick.action != "consumable": build_changed.emit()
 return true

func skip() -> bool:
 if not _draft_open: return false
 _count("skipped_drafts")
 _close_draft()
 return true

func _close_draft() -> void:
 _pending.clear()
 _draft_open = false
 draft_index += 1

func offers() -> Array[Dictionary]:
 if not _draft_open:
  var valid: Array[String] = []
  var weights := PackedFloat64Array()
  var ids := CATALOG.keys()
  ids.sort()
  for id: String in ids:
   var weight := draft_weight(id)
   if weight <= 0.0: continue
   valid.append(id)
   weights.append(weight)
  var rng := RandomNumberGenerator.new()
  rng.seed = (str(run_seed) + ":buddy-draft:" + str(draft_index)).hash()
  while not valid.is_empty() and _pending.size() < OFFER_COUNT:
   # Normalize before summing to keep even extreme configured weights finite.
   var largest := float(weights[0])
   for weight: float in weights: largest = maxf(largest, weight)
   var total_weight := 0.0
   for weight: float in weights: total_weight += weight / largest
   var roll := rng.randf() * total_weight
   var index := valid.size() - 1
   for i in valid.size():
    roll -= weights[i] / largest
    if roll < 0.0:
     index = i
     break
   _pending.append(Catalog.definition(valid[index]))
   valid.remove_at(index)
   weights.remove_at(index)
  _draft_open = true
 var result := _pending.duplicate(true)
 for item: Dictionary in result:
  var index := slot_of(item.id)
  item["acquired"] = index >= 0
  item["level"] = int(_slots[index].level) + 1 if index >= 0 else 1
  item["description"] = item.descriptions[item.level - 1]
  item["requires_replacement"] = item.persistent and index < 0 and persistent_slots() == PERSISTENT_CAP
 return result

func _value(level: int, effect: Dictionary) -> Variant:
 return effect.values[level - 1]

func modifiers() -> Dictionary:
 return _score_modifiers(_slots)

func _score_modifiers(slots: Array[Dictionary]) -> Dictionary:
 var bonuses := {}
 for slot: Dictionary in slots:
  if slot.is_empty(): continue
  for effect: Dictionary in CATALOG[slot.id].effects:
   if effect.id == "score_percent":
    bonuses[slot.id] = {"kinds": effect.kinds.duplicate(), "percent": float(_value(slot.level, effect))}
 return bonuses

## Compare the same 100-point play before and after the offered acquisition.
func score_example(id: String, replace_id := "") -> Dictionary:
 var pick := preview_pick(id, replace_id)
 if pick.is_empty(): return {}
 for effect: Dictionary in CATALOG[id].effects:
  if effect.id != "score_percent": continue
  var kind := str(effect.kinds[0])
  if kind == "*": kind = "bumper"
  return {"kind": kind, "before": _example_total(kind, _slots), "after": _example_total(kind, pick.slots)}
 return {}

func _example_total(kind: String, slots: Array[Dictionary]) -> int:
 var amount := 100
 for modifier: Dictionary in _score_modifiers(slots).values():
  amount += Scorecraft.buddy_bonus(kind, 100, modifier)
 return amount

func physics_modifier() -> PhysicsModifier:
 var modifier := PhysicsModifier.new()
 modifier.display_name = "Adventure Buddies"
 for slot: Dictionary in _slots:
  if slot.is_empty(): continue
  var id: String = slot.id
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id != "physics": continue
   var values: Dictionary = _value(slot.level, effect)
   for key: String in values: modifier.multipliers[key] = float(modifier.multipliers.get(key, 1.0)) * float(values[key])
 return modifier

func begin_act(base_balls: int, practice: bool, zone_index: int) -> int:
 act_counters.clear()
 act_contributions.clear()
 if zone != zone_index:
  zone_counters.clear()
  zone = zone_index
 var stock := base_balls
 for slot: Dictionary in _slots:
  if slot.is_empty(): continue
  var id: String = slot.id
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id == "starting_balls" and not practice: stock += int(_value(slot.level, effect))
 stock = maxi(1, stock) + next_act_balls
 next_act_balls = 0
 return stock

func rescue() -> bool:
 for slot: Dictionary in _slots:
  if slot.is_empty(): continue
  var id: String = slot.id
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id != "rescue" or int(rescues_used.get(id, 0)) >= int(_value(slot.level, effect)): continue
   rescues_used[id] = int(rescues_used.get(id, 0)) + 1
   _count("rescues")
   return true
 return false

func physical_ring_collected() -> void:
 _count("physical_rings")
 for slot: Dictionary in _slots:
  if slot.is_empty(): continue
  var id: String = slot.id
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id != "physical_ring_cadence": continue
   cadence[id] = int(cadence.get(id, 0)) + 1
   if int(cadence[id]) >= int(effect.every):
    cadence[id] -= int(effect.every)
    _virtual_rings(int(_value(slot.level, effect)), id)

func enemy_destroyed(_enemy_type: StringName, _object_id: String, _source: StringName) -> void:
 _count("enemies")
 for slot: Dictionary in _slots:
  if slot.is_empty(): continue
  var id: String = slot.id
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id == "enemy_rings": _virtual_rings(int(_value(slot.level, effect)), id)

func _virtual_rings(amount: int, id: String) -> void:
 _count("virtual_rings", amount)
 _count("virtual_rings:" + id, amount)
 virtual_rings_awarded.emit(amount, id)

func record_score(details: Dictionary) -> void:
 for id: String in details.get("buddy_bonuses", {}):
  var bonus := int(details.buddy_bonuses[id])
  contributions[id] = int(contributions.get(id, 0)) + bonus
  act_contributions[id] = int(act_contributions.get(id, 0)) + bonus
 _count("score", int(details.total))

func _count(key: String, amount := 1) -> void:
 for counters: Dictionary in [run_counters, zone_counters, act_counters]: counters[key] = int(counters.get(key, 0)) + amount

func state() -> Dictionary:
 return {"slots": inventory(), "consumables": consumables(), "draft_index": draft_index, "rescues_used": rescues_used.duplicate(), "next_act_balls": next_act_balls, "cadence": cadence.duplicate(), "run": run_counters.duplicate(), "zone": zone_counters.duplicate(), "act": act_counters.duplicate(), "summary": summary()}

func summary() -> String:
 var names := PackedStringArray()
 for slot: Dictionary in _slots:
  if slot.is_empty(): continue
  var id: String = slot.id
  var label := "%s Lv.%d" % [CATALOG[id].name, slot.level]
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id == "rescue": label += " (rescue used)" if rescues_used.has(id) else " (rescue ready)"
  names.append(label)
 for id: String in _consumables:
  names.append(CATALOG[id].name + (" (queued)" if next_act_balls > 0 else " (used)"))
 return " · ".join(names) if not names.is_empty() else "No Buddies yet"

static func total(values: Dictionary) -> int:
 var amount := 0
 for value: int in values.values(): amount += value
 return amount
