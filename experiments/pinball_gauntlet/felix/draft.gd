extends RefCounted
## Pick through ZoneRun's draft actions. Never inspect a hidden hand or the course.
const Catalog = preload("res://scripts/prototype/buddy_catalog.gd")
const TIERS := {"Common": 0, "Rare": 1, "Epic": 2, "Legendary": 3}
const PERSONALITIES := ["felix", "strategist", "survivor", "combo", "gambler", "random"]
var personality: String
var rng := RandomNumberGenerator.new()

func _init(style: String, run_seed: int) -> void:
 personality = style
 rng.seed = ("felix-policy:" + str(run_seed)).hash()

func play(game: Node) -> Dictionary:
 var team = game.buddies
 if personality not in PERSONALITIES or not game.drafting or team.draft_history.is_empty() or team.draft_history.back().outcome != "open":
  return {"error": "Expected a supported personality and open Buddy draft."}
 var decision := {"before": team.levels.duplicate(), "rings_before": team.ring_bank,
  "capacity_before": team.slot_capacity(), "used_before": team.persistent_slots()}
 var notes: Array[Dictionary] = []
 while true:
  var cards: Array = team.draft_cards()
  var info := {"cost": team.reroll_cost(), "available": team.has_reroll(), "cards": {}}
  var choices := []
  var may_keep := true
  for card: Dictionary in cards:
   var options: Dictionary = card.get("options", {})
   var selection: String = options.keys()[0] if not options.is_empty() else ""
   var timing: String = team.offer_timing(card.id, selection)
   var rank := _rank(card.id, card.level, team, timing, selection)
   info.cards[card.id] = {"timing": timing, "options": options, "rank": rank.value}
   if not card.needs_slot: may_keep = false
   var choice := {"id": card.id, "selection": selection, "rank": rank.value, "reason": rank.reason, "drop": ""}
   if card.needs_slot:
    # Do not drop the source needed to keep a selector on the table.
    var protect: String = card.get("example_source", selection)
    var victim := _replacement(team, protect)
    if victim.is_empty(): continue
    choice.drop = victim.id
    choice["retention"] = victim.rank
   choices.append(choice)
  var keep := {"id": "", "selection": "", "drop": "", "rank": -1, "reason": "Keep the roster. No immediate pick."}
  var best: Dictionary = keep
  if personality == "random":
   if may_keep: choices.append(keep)
   best = choices[rng.randi_range(0, choices.size() - 1)]
  else:
   for choice: Dictionary in choices:
    if may_keep and choice.has("retention") and choice.rank <= choice.retention: continue
    if best.id.is_empty() or choice.rank > best.rank: best = choice
  var reroll := ""
  if info.available and team.ring_bank >= info.cost:
   reroll = _reroll(best.rank, notes.size())
  info["reason"] = reroll if not reroll.is_empty() else best.reason
  notes.append(info)
  if not reroll.is_empty():
   if not game.reroll_buddies(): return {"error": "Displayed reroll rejected."}
   continue
  if not best.drop.is_empty():
   if not game.remove_buddy(best.drop): return {"error": "Roster removal rejected."}
   info.reason += " Replace " + Catalog.ENTRIES[best.drop].name + "."
  if not best.id.is_empty():
   # Removal refreshes selectors and the eligibility of dependent offers.
   var legal := false
   for offer: Dictionary in team.offers():
    if offer.id != best.id: continue
    var keys: Array = offer.get("options", {}).keys()
    if not keys.is_empty():
     best.selection = keys[rng.randi_range(0, keys.size() - 1)] if personality == "random" else keys[0]
    legal = true
   if not legal: return {"error": "Selected offer disappeared after removal."}
  if not game.choose_buddy(best.id, best.selection): return {"error": "Buddy choice rejected."}
  break
 # Preserve the exact game record, including the paid hands and removals.
 decision.merge(team.draft_history.back().duplicate(true))
 if decision.hands.size() != notes.size() or decision.outcome == "open":
  return {"error": "Buddy history does not match decisions."}
 for i in notes.size():
  var hand: Dictionary = decision.hands[i]
  for offer: Dictionary in hand.offers: offer.merge(notes[i].cards[offer.id])
  notes[i].erase("cards")
  hand.merge(notes[i])
 decision.merge({"reason": notes.back().reason, "after": team.levels.duplicate(),
  "rings_after": team.ring_bank, "capacity_after": team.slot_capacity(), "used_after": team.persistent_slots()})
 return decision

func _reroll(rank: int, rolls: int) -> String:
 match personality:
  "gambler":
   if rolls < 3 and rank < 20: return "Spend for Epic, Legendary or a risky payoff."
  "strategist":
   if rolls == 0 and rank < 8: return "Look for a stronger fit or an upgrade."
  "survivor":
   if rolls == 0 and rank < 7: return "Look for protection or a steadier bonus."
  "combo":
   if rolls == 0 and rank < 7: return "Seek more combo time, speed or charge."
  "random":
   if rolls == 0 and rng.randf() < 0.25: return "Seeded one-in-four reroll."
 return ""

func _replacement(team, protect: String) -> Dictionary:
 var options := []
 var worst := {}
 for id: String in team.levels:
  if not Catalog.ENTRIES[id].persistent or id == protect: continue
  var value: int = _rank(id, team.levels[id], team, "").value
  if personality != "felix" and (team.rescues_used.has(id) or (id in ["jade_wisp", "hero_chao"] and team.run_counters.has(id))):
   value = -100
  var candidate := {"id": id, "rank": value}
  options.append(candidate)
  if worst.is_empty() or value < worst.rank: worst = candidate
 if personality == "random" and not options.is_empty(): return options[rng.randi_range(0, options.size() - 1)]
 return worst

# These are preference weights for visible card mechanics, never simulated points.
func _rank(id: String, level: int, team, timing: String, selection := "") -> Dictionary:
 var rarity := Catalog.gameplay_rarity(id)
 if personality == "felix": return {"value": TIERS[rarity], "reason": "Highest rarity, " + rarity + ". First card wins ties."}
 if personality == "random": return {"value": 0, "reason": "Seeded uniform choice among legal cards."}
 var traits := _traits(id)
 var value := 2
 var reasons := PackedStringArray()
 if personality == "gambler":
  value = 10 * int(TIERS[rarity])
  reasons.append(rarity)
  if traits.has("risk") or traits.has("amplify") or traits.has("copy"):
   value += 12
   reasons.append("high upside")
 else:
  if timing == "Next Act":
   value += 2
   reasons.append("ready next Act")
  if traits.has("risk"):
   value -= 12 if personality == "survivor" else 3
   reasons.append("risk penalty")
  if traits.has("extra_slots"):
   value += 5 + Catalog.extra_slots(id)
   reasons.append("extra capacity")
  if personality == "survivor":
   if traits.has("safety"):
    value += 12
    reasons.append("Ball protection")
   elif traits.has("steady"):
    value += 5
    reasons.append("steady scoring")
  elif personality == "combo":
   if traits.has("momentum") or traits.has("charge"):
    value += 9 if traits.has("momentum") else 6
    reasons.append("momentum" if traits.has("momentum") else "Special charge")
  elif personality == "strategist":
   if traits.has("steady") or traits.has("safety"):
    value += 3
    reasons.append("reliable effect")
   for owned: String in team.levels:
    if owned == id: continue
    var other := _traits(owned)
    # A Lock-On snapshot never grows when its source is upgraded later.
    if (traits.has("copy") and owned == selection) or _pair(traits, other) or _pair(other, traits):
     value += 6
     reasons.append("pairs with " + Catalog.ENTRIES[owned].name)
     break
 if level > 1:
  value += 3
  reasons.append("level %d" % level)
 if reasons.is_empty(): reasons.append("best remaining fit")
 return {"value": value, "reason": personality.capitalize() + " prefers " + ", ".join(reasons) + "."}

func _pair(a: Dictionary, b: Dictionary) -> bool:
 return ((a.has("score_percent") and b.has("amplify"))
  or (a.has("charge") and b.has("special"))
  or (a.has("magnet") and b.has("rings"))
  or (a.has("time") and b.has("tier")))

func _traits(id: String) -> Dictionary:
 var traits := {}
 for effect: Dictionary in Catalog.ENTRIES[id].effects:
  var kind: String = effect.id
  traits[kind] = true
  if kind in ["rescue", "refund", "next_act_balls", "clean_act"]: traits.safety = true
  if kind in ["starting_balls", "category"]: traits.risk = true
  if kind == "score_percent" and "*" in effect.kinds: traits.steady = true
  if kind == "physical_ring_cadence":
   traits.steady = true
   if effect.has("charge"): traits.charge = true
  if kind in ["link_time", "rail_time"]: traits.time = true
  if kind in ["tier_points", "tier_charge", "first_max_enemy", "combo_four"]: traits.tier = true
  if kind in ["link_charge", "tier_charge", "spring_charge", "enemy_charge", "special_refund"]: traits.charge = true
  if kind in ["first_impact", "special_rings", "special_growth"]: traits.special = true
  if kind in ["ring_bumper", "physical_ring_cadence", "first_link", "link_charge", "link_time", "trio", "special_rings"]: traits.rings = true
  if kind == "physics":
   var factors: Dictionary = effect.values[0]
   if factors.has("gravity_scale") or factors.has("max_downward_speed") and factors.max_downward_speed < 1: traits.safety = true
   if factors.has("rolling_acceleration") or factors.has("max_rolling_speed"): traits.momentum = true
   if factors.has("ring_magnet_radius"): traits.magnet = true
 if traits.has("time") or traits.has("tier") or traits.has("rail_builder"): traits.momentum = true
 return traits
