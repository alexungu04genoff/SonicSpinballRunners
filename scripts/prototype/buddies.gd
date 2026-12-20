extends RefCounted
## Run-local state. Only real physical/enemy events enter the reward hooks.
signal virtual_rings_awarded(amount: int, buddy_id: String)
signal charge_requested(base_amount: float, buddy_id: String)
signal stored_charge_released(normal: float, team_bonus: float, buddy_id: String)
const Catalog = preload("res://scripts/prototype/buddy_catalog.gd")
const Course = preload("res://scripts/prototype/buddy_course.gd")
static var CATALOG: Dictionary = Catalog.ENTRIES
const BASE_SLOTS := 5
const FIRST_REROLL_COST := 20
const REROLL_INCREMENT := 10
var levels: Dictionary = {}
var removed_levels: Dictionary = {}
var run_seed := 0
var draft_index := 0
var ring_bank := 0
var reroll_index := 0
## The run owns one history. Act snapshots must never embed earlier drafts.
var draft_history: Array[Dictionary] = []
var _ring_sources := {}
var _stored_charge := {}
var _pending: Array[Dictionary] = []
var _draft_open := false
var _draft_targets := {}
var next_act_balls := 0
var rescues_used: Dictionary = {}
var cadence: Dictionary = {}
var run_counters: Dictionary = {}
var zone_counters: Dictionary = {}
var act_counters: Dictionary = {}
var contributions: Dictionary = {}
var act_contributions: Dictionary = {}
var zone := -1
var copied_id := ""
var copied_level := 0
var chosen_category := ""
var _seen_switches := {}
var _seen_bumpers := {}
var _seen_racks := {}
var _rail_armed := false

func persistent_slots() -> int:
 var count := 0
 for id: String in levels:
  if CATALOG[id].persistent: count += 1
 return count

func slot_capacity() -> int:
 var capacity := BASE_SLOTS
 for id: String in levels:
  if not CATALOG[id].persistent: capacity += Catalog.extra_slots(id)
 return capacity

func can_acquire(id: String) -> bool:
 return _eligible(id) and (levels.has(id) or not CATALOG[id].persistent or persistent_slots() < slot_capacity())

func _eligible(id: String) -> bool:
 if not CATALOG.has(id): return false
 if _conflicts(id, levels): return false
 if id in ["dreamcast", "lock_on_cartridge"] and _score_sources(id, _draft_targets).is_empty(): return false
 if CATALOG[id].effects[0].id == "rescue" and not rescues_used.is_empty(): return false
 if id in ["hero_chao", "jade_wisp"] and run_counters.has(id): return false
 return int(levels.get(id, 0)) < int(CATALOG[id].max_level)

func remove(id: String) -> bool:
 if not levels.has(id) or not CATALOG[id].persistent: return false
 if _draft_open and not draft_history.is_empty():
  draft_history.back().hands.back().removed.append({"id": id, "level": levels[id]})
 removed_levels[id] = levels[id]
 levels.erase(id)
 _stored_charge.erase(id)
 if id == "lock_on_cartridge":
  copied_id = ""
  copied_level = 0
 if id == "death_egg": chosen_category = ""
 if id == "tornado": _rail_armed = false
 match CATALOG[id].effects[0].id:
  "ring_bumper": act_counters.erase("chocola_ready")
  "bumper_primes_ring": act_counters.erase("cheese_ready")
  "special_rings": act_counters.erase("powered_rings")
  "trio": act_counters.erase("trio")
 _count("removals")
 # Keep the draw. Recheck slots, levels and selectors without undoing
 # points, earned Balls or once-per-run uses.
 if _draft_open:
  var ids := _pending.map(func(card): return card.id)
  _pending.clear()
  for offered: String in ids: _append_offer(offered)
 return true

func _matches(id: String, targets: Dictionary) -> bool:
 if targets.is_empty() or not CATALOG[id].has("requires"): return true
 var requirement: String = CATALOG[id].requires
 if requirement == "impact_targets": return targets.get("bumper", false) or targets.get("enemy", false)
 if not targets.get(requirement, false): return false
 if requirement == "future_pick":
  # This pick grants space. Only later drafts can actually fill it.
  var remaining: int = targets.get("acts", -1)
  return remaining < 0 or remaining - 1 > slot_capacity() - persistent_slots()
 return true

func copy_targets(targets := {}) -> Dictionary:
 return _score_sources("lock_on_cartridge", targets)

func _score_sources(id: String, targets: Dictionary) -> Dictionary:
 var options := {}
 for owned: String in levels:
  if not _matches(owned, targets): continue
  # A snapshot outlives its source. Dreamcast instead needs the paid rate to stay equipped.
  if id == "lock_on_cartridge" and CATALOG[owned].effects.any(func(effect): return effect.id == "starting_balls"): continue
  for effect: Dictionary in CATALOG[owned].effects:
   if effect.id == "score_percent": options[owned] = "%s Lv.%d" % [CATALOG[owned].name, levels[owned]]
 return options

func choose(id: String, selection := "") -> bool:
 if not can_acquire(id): return false
 var options: Dictionary = {}
 if _draft_open:
  var index := _pending.find_custom(func(offer): return offer.id == id)
  if index < 0: return false
  options = _pending[index].get("options", {})
 elif id == "lock_on_cartridge": options = copy_targets()
 elif id == "death_egg": options = Catalog.CATEGORIES
 if not options.is_empty():
  if selection.is_empty(): selection = options.keys()[0]
  if not options.has(selection): return false
  if id == "lock_on_cartridge":
   copied_id = selection
   copied_level = levels[selection]
  elif id == "death_egg": chosen_category = selection
 elif not selection.is_empty(): return false
 levels[id] = int(levels.get(id, 0)) + 1
 removed_levels.erase(id)
 for effect: Dictionary in CATALOG[id].effects:
  if effect.id == "next_act_balls": next_act_balls += int(_value(id, effect))
 _count("acquisitions")
 _close_draft(id, selection)
 return true

func continue_without_pick() -> bool:
 if not _draft_open or not offers().is_empty(): return false
 _close_draft()
 return true

func _close_draft(id := "", selection := "") -> void:
 if _draft_open and not draft_history.is_empty():
  var draft: Dictionary = draft_history.back()
  draft.outcome = "kept" if id.is_empty() else "picked"
  if not id.is_empty():
   draft.pick = {"id": id, "level": levels[id], "rarity": Catalog.gameplay_rarity(id), "selection": selection,
    "useful_next": _helps_on(id, _draft_targets.next_act, selection) if _draft_targets.has("next_act") else null}
 _pending.clear()
 _draft_targets.clear()
 _draft_open = false
 reroll_index = 0
 draft_index += 1

## Automated play only sees choices that can be taken immediately.
func offers(targets := {}) -> Array[Dictionary]:
 return draft_cards(targets).filter(func(card): return not card.needs_slot)

## At capacity also show potential replacements before asking the player to drop a Buddy.
func draft_cards(targets := {}) -> Array[Dictionary]:
 if _draft_open: return _pending.duplicate(true)
 _draft_targets = targets.duplicate(true)
 for id: String in _draw_ids(0, []): _append_offer(id)
 _draft_open = true
 draft_history.append({"after_act": draft_history.size() + 1, "deposited": act_counters.get("rings_deposited", 0),
  "outcome": "open", "hands": []})
 _record_hand(0)
 return _pending.duplicate(true)

func _record_hand(price: int) -> void:
 var shown := []
 for card in _pending:
  shown.append({"id": card.id, "level": card.level, "rarity": card.rarity, "needs_slot": card.needs_slot,
   "useful_next": _useful_next(card.id) if _draft_targets.has("next_act") else null})
 draft_history.back().hands.append({"reroll": reroll_index, "price": price, "balance": ring_bank,
  "offers": shown, "removed": []})

func reroll_cost() -> int:
 return FIRST_REROLL_COST + REROLL_INCREMENT * reroll_index

func has_reroll() -> bool:
 return _draft_open and not _next_hand().is_empty()

func reroll() -> bool:
 var price := reroll_cost()
 if not _draft_open or ring_bank < price: return false
 var next := _next_hand()
 if next.is_empty(): return false
 ring_bank -= price
 reroll_index += 1
 _count("rings_spent", price)
 _count("rerolls")
 _pending.clear()
 for id: String in next: _append_offer(id)
 _record_hand(price)
 return true

func _next_hand() -> Array[String]:
 var previous := _pending.map(func(card): return card.id)
 var next := _draw_ids(reroll_index + 1, previous)
 # A shuffle of the same cards is never worth charging for.
 if not next.any(func(id): return id not in previous): next.clear()
 return next

## Roll once for the slot's tier, then uniformly within it. Empty tiers carry
## no weight. Every draw, including a paid hand or a correction, uses this rule.
static func _weighted_pick(pool: Array, rng: RandomNumberGenerator) -> String:
 var tiers := {}
 var weight := 0
 for id: String in pool:
  var rarity := Catalog.gameplay_rarity(id)
  if not tiers.has(rarity):
   tiers[rarity] = []
   weight += int(Catalog.DRAW_WEIGHTS[rarity])
  tiers[rarity].append(id)
 var ticket := rng.randi_range(1, weight)
 for rarity: String in Catalog.DRAW_WEIGHTS:
  if not tiers.has(rarity): continue
  ticket -= int(Catalog.DRAW_WEIGHTS[rarity])
  if ticket <= 0:
   var choices: Array = tiers[rarity]
   return choices[rng.randi_range(0, choices.size() - 1)]
 return ""

static func _conflicts(id: String, others: Variant) -> bool:
 for other: String in Catalog.exclusions.get(id, []):
  if others.has(other): return true
 return false

func _draw_ids(roll: int, previous: Array) -> Array[String]:
 var valid: Array[String] = []
 var replacements: Array[String] = []
 var held: Array[String] = []
 for id: String in CATALOG:
  if not _matches(id, _draft_targets) or not _eligible(id): continue
  if id in previous:
   held.append(id)
   continue
  if can_acquire(id): valid.append(id)
  else: replacements.append(id)
 if valid.is_empty() and replacements.is_empty(): return []
 var rng := RandomNumberGenerator.new()
 var key := str(run_seed) + ":buddy-draft:" + str(draft_index)
 if roll > 0: key += ":reroll:" + str(roll)
 rng.seed = key.hash()
 # Deal fresh cards first, then protect next-Act relevance and upgrade access.
 # Keep an old match in the pool only if all fresh picks miss the upcoming Act.
 if not held.is_empty() and _draft_targets.has("next_act") and not valid.any(_useful_next) and not replacements.any(_useful_next):
  var helpful := held.filter(_useful_next)
  if not helpful.is_empty():
   var keep := _weighted_pick(helpful, rng)
   held.erase(keep)
   if can_acquire(keep): valid.append(keep)
   else: replacements.append(keep)
 var drawn: Array[String] = []
 while drawn.size() < 3 and (not valid.is_empty() or not replacements.is_empty()):
  var pool := valid
  if not replacements.is_empty():
   if valid.is_empty() or drawn.size() == 2:
    pool = replacements
   elif valid.any(func(id): return Catalog.extra_slots(id) > 0):
    # Keep one immediately usable choice. Roll slot grants against the
    # wider pool so an exhausted roster doesn't force a Legendary.
    var immediate := valid.filter(func(id): return Catalog.extra_slots(id) == 0)
    pool = immediate if drawn.is_empty() and not immediate.is_empty() else valid + replacements
  # Reserve just the opening sample. Rerolls and all later drafts use the full pool.
  if Catalog.pilot_enabled and draft_index == 0 and roll == 0 and drawn.is_empty():
   var trial := pool.filter(func(candidate): return CATALOG[candidate].get("pilot", false))
   if _draft_targets.has("next_act"): trial = trial.filter(_useful_next)
   if not trial.is_empty(): pool = trial
  var id := _weighted_pick(pool, rng)
  var source := valid if id in valid else replacements
  source.erase(id)
  for other: String in Catalog.exclusions.get(id, []):
   valid.erase(other)
   replacements.erase(other)
  drawn.append(id)
 if _draft_targets.has("next_act"):
  # Keep the original draw whenever possible. Trade at most one card within
  # its own pool so a full roster keeps both its upgrades and a replacement.
  if not _ensure_next_pick(drawn, valid, true, rng):
   _ensure_next_pick(drawn, replacements, false, rng)
 if persistent_slots() == slot_capacity() and not drawn.any(_is_upgrade):
  _ensure_upgrade(drawn, valid, held, rng)
 while drawn.size() < 3 and not held.is_empty():
  var id := _weighted_pick(held, rng)
  held.erase(id)
  if not _conflicts(id, drawn): drawn.append(id)
 return drawn

func _is_upgrade(id: String) -> bool:
 return levels.has(id)

## A full roster must still be able to grow. Reuse an old upgrade only when
## there is no fresh one, and never displace the only next-Act match.
func _ensure_upgrade(drawn: Array[String], valid: Array[String], held: Array[String], rng: RandomNumberGenerator) -> void:
 var upgrades := valid.filter(_is_upgrade)
 if upgrades.is_empty(): upgrades = held.filter(_is_upgrade)
 if upgrades.is_empty(): return
 var upgrade := _weighted_pick(upgrades, rng)
 held.erase(upgrade)
 if drawn.size() < 3:
  drawn.append(upgrade)
  return
 var protected_id := ""
 if _draft_targets.has("next_act") and not _useful_next(upgrade):
  var useful := drawn.filter(_useful_next)
  if useful.size() == 1: protected_id = useful[0]
 # Prefer trading a slot-free reward so the player can still replace a Buddy.
 var swap := 0
 for i in drawn.size():
  if drawn[i] == protected_id: continue
  swap = i
  if can_acquire(drawn[i]): break
 drawn[swap] = upgrade

func _useful_next(id: String) -> bool:
 return _helps_on(id, _draft_targets.next_act)

func _needs_progress(id: String) -> bool:
 return id == "hero_chao" or (id in ["hero_koco", "picky"] and _rate_growth(id) == 0.0)

func _helps_on(id: String, facts: Dictionary, selection := "") -> bool:
 if _needs_progress(id): return false
 # Picky's earned rate applies to every award, even on a table without racks.
 if id == "picky": return true
 if not _matches(id, facts): return false
 if id in ["dreamcast", "lock_on_cartridge"]:
  var sources := _score_sources(id, facts)
  return not sources.is_empty() if selection.is_empty() else sources.has(selection)
 if id == "death_egg":
  if selection.is_empty():
   return Catalog.CATEGORIES.keys().any(func(key): return _helps_on(id, facts, key))
  return facts.get("ring" if selection == "physical_ring" else selection, false)
 return true

## One means the upcoming Act. A missing schedule never promises a date.
func offer_timing(id: String, selection := "") -> String:
 if not _draft_targets.has("next_act"): return ""
 if Catalog.extra_slots(id) > 0: return "Future drafts"
 if _helps_on(id, _draft_targets.next_act, selection): return "Next Act"
 if _needs_progress(id): return "Builds over time"
 var offset := 2
 for facts: Dictionary in _draft_targets.get("later_acts", []):
  if _helps_on(id, facts, selection): return "In %d Acts" % offset
  offset += 1
 if not _helps_on(id, _draft_targets, selection): return "No match on course"
 return "Later in rotation"

func _ensure_next_pick(drawn: Array[String], remaining: Array[String], fits: bool, rng: RandomNumberGenerator) -> bool:
 var slots: Array[int] = []
 for i in drawn.size():
  if can_acquire(drawn[i]) != fits: continue
  if _useful_next(drawn[i]): return true
  slots.append(i)
 if slots.is_empty(): return false
 var matches := remaining.filter(_useful_next)
 if matches.is_empty(): return false
 var index := slots[rng.randi_range(0, slots.size() - 1)]
 var pick := _weighted_pick(matches, rng)
 remaining.erase(pick)
 remaining.append(drawn[index])
 drawn[index] = pick
 return true

func _append_offer(id: String) -> void:
 if not _eligible(id): return
 var item := Catalog.definition(id)
 item["level"] = int(levels.get(id, 0)) + 1
 item["description"] = item.descriptions[item.level - 1]
 item["acquired"] = levels.has(id)
 item["needs_slot"] = not can_acquire(id)
 if id in ["lock_on_cartridge", "dreamcast"]:
  # Default to a rate that works next, without hiding future combinations.
  var sources := _score_sources(id, _draft_targets.get("next_act", _draft_targets))
  sources.merge(_score_sources(id, _draft_targets))
  if sources.is_empty(): return
  if id == "lock_on_cartridge": item["options"] = sources
  else: item["example_source"] = sources.keys()[0]
 if id == "death_egg":
  # Prefer a matching bonus by default. Keep all categories selectable.
  var options := {}
  if _draft_targets.has("next_act"):
   for key: String in Catalog.CATEGORIES:
    if _helps_on(id, _draft_targets.next_act, key): options[key] = Catalog.CATEGORIES[key]
  options.merge(Catalog.CATEGORIES)
  item["options"] = options
 if id == "master_king_koco" and run_counters.has(id):
  var effect: Dictionary = item.effects[0]
  item.description = "Bumpers pick up where you left off at +%d%%. Each Act you clear with this Buddy adds %d percentage points, up to %d%%." % [roundi(_rate_growth(id) * 100), roundi(_amount(id) * 100), roundi(effect.cap * 100)]
 _pending.append(item)

func _value(id: String, effect: Dictionary) -> Variant:
 return effect.values[int(levels[id]) - 1]

func _rate(id: String, level: int) -> Dictionary:
 for effect: Dictionary in CATALOG[id].effects:
  if effect.id == "score_percent":
   var rate := {"kinds": effect.kinds, "percent": effect.values[level - 1], "source": effect.get("source", "")}
   if effect.has("clean"): rate.clean = effect.clean[level - 1]
   return rate
 return {}

func modifiers() -> Dictionary:
 var bonuses := {}
 for id: String in levels:
  var rate := _rate(copied_id, copied_level) if id == "lock_on_cartridge" else _rate(id, levels[id])
  if not rate.is_empty(): bonuses[id] = rate
 return bonuses

## Compare the same 100-point play before and after the offered acquisition.
func score_example(id: String, selection := "") -> Dictionary:
 if not _eligible(id): return {}
 var active := modifiers()
 var next := active.duplicate()
 var rate := _rate(id, int(levels.get(id, 0)) + 1)
 if id == "lock_on_cartridge" and copy_targets(_draft_targets).has(selection): rate = active[selection]
 var kind := ""
 var source := ""
 if not rate.is_empty():
  next[id] = rate
 elif id == "dreamcast":
  var index := _pending.find_custom(func(offer): return offer.id == id)
  var example_source: String = _pending[index].example_source if index >= 0 else _score_sources(id, _draft_targets).keys()[0]
  rate = active[example_source]
 elif id == "death_egg":
  kind = {"physical_ring": "ring", "bumper": "bumper", "enemy": "enemy", "gimmick": "switch"}.get(selection, "ring")
 elif CATALOG[id].effects[0].id == "last_ball_bumper": kind = "bumper"
 elif id == "master_king_koco": kind = "bumper"
 else: return {}
 if not rate.is_empty():
  kind = str(rate.kinds[0])
  source = rate.source
  if kind == "*": kind = "bumper"
 if kind == "switch": source = "switch"
 var before := _example_total(kind, source, active, levels.has("dreamcast"), chosen_category)
 var after := _example_total(kind, source, next, levels.has("dreamcast") or id == "dreamcast", selection if id == "death_egg" else chosen_category)
 if CATALOG[id].effects[0].id == "last_ball_bumper": after += roundi(100 * _amount(id))
 if id == "master_king_koco": after += roundi(100 * _rate_growth(id))
 return {"kind": kind, "before": before, "after": after}

func _example_total(kind: String, source: String, rates: Dictionary, amplify: bool, category: String) -> int:
 var points := 100
 for id: String in rates:
  var rate: Dictionary = rates[id]
  if rate.source != "" and rate.source != source: continue
  var factor := 1.0 + _amount("dreamcast") if amplify and id != "lock_on_cartridge" else 1.0
  points += _rate_bonus(id, kind, 100, rate, factor, true)
 return points + _category_points(Scorecraft.score_category(kind), 100, category) + total(_growth(kind, 100))

## Round a clean-Ball bonus once. Only its fixed base can be copied or amplified.
static func _rate_bonus(id: String, kind: String, normal: int, rate: Dictionary, factor: float, clean: bool) -> int:
 if rate.has("clean") and id != "lock_on_cartridge" and clean:
  return roundi(normal * (float(rate.percent) * factor + float(rate.clean)))
 return Scorecraft.buddy_bonus(kind, normal, rate, factor)

func physics_modifier() -> PhysicsModifier:
 var modifier := PhysicsModifier.new()
 modifier.display_name = "Buddies"
 for id: String in levels:
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id != "physics": continue
   var values: Dictionary = _value(id, effect)
   for key: String in values: modifier.multipliers[key] = float(modifier.multipliers.get(key, 1.0)) * float(values[key])
 return modifier

func begin_act(base_balls: int, practice: bool, zone_index: int) -> int:
 act_counters.clear()
 _ring_sources.clear()
 _stored_charge.clear()
 act_contributions.clear()
 _seen_switches.clear()
 _seen_bumpers.clear()
 _rail_armed = false
 if zone != zone_index:
  zone_counters.clear()
  zone = zone_index
 var stock := base_balls
 for id: String in levels:
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id == "special_refund" and not run_counters.has(id + "_armed"): _count(id + "_armed")
   if effect.id == "starting_balls" and not practice: stock += int(_value(id, effect))
 stock = maxi(1, stock) + next_act_balls
 next_act_balls = 0
 return stock

## These event effects each have one tuned value, independent of static score upgrades.
static func _amount(id: String) -> float:
 return float(CATALOG[id].effects[0].values[0])

func _once(id: String) -> bool:
 if not levels.has(id) or act_counters.has(id): return false
 _count(id)
 return true

func cleared_act(clean: bool, challenge: bool, has_next: bool) -> void:
 # Settle once, including the final Act. Drains and retries never reset the set.
 if act_counters.has("rings_deposited"): return
 ring_bank += _ring_sources.size()
 _count("rings_deposited", _ring_sources.size())
 for id: String in levels:
  if CATALOG[id].effects[0].id == "special_refund": act_counters.erase(id + "_armed")
 _stored_charge.clear()
 if levels.has("master_king_koco") and _rate_growth("master_king_koco") < float(CATALOG.master_king_koco.effects[0].cap):
  _count("master_king_koco")
 if not has_next: return
 if challenge and clean and levels.has("hero_chao") and not run_counters.has("hero_chao"):
  _count("hero_chao")
  next_act_balls += int(_amount("hero_chao"))

func ball_lost(before_target: bool, practice: bool) -> bool:
 _rail_armed = false
 # A refund, rescue or Practice retry is still a loss of the clean Ball.
 act_counters["ball_lost"] = true
 if practice or not before_target or not levels.has("jade_wisp") or run_counters.has("jade_wisp"): return false
 _count("jade_wisp")
 return true

func special_used() -> void:
 # Detach the rewards before emitting any callbacks. Each gets one attempt
 # after a successful spend, even if the remaining meter space is limited.
 var stored := _stored_charge
 _stored_charge = {}
 for id: String in levels:
  var effect: Dictionary = CATALOG[id].effects[0]
  if effect.id == "special_rings":
   act_counters["powered_rings"] = int(act_counters.get("powered_rings", 0)) + int(effect.rings)
  if effect.id == "special_refund" and act_counters.has(id + "_armed") and _once(id):
   charge_requested.emit(_value(id, effect), id)
 for id: String in stored:
  stored_charge_released.emit(stored[id].normal, stored[id].team, id)
 if levels.has("hero_koco") and _rate_growth("hero_koco") < float(CATALOG.hero_koco.effects[0].cap):
  _count("hero_koco")

func rack_cleared(object_id: String) -> void:
 if CATALOG.picky.effects[0].id != "rack_growth": return
 if not levels.has("picky") or object_id.is_empty() or _seen_racks.has(object_id): return
 if _seen_racks.size() >= int(CATALOG.picky.effects[0].every): return
 _seen_racks[object_id] = true
 _count("picky")

func _rate_growth(id: String) -> float:
 var effect: Dictionary = CATALOG[id].effects[0]
 var steps := floori(float(run_counters.get(id, 0)) / float(effect.get("every", 1)))
 return minf(float(effect.get("cap", _amount(id))), float(effect.get("start", 0.0)) + steps * _amount(id))

func _growth(kind: String, normal: int) -> Dictionary:
 var added := {}
 for id: String in ["master_king_koco", "hero_koco", "picky"]:
  if not levels.has(id): continue
  if id == "master_king_koco" and kind != "bumper": continue
  if id == "hero_koco" and kind != "ring": continue
  var reward := roundi(normal * _rate_growth(id))
  if reward > 0: added[id] = reward
 return added

func _charge_once(id: String) -> void:
 if _once(id): charge_requested.emit(_amount(id), id)

func record_charge(id: String, gained: float, excess := {}) -> void:
 if not excess.is_empty() and not act_counters.has("rings_deposited") and CATALOG[id].effects.any(func(e): return e.id in ["link_charge", "tier_charge", "spring_charge"]):
  _stored_charge[id] = excess
 var key := "charge:" + id
 for counters: Dictionary in [run_counters, zone_counters, act_counters]:
  counters[key] = float(counters.get(key, 0.0)) + gained

func combo_advanced(kind: StringName, _object_id: String, tier: int, _started: bool, scoring: Scorecraft = null) -> void:
 for id: String in levels:
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id == "link_time" and kind == &"ring_link" and scoring != null:
    scoring.remaining += float(_value(id, effect))
    _count(id)
   if effect.id == "tier_charge" and tier == 4:
    # Egg Emperor can also pay out on a Special impact in the same Act.
    var key := id if CATALOG[id].effects.size() == 1 else id + ":tier_charge"
    if not act_counters.has(key):
     _count(key)
     charge_requested.emit(_value(id, effect), id)

func spring_used() -> void:
 _charge_once("orange_wisp")

func rail_completed(scoring: Scorecraft) -> void:
 if levels.has("tornado") and not act_counters.has("tornado"): _rail_armed = true
 if scoring.chain > 0 and _once("pink_wisp"):
  # Extend this window once. The normal next refresh or decay uses the standard duration.
  scoring.remaining += _amount("pink_wisp")

static func _category_points(category: String, normal: int, selected: String) -> int:
 if selected.is_empty() or not Catalog.CATEGORIES.has(category): return 0
 if category == selected: return roundi(normal * _amount("death_egg"))
 return maxi(1 - normal, roundi(normal * float(CATALOG.death_egg.effects[0].penalty)))

func _distinct(id: String, object_id: String, seen: Dictionary, bonuses: Dictionary) -> void:
 if not levels.has(id) or object_id.is_empty() or seen.has(object_id): return
 seen[object_id] = true
 _count(id)
 if seen.size() % int(CATALOG[id].effects[0].every) == 0: bonuses[id] = int(_amount(id))

## Repeated hits fill one part only. Cash out on the third distinct event,
## whether it arrived through Scorecraft or the physical pickup callback.
func _trio(id: String, part: String, bonuses: Dictionary) -> void:
 if not act_counters.has("trio"): act_counters.trio = {}
 act_counters.trio[part] = true
 if act_counters.trio.size() == 3:
  act_counters.erase("trio")
  bonuses[id] = int(_amount(id))
  _count(id)

## Resolve against the accepted normal award. No secondary scoring or pickup events.
func resolve_award(details: Dictionary, built: bool, rates: Dictionary, source_type: String, last_ball: bool) -> void:
 if levels.is_empty(): return
 var kind: String = details.kind
 var normal: int = details.normal_total
 var bonuses: Dictionary = details.buddy_bonuses
 var switch_hit := source_type in ["switch_target", "wall_switch"]
 var amplification := 0
 var clean := not act_counters.has("ball_lost")
 for id: String in rates:
  var rate: Dictionary = rates[id]
  var required: String = rate.get("source", "")
  if (required == "switch" and not switch_hit) or (required == "drop_bank" and source_type != "drop_target_bank"):
   bonuses.erase(id)
   continue
  if rate.has("clean") and id != "lock_on_cartridge" and clean:
   var reward := _rate_bonus(id, kind, normal, rate, 1.0, true)
   if reward > 0: bonuses[id] = reward
  if levels.has("dreamcast") and id != "lock_on_cartridge":
   amplification += _rate_bonus(id, kind, normal, rate, 1.0 + _amount("dreamcast"), clean) - int(bonuses.get(id, 0))
 if amplification > 0: bonuses.dreamcast = amplification
 var signed_points := _category_points(details.category, normal, chosen_category)
 if signed_points != 0: bonuses.death_egg = signed_points
 bonuses.merge(_growth(kind, normal))
 for id: String in levels:
  var effect: Dictionary = CATALOG[id].effects[0]
  match effect.id:
   "trio":
    if kind in ["bumper", "enemy"]: _trio(id, kind, bonuses)
   "tier_points":
    if built and details.chain >= 2:
     var key := id + ":%d" % details.chain
     if not act_counters.has(key):
      act_counters[key] = true
      _count(id)
      bonuses[id] = int(details.chain) * int(_value(id, effect))
   "ring_bumper":
    if kind == "bumper" and act_counters.erase("chocola_ready"):
     bonuses[id] = int(_value(id, effect))
   "bumper_primes_ring":
    if kind == "bumper": act_counters.cheese_ready = true
   "distinct_bumpers":
    if kind == "bumper": _distinct(id, details.object_id, _seen_bumpers, bonuses)
   "last_ball_bumper":
    if kind == "bumper" and last_ball and details.fresh_bumper:
     bonuses[id] = roundi(normal * _amount(id))
   "distinct_switches":
    if kind == "switch" and switch_hit: _distinct(id, details.object_id, _seen_switches, bonuses)
   "combo_four":
    if built:
     _count(id)
     if int(act_counters[id]) % int(effect.every) == 0: bonuses[id] = int(_value(id, effect))
   "first_impact":
    if kind in ["bumper", "enemy"] and details.ability in ["homing", "table_smash"] and _once(id):
     bonuses[id] = int(_value(id, effect))
   "first_link":
    if built and kind == "ring" and _once(id): bonuses[id] = int(_value(id, effect))
   "link_charge":
    if built and kind == "ring": _charge_once(id)
 if kind == "enemy" and details.multiplier == 4 and _once("mini_ark"):
  bonuses.mini_ark = int(_amount("mini_ark"))
 if built and _rail_armed and _once("tornado"):
  _rail_armed = false
  bonuses.tornado = int(_amount("tornado"))

func rescue() -> bool:
 for id: String in levels:
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id != "rescue" or int(rescues_used.get(id, 0)) >= int(_value(id, effect)): continue
   rescues_used[id] = int(rescues_used.get(id, 0)) + 1
   _count("rescues")
   return true
 return false

func physical_ring_collected(source_id := "", bonuses := {}) -> void:
 # Respawned pickups still score and advance Buddy cadence as usual.
 if not source_id.is_empty() and not act_counters.has("rings_deposited"):
  if levels.has("picky") and CATALOG.picky.effects[0].id == "ring_growth" and not _ring_sources.has(source_id):
   if _rate_growth("picky") < float(CATALOG.picky.effects[0].cap): _count("picky")
  _ring_sources[source_id] = true
 _count("physical_rings")
 for id: String in levels:
  for effect: Dictionary in CATALOG[id].effects:
   match effect.id:
    "trio": _trio(id, "ring", bonuses)
    "ring_bumper": act_counters.chocola_ready = true
    "bumper_primes_ring":
     if act_counters.erase("cheese_ready"): bonuses[id] = int(_value(id, effect))
    "special_rings":
     if int(act_counters.get("powered_rings", 0)) > 0:
      act_counters.powered_rings -= 1
      bonuses[id] = int(_value(id, effect))
   if effect.id != "physical_ring_cadence": continue
   cadence[id] = int(cadence.get(id, 0)) + 1
   if int(cadence[id]) >= int(effect.every):
    cadence[id] -= int(effect.every)
    var index := int(levels[id]) - 1
    if effect.has("points"): bonuses[id] = int(effect.points[index])
    if effect.has("charge"): charge_requested.emit(float(effect.charge[index]), id)
    _virtual_rings(int(_value(id, effect)), id)

func enemy_destroyed(_enemy_type: StringName, _object_id: String, _source: StringName) -> void:
 _count("enemies")
 for id: String in levels:
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id == "enemy_charge": charge_requested.emit(_value(id, effect), id)
   if effect.id == "enemy_rings": _virtual_rings(int(_value(id, effect)), id)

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
 return {"ring_bank": ring_bank, "reroll_index": reroll_index, "slot_capacity": slot_capacity(),
  "stored_charge": _stored_charge.duplicate(true),
  "removed": removed_levels.duplicate(), "rescues_used": rescues_used.duplicate(), "next_act_balls": next_act_balls, "cadence": cadence.duplicate(), "run": run_counters.duplicate(), "zone": zone_counters.duplicate(), "act": act_counters.duplicate(true), "summary": summary(), "copied_id": copied_id, "copied_level": copied_level, "chosen_category": chosen_category, "rail_armed": _rail_armed}

func progress(id: String) -> String:
 var effect: Dictionary = CATALOG[id].effects[0]
 match effect.id:
  "ring_bumper": return "Bumper bonus ready" if act_counters.has("chocola_ready") else "Collect a physical Ring"
  "bumper_primes_ring": return "Ring bonus ready" if act_counters.has("cheese_ready") else "Hit a bumper"
  "enemy_charge": return "%.1f charge gained" % run_counters.get("charge:" + id, 0.0)
  "link_time": return "+%s seconds this run" % str(float(run_counters.get(id, 0)) * _amount(id))
  "tier_points": return "%d / 3 combo tiers this Act" % act_counters.get(id, 0)
  "special_rings": return "%d powered Rings left" % act_counters.get("powered_rings", 0)
  "trio":
   var missing := PackedStringArray()
   for part in ["ring", "bumper", "enemy"]:
    if not act_counters.get("trio", {}).has(part): missing.append(part.capitalize())
   return "Need " + " + ".join(missing)
  "extra_slots": return "+%d slot%s this run" % [Catalog.extra_slots(id), "s" if Catalog.extra_slots(id) > 1 else ""]
  "copy": return "%s Lv.%d" % [CATALOG[copied_id].name, copied_level]
  "category": return Catalog.CATEGORIES[chosen_category]
  "refund": return "Refund used" if run_counters.has(id) else "Refund ready"
  "clean_act": return "Reward earned" if run_counters.has(id) else "Clean Act needed"
  "score_percent":
   if not effect.has("clean"): return ""
   if _draft_open: return "Clean bonus resets next Act"
   return "Base bonus" if act_counters.has("ball_lost") else "Clean Ball bonus active"
  "special_refund":
   var reward := "Wish" if id == "shahra" else "Refund"
   if run_counters.has(id): return reward + " used · +%d charge" % int(run_counters.get("charge:" + id, 0))
   if not run_counters.has(id + "_armed"): return reward + " next Act"
   return reward + (" ready" if act_counters.has(id + "_armed") else " expired")
  "physical_ring_cadence":
   var label := "%d / %d physical Rings" % [cadence.get(id, 0), effect.every]
   if effect.has("charge"): label += " · +%d charge" % int(run_counters.get("charge:" + id, 0))
   return label
  "ring_growth": return "%d / 24 distinct Rings · +%d%%" % [run_counters.get(id, 0), roundi(_rate_growth(id) * 100)]
  "combo_four": return "%d / 4 combo hits" % (int(act_counters.get(id, 0)) % int(effect.every))
  "rack_growth": return "%d / 3 racks" % _seen_racks.size() if _seen_racks.size() < 3 else "+2% active"
  "act_growth": return "+%d%% Bumper score" % roundi(_rate_growth(id) * 100)
  "special_growth": return "%d / 8 Specials · +%d%% Ring score" % [run_counters.get(id, 0), roundi(_rate_growth(id) * 100)]
  "distinct_bumpers", "distinct_switches": return "%d distinct this Act" % act_counters.get(id, 0)
  "rail_builder": return "Ready for a builder" if _rail_armed else ("Used this Act" if act_counters.has(id) else "Finish a rail")
  "spring_charge", "link_charge", "tier_charge", "first_impact":
   if effect.id == "first_impact" and CATALOG[id].effects.size() == 1: return "Used this Act" if act_counters.has(id) else "Ready"
   var label := "%.1f charge gained" % run_counters.get("charge:" + id, 0.0)
   if _stored_charge.has(id):
    label += " · %.1f saved for next Special" % (_stored_charge[id].normal + _stored_charge[id].team)
   if effect.id == "first_impact": label = ("Impact used" if act_counters.has(id) else "Impact ready") + " · " + label
   return label
  "first_link", "first_max_enemy", "rail_time": return "Used this Act" if act_counters.has(id) else "Ready"
 return ""

func summary() -> String:
 var names := PackedStringArray()
 for id: String in levels:
  var label := "%s Lv.%d" % [CATALOG[id].name, levels[id]]
  if not CATALOG[id].persistent: label = CATALOG[id].name + " (acquired)"
  if Catalog.extra_slots(id) > 0: label = CATALOG[id].name + " (" + progress(id) + ")"
  for effect: Dictionary in CATALOG[id].effects:
   if effect.id == "rescue": label += " (rescue used)" if rescues_used.has(id) else " (rescue ready)"
  if id in ["death_egg", "lock_on_cartridge", "jade_wisp", "hero_chao", "shahra", "gray_wisp", "master_king_koco"]: label += " (" + progress(id) + ")"
  names.append(label)
 return " · ".join(names) if not names.is_empty() else "No Buddies yet"

static func total(values: Dictionary) -> int:
 var amount := 0
 for value: int in values.values(): amount += value
 return amount
