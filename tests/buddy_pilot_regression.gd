extends SceneTree
## Use the same isolated environment as Play Buddy Pilot.cmd.
const Buddies = preload("res://scripts/prototype/buddies.gd")
const Page = preload("res://scripts/prototype/buddy_compendium.gd")
const Catalog = Buddies.Catalog
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
 checks += 1
 if ok: return
 failures += 1
 push_error("FAIL | " + label)

func _initialize() -> void:
 if not Catalog.pilot_enabled:
  push_error("Run this test with SSR_BUDDY_PILOT and APPDATA pointing to the same isolated directory.")
  quit(1)
  return
 _catalog_and_collection()
 _hands()
 _stack()
 _events()
 _limited_rewards()
 print("RESULT | Buddy pilot | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func _catalog_and_collection() -> void:
 var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Catalog.Pilot.INVENTORY))
 var rows: Array = plan.candidates
 check(rows.size() == 48 and Catalog.ENTRIES.size() == 100, "48 distinct additions join the live 52")
 var path := "user://pilot-test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
 var book := Page.Collection.new(path)
 var portraits := {}
 var tiers := {}
 for row: Dictionary in plan.existing + rows:
  if row.id == "christmas_yeti":
   row.id = "holiday_omochao"
   row.name = "Holiday Omochao"
  if row.id == "cheese": row.planning_families = ["bumper_ring"]
  var id: String = row.id
  var entry := Catalog.definition(id)
  tiers[entry.rarity] = int(tiers.get(entry.rarity, 0)) + 1
  var source_tier: String = "" if row.source.original_rarity == null else row.source.original_rarity
  check(entry.name == row.name and entry.rarity == row.gameplay_rarity and entry.source_rarity == source_tier, "Identity and both tiers for " + id)
  check(entry.max_level == row.max_level and entry.descriptions.size() == entry.max_level, "Ranks for " + id)
  var hash_value := FileAccess.get_sha256(entry.art_path)
  check(not hash_value.is_empty() and not portraits.has(hash_value) and not entry.source_art_url.is_empty(), "Distinct sourced portrait for " + id)
  portraits[hash_value] = true
  check(book.record(id, entry.max_level), "Record " + id)
  if row.status != "proposed": continue
  check(entry.get("pilot", false) and entry.get("requires", "any") == row.eligibility and entry.effects == row.effects, "Trigger and effects for " + id)
  var icon := Page.Cards.portrait_texture(entry.art_path)
  check(icon.get_width() > 0 and icon.get_height() > 0, "Visible pixels for " + id)
  var run := Buddies.new()
  for level in int(row.max_level):
   check(run.choose(id), "Acquire or upgrade " + id)
   for effect: Dictionary in row.effects:
    if effect.id == "physics":
     check(run.physics_modifier().multipliers == effect.values[level], "Motion settings for " + id)
    if effect.id != "score_percent": continue
    var expected := roundi(float(effect.values[level]) * 100)
    for kind in ["ring", "bumper", "enemy", "switch"]:
     var match_kind: bool = "*" in effect.kinds or kind in effect.kinds
     check(Scorecraft.buddy_bonus(kind, 100, run.modifiers()[id]) == (expected if match_kind else 0), "Score " + id + " for " + kind)
  check(not run.choose(id) and not book.record(id, entry.max_level + 1), "Maximum level for " + id)
  if entry.persistent: check(run.remove(id) and run.modifiers().is_empty(), "No lingering rate after removal")
 check(tiers == {"Common":40, "Rare":32, "Epic":20, "Legendary":8}, "Rarity population")
 check(Catalog.DRAW_WEIGHTS == {"Common":50, "Rare":30, "Epic":16, "Legendary":4}, "Preserve draft odds")
 for row: Dictionary in rows:
  for other: Dictionary in plan.existing + rows:
   if other.id == row.id: continue
   var conflict: bool = row.planning_families.any(func(family): return family in other.planning_families)
   check(Buddies._conflicts(row.id, [other.id]) == conflict and Buddies._conflicts(other.id, [row.id]) == conflict, "Symmetric family rules for %s and %s" % [row.id, other.id])
 var reopened := Page.Collection.new(path)
 check(reopened.levels == book.levels and reopened.count() == 100 and reopened.completion() == 1.0, "All discoveries survive reload")
 for suffix in ["", ".bak"]:
  DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))

func _hands() -> void:
 var plan := preload("res://scripts/prototype/run_plan.gd")
 var boards := []
 for path: String in plan.StreamPlan.ROTATION_PATHS:
  boards.append(plan.Document.load_document(path).document)
 check(boards.size() == 30, "Use only numbered Boards")
 var facts := Buddies.Course.targets(boards, false, "speed", true, 3, boards[0], [boards[0]])
 var seen := {}
 for seed_value in 1024:
  var b := Buddies.new()
  b.run_seed = seed_value
  if seed_value % 2 == 1: b.choose("chao")
  var first := b.draft_cards(facts)
  check(first.size() == 3 and b.draft_cards() == first, "Opening sample is stable")
  if seed_value % 2 == 0: check(first[0].get("pilot", false), "Opening hand includes a pilot entry")
  b.ring_bank = 20
  check(b.reroll() and b.ring_bank == 0, "Paid reroll uses the usual cost")
  for hand in [first, b.draft_cards()]:
   var ids: Array = hand.map(func(card): return card.id)
   for id: String in ids: seen[id] = true
   check(ids.size() == 3 and ids.all(func(key): return ids.count(key) == 1 and not Buddies._conflicts(key, ids)), "No siblings in the same hand")
 var missing := Catalog.ENTRIES.keys().filter(func(id): return not seen.has(id))
 check(missing.is_empty(), "Every ID can appear on numbered Boards. Missing %s" % str(missing))
 print("PILOT | %d distinct IDs in seeded Board hands" % seen.size())
 var flight := Buddies.Course.targets(boards, false, "flight", true, 3)
 var check_run := Buddies.new()
 check(not check_run._matches("egg_emperor", flight) and check_run._matches("flying_dog", flight), "Flight has ordinary impacts but no Special damage trigger")
 var full := Buddies.new()
 for id in ["basket_chao", "flicky", "tornado_2", "chip", "red_wisp"]:
  check(full.choose(id), "Fill a slot with " + id)
 var hand := full.draft_cards(facts)
 check(hand.any(func(c): return c.acquired) and hand.any(func(c): return c.needs_slot), "A full roster still offers upgrades and replacements")
 check(not full.can_acquire("nutcracker_chao") and full.remove("basket_chao") and full.can_acquire("nutcracker_chao"), "Dropping a sibling releases the family")
 var legacy := Buddies.new()
 check(legacy.choose("knuckles_omochao") and legacy.choose("master_king_koco"), "Keep existing legal pairs")
 var bare := Buddies.new()
 var choices := bare.draft_cards({"next_act":{}})
 check(choices.all(func(card): return not card.has("pilot") or not card.has("requires")), "Unavailable targets cannot qualify")

func _stack() -> void:
 var b := Buddies.new()
 for id in ["nutcracker_chao", "nutcracker_chao", "lock_on_cartridge", "dreamcast"]:
  check(b.choose(id, "nutcracker_chao" if id == "lock_on_cartridge" else ""), "Stack " + id)
 var sc := Scorecraft.new()
 sc.award_bonuses = b.modifiers()
 sc.resolve_buddy_award = func(d, built): b.resolve_award(d, built, sc.award_bonuses, "", false)
 sc.config = sc.config.duplicate()
 sc.config.multiplier_cap = 4
 for i in 4:
  var bumper := Node.new()
  bumper.set_meta("scoring_source", str(i))
  sc.award_bumper(bumper)
  bumper.free()
 check(sc.last_award.total == 895 and sc.last_award.buddy_bonuses == {"nutcracker_chao":220, "lock_on_cartridge":220, "dreamcast":55}, "Amplify the original once and keep the copy separate")
 check(b.remove("nutcracker_chao") and b.modifiers().keys() == ["lock_on_cartridge"], "Snapshot survives source removal")
 sc.free()

func _build(ids: Array) -> Buddies:
 var run := Buddies.new()
 for id: String in ids: check(run.choose(id), "Equip " + id)
 run.begin_act(3, false, 1)
 return run

## Match the order of the real pickup hook and score resolution without playing an Act.
func _award(b: Buddies, kind: String, key: String, tier := 0, ability := "", last := false) -> Dictionary:
 var bonuses := {}
 if kind == "ring": b.physical_ring_collected(key, bonuses)
 var rates := b.modifiers()
 for id: String in rates:
  var amount := Scorecraft.buddy_bonus(kind, 100, rates[id])
  if amount > 0: bonuses[id] = amount
 var receipt := {"kind":kind, "normal_total":100, "category":Scorecraft.score_category(kind),
  "ability":ability, "chain":tier, "multiplier":tier, "fresh_bumper":tier > 0,
  "object_id":key, "buddy_bonuses":bonuses}
 b.resolve_award(receipt, tier > 0, rates, "", last)
 return bonuses

func _events() -> void:
 var b := _build(["cheese", "chocola", "cubot", "agent_chao", "new_yoke_city_froggy"])
 _award(b, "bumper", "a", 1)
 _award(b, "bumper", "a")
 check(_award(b, "ring", "1", 2) == {"cheese":30, "new_yoke_city_froggy":115}, "One prime and first Ring Link")
 check(_award(b, "enemy", "e", 3) == {"agent_chao":250}, "Trio pays once")
 check(_award(b, "bumper", "b", 4) == {"chocola":30, "cubot":80}, "Only genuine builders advance Cubot")
 check(b.act_counters.physical_rings == 1, "Points never create pickups")
 b = _build(["tweedledee_cheese", "tweedledum_chocola", "sage_red", "sega_saturn", "sega_saturn"])
 var charges := {}
 b.charge_requested.connect(func(amount, id): charges[id] = amount)
 b.special_used()
 _award(b, "bumper", "a")
 check(_award(b, "ring", "1") == {"tweedledee_cheese":45, "sage_red":65}, "Two independent Ring payoffs")
 check(_award(b, "bumper", "b") == {"tweedledum_chocola":45}, "Opposite direction can coexist")
 for i in [2, 3]: _award(b, "ring", str(i))
 check(_award(b, "ring", "4") == {"sega_saturn":40} and charges.sega_saturn == 6, "Level two cadence and three powered Rings")
 check(b.act_counters.physical_rings == 4 and b.act_counters.virtual_rings == 2, "Virtual Rings never recurse")
 b = _build(["egg_emperor", "crimson_wisp", "sage_blue", "nega_mother_wisp", "genesis"])
 charges.clear()
 b.charge_requested.connect(func(amount, id): charges[id] = charges.get(id, 0) + amount)
 check(_award(b, "bumper", "a", 2, "homing") == {"egg_emperor":225, "genesis":56}, "Special impact and first tier")
 check(_award(b, "bumper", "a", 2, "homing").is_empty(), "Impact and tier cannot pay twice")
 var scoring := Scorecraft.new()
 scoring.remaining = 1.0
 b.combo_advanced(&"ring_link", "1", 3, false, scoring)
 check(scoring.remaining == 2.25, "Sage extends the link by exactly 1.25 seconds")
 scoring.free()
 _award(b, "ring", "1", 3)
 b.enemy_destroyed(&"badnik", "e", &"ball")
 for i in 2: b.combo_advanced(&"bumper", "b", 4, false)
 check(charges == {"egg_emperor":15.0, "crimson_wisp":9.0, "nega_mother_wisp":22.0}, "Independent charge hooks %s" % str(charges))
 b.record_charge("egg_emperor", 5, {"normal":10, "team":0})
 check(b.state().stored_charge.egg_emperor.normal == 10, "Tier charge overflow is saved")
 b.special_used()
 check(b.state().stored_charge.is_empty(), "Stored charge releases once")
 b = _build(["king_arthur", "lock_on_cartridge", "dreamcast"])
 check(_award(b, "ring", "1") == {"king_arthur":14, "lock_on_cartridge":5, "dreamcast":1}, "Clean bonus stays outside copying and amplification")
 b.ball_lost(true, false)
 check(_award(b, "ring", "2").king_arthur == 5, "A lost Ball ends the clean rate")

func _limited_rewards() -> void:
 var b := _build(["picky", "knight_sonic_chao", "raider_chao"])
 for i in 100: _award(b, "ring", "repeated")
 check(b.run_counters.picky == 1, "Retries cannot farm growth")
 for i in 40: _award(b, "ring", str(i))
 check(b.run_counters.picky == 24 and _award(b, "ring", "41").picky == 6, "Growth stops at six percent")
 for i in 2: _award(b, "bumper", str(i), 1)
 check(_award(b, "bumper", "1", 0, "", true) == {"picky":6}, "Last Ball requires a fresh bumper")
 check(_award(b, "bumper", "2", 1, "", true) == {"picky":6, "raider_chao":70, "knight_sonic_chao":40}, "Third distinct bumper combines with last Ball")
 b = _build(["gray_wisp", "eggie", "excalibur_sonic_chao"])
 var refunds := []
 b.charge_requested.connect(func(amount, id): refunds.append([id, amount]))
 b.special_used()
 b.special_used()
 check(b.rescue() and not b.rescue() and _award(b, "enemy", "e").excalibur_sonic_chao == 8, "Once-only rescue keeps its fixed rate")
 check(b.remove("excalibur_sonic_chao") and not b.can_acquire("chip"), "Swapping cannot reset a rescue")
 check(b.begin_act(3, false, 2) == 3, "The extra Ball expires")
 b.special_used()
 check(refunds == [["gray_wisp", 25.0]], "First Special in next Act only %s" % str(refunds))
