extends SceneTree
## Exercise the same Scorecraft receipt, event state and catalog used by ZoneRun.
const Buddies = preload("res://scripts/prototype/buddies.gd")
const Plan = preload("res://scripts/prototype/run_plan.gd")
var checks := 0
var failures := 0
var build: RefCounted
var scoring := Scorecraft.new()
var source_type := ""
var last_ball := false
var charges := {}

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error("FAIL | " + label)

func _initialize() -> void:
 scoring.config = ScorecraftConfig.new()
 scoring.config.multiplier_cap = 4
 scoring.resolve_buddy_award = func(details, built):
  # Synthetic score probes have no pickup source.
  if details.kind == "ring" and not details.object_id.is_empty():
   build.physical_ring_collected(details.object_id, details.buddy_bonuses)
  build.resolve_award(details, built, scoring.award_bonuses, source_type, last_ball)
 scoring.score_awarded.connect(func(details):
  check(details.total == details.normal_total + details.team_bonus + Buddies.total(details.buddy_bonuses), "One receipt reconciles all contributions")
  build.record_score(details))
 scoring.combo_advanced.connect(func(kind, id, tier, started): build.combo_advanced(kind, id, tier, started, scoring))
 _drafts()
 _specialists()
 _combinations()
 _event_awards()
 _progression()
 _clean_ball_and_growth()
 _wish_and_rings()
 _new_buddies()
 _slot_upgrades()
 _ball_economy()
 _removal()
 scoring.free()
 print("RESULT | Catalog expansion | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func equip(ids: Array) -> void:
 build = Buddies.new()
 source_type = ""
 last_ball = false
 charges.clear()
 build.charge_requested.connect(func(amount: float, id: String):
  charges[id] = charges.get(id, 0.0) + amount
  build.record_charge(id, amount))
 for id: String in ids: check(build.choose(id), "Can acquire " + id)
 build.begin_act(3, false, 0)
 scoring.team = null
 scoring.reset("Fixture", true)
 scoring.award_bonuses = build.modifiers()

func _drafts() -> void:
 var docs := []
 for path: String in Plan.source_paths(): docs.append(Plan.Document.load_document(path).document)
 var targets := Buddies.Course.targets(docs, false, "speed", true, 3)
 for id: String in Buddies.CATALOG:
  var card := Buddies.Catalog.definition(id)
  check(card.descriptions.size() == card.max_level and not card.effects.is_empty(), "Description and gameplay recipe for " + id)
  if card.has("requires"): check(targets.get(card.requires, false), "Reachable on the authored course: " + id)
 var empty := ActGeometry.new()
 empty.gameplay_objects = [{"type":"spinner", "properties":{"tick_score":0, "completion_enabled":false}}, {"type":"slingshot"}, {"type":"drop_target_bank"}]
 var limited := Buddies.Course.targets([empty], true, "fly", false, 3)
 check(limited.drop_bank and limited.switch_bank and not limited.has("switch"), "A drop bank is not a floor switch")
 for key in ["switch","challenge","later_bumper","impact","spring","rail","spinner_tick","spinner_goal","last_ball_bumper","three_racks"]:
  check(not limited.get(key, false), "Unavailable on this course: " + key)
 var offered := {}
 for seed_value in 1024:
  var probe := Buddies.new()
  probe.run_seed = seed_value
  var cards := probe.offers(targets)
  check(cards.size() == 3 and cards == probe.offers(limited), "Draft stays fixed even if queried again")
  for card in cards:
   offered[card.id] = true
   check(not cards.any(func(other): return other.id == Buddies.Catalog.ALTERNATIVES.get(card.id, "")), "Equivalent offers never share one hand")
 for id: String in Buddies.CATALOG:
  if id not in ["dreamcast", "lock_on_cartridge"]: check(offered.has(id), "Draft can offer " + id)
 equip([])
 check(not build.choose("lock_on_cartridge") and not build.choose("dreamcast"), "No copies or amplifiers without a source")
 equip(["hero_chaos", "dark_chaos", "rc_tornado"])
 check(not build.can_acquire("chao") and not build.can_acquire("dooms_eye") and build.can_acquire("shahra"), "Only equivalent rewards exclude one another")
 # One owned specialist has no targets left. Only the second rate can be previewed or bound.
 var seen := {}
 for seed_value in 512:
  var probe := Buddies.new()
  probe.run_seed = seed_value
  probe.choose("orbot")
  probe.choose("omochao")
  var cards := probe.offers({"switch": true})
  for card in cards:
   if seen.has(card.id): continue
   if card.id == "dreamcast":
    var example := probe.score_example(card.id)
    check(example.kind == "switch" and example.after == 119, "Amplifier preview uses a reachable bonus")
   elif card.id == "lock_on_cartridge":
    check(card.options.keys() == ["omochao"] and not probe.choose(card.id, "orbot"), "Cannot copy a rate with no remaining target")
    check(probe.choose(card.id, "omochao") and probe.copied_id == "omochao", "Draft commits the selected bonus")
    check(probe.draft_history.back().pick.selection == "omochao", "The report keeps the actual copy source")
   elif card.id == "death_egg":
    check(card.options.size() == 4 and not probe.choose(card.id, "other"), "Only four categories can be chosen")
    check(probe.choose(card.id, "gimmick") and probe.chosen_category == "gimmick", "Draft commits the selected category")
    check(probe.draft_history.back().pick.selection == "gimmick", "The report keeps the chosen category")
   else: continue
   seen[card.id] = true
   break
  if seen.size() == 3: break
 check(seen.size() == 3, "All three combination cards occur in seeded drafts")
 _next_act_drafts(docs)
 _timing()
 _copy_restrictions()

func _timing() -> void:
 var first := ActGeometry.new()
 first.gameplay_objects = [{"type":"round_bumper"}]
 var middle := ActGeometry.new()
 middle.gameplay_objects = [{"type":"spring"}]
 var last := ActGeometry.new()
 last.gameplay_objects = [{"type":"spinner", "properties":{"tick_score":5, "completion_enabled":false}}]
 var course := [first, middle, last]
 var finite := Buddies.Course.targets(course, false, "speed", false, 3)
 var build := Buddies.new()
 build.choose("orbot")
 build.choose("knuckles_omochao")
 build.draft_cards(finite)
 check(build.offer_timing("knuckles_omochao") == "Next Act" and build.offer_timing("orange_wisp") == "In 2 Acts" and build.offer_timing("orbot") == "In 3 Acts", "Timing uses play order, including repeated later checks")
 check(build.offer_timing("lock_on_cartridge", "knuckles_omochao") == "Next Act" and build.offer_timing("lock_on_cartridge", "orbot") == "In 3 Acts", "Timing follows the selected copy source")
 check(build.offer_timing("death_egg", "bumper") == "Next Act" and build.offer_timing("death_egg", "gimmick") == "In 3 Acts" and build.offer_timing("death_egg", "enemy") == "No match on course", "Death Egg distinguishes the selected bonus from a penalty")
 check(build.offer_timing("hero_chao") == "Builds over time" and build.offer_timing("hero_koco") == "Builds over time", "Delayed rewards do not promise an immediate payout")
 var infinite := Buddies.new()
 infinite.draft_cards(Buddies.Course.targets([last, first, middle], false, "speed", true, 3, first, [first, middle]))
 check(infinite.offer_timing("orange_wisp") == "In 2 Acts" and infinite.offer_timing("orbot") == "Later in rotation", "Only the planned Endless prefix can promise a date")
 var before := infinite.draft_cards()
 infinite.offer_timing("orbot")
 check(infinite.draft_cards() == before and not infinite.can_acquire("unknown"), "Inspecting timing cannot redraw a hand")

func _next_act_drafts(docs: Array) -> void:
 # One Bumper, no Rings or mechanisms. Fly has no impact Special. A different
 # table at the front of the Endless library must not decide the next pick.
 var bare := ActGeometry.new()
 bare.gameplay_objects = [{"type":"round_bumper"}]
 var pool := docs + [bare]
 var targets := Buddies.Course.targets(pool, true, "fly", true, 3, bare)
 var finite := Buddies.Course.targets([bare] + docs, true, "fly", false, 3)
 check(targets.next_act == finite.next_act and targets.next_act.bumper and not targets.next_act.completion, "Match the pending Endless table or the first remaining finite table")
 check(targets.completion and targets.enemy and targets.ring and targets.rail, "The remaining course still supports future specialists")
 var legal_now := ["sonic_omochao", "tails_omochao", "knuckles_omochao", "chao", "hero_chaos", "dark_chaos", "death_egg", "shahra", "master_king_koco"]
 var stock := ["chip", "rc_tornado", "hero_chao", "jade_wisp", "orca", "dooms_eye"]
 var helps := func(card): return card.id in legal_now
 var original := targets.duplicate()
 original.erase("next_act")
 var repairs := 0
 var surprises := {}
 for seed_value in 96:
  var raw := Buddies.new()
  var probe := Buddies.new()
  raw.run_seed = seed_value
  probe.run_seed = seed_value
  var before := raw.draft_cards(original)
  var cards := probe.draft_cards(targets)
  check(cards.size() == 3 and cards.any(helps), "Every Practice hand covers the next table")
  check(not cards.any(func(card): return card.id in stock), "No stock-dependent offers in Practice")
  var changed := 0
  for i in cards.size():
   if cards[i].id != before[i].id: changed += 1
   if not helps.call(cards[i]): surprises[cards[i].id] = true
   check(cards.filter(func(other): return other.id == cards[i].id or other.id == Buddies.Catalog.ALTERNATIVES.get(cards[i].id, "")).size() == 1, "Correction preserves uniqueness and exclusions")
  check(changed == (0 if before.any(helps) else 1), "Only hands without a match change, by exactly one card")
  if changed: repairs += 1
  raw = Buddies.new()
  raw.run_seed = seed_value
  check(cards == raw.draft_cards(targets) and cards == probe.draft_cards(original), "Next-Act correction is seeded and cached")
  var full := Buddies.new()
  for id in ["rc_ufo", "flicky", "orbot", "dark_chao", "knuckles_omochao", "shahra"]: full.choose(id)
  full.run_seed = seed_value
  var mixed := full.draft_cards(targets)
  check(full.offers().any(func(card): return card.id == "knuckles_omochao") and mixed.back().needs_slot, "Prefer a matching upgrade while keeping an optional replacement")
  full = Buddies.new()
  for id in ["rc_ufo", "flicky", "hero_koco", "pink_wisp", "ricky", "shahra"]: full.choose(id)
  full.run_seed = seed_value
  var hand := full.draft_cards(targets)
  var match_index := hand.find_custom(func(card): return card.needs_slot and card.id in legal_now)
  var replacement: String = hand[match_index].id
  check(hand.size() == 3 and match_index >= 0 and not full.choose(replacement), "When upgrades have no immediate use, guarantee a useful replacement")
  var ids := func(card): return card.id
  check(full.remove("ricky") and full.draft_cards().map(ids) == hand.map(ids) and full.choose(replacement) and full.persistent_slots() == 5, "Release one slot and take the same replacement without a reroll")
 check(repairs > 0 and surprises.has("wizard_chao") and surprises.has("flicky") and surprises.has("hero_koco"), "Keep future specialists, Ring rewards and growth cards in the mix")

func _copy_restrictions() -> void:
 for costly in ["dooms_eye", "dark_chaos"]:
  equip([costly, costly])
  check(build.copy_targets().is_empty() and not build.can_acquire("lock_on_cartridge") and not build.choose("lock_on_cartridge", costly), "A Ball cost cannot be detached from " + costly)
  check(build.can_acquire("dreamcast") and build.score_example("dreamcast").after > build.score_example("dreamcast").before, "Dreamcast can still amplify an equipped rate with a Ball cost")
  check(build.choose("chao") and not build.choose("lock_on_cartridge", costly) and build.score_example("lock_on_cartridge", costly).is_empty(), "A safe second source cannot unlock a forbidden selection or preview")
  check(build.choose("lock_on_cartridge", "chao") and build.remove(costly) and build.begin_act(3, false, 0) == 3 and build.modifiers().lock_on_cartridge.percent == 0.03, "Only the chosen safe rate survives removal")
 var seen := false
 var targets := {"challenge":true, "switch":true, "spinner_tick":true, "next_act":{"challenge":true, "switch":true}}
 for seed_value in 96:
  var probe := Buddies.new()
  for id in ["dooms_eye", "orbot", "omochao"]: probe.choose(id)
  probe.run_seed = seed_value
  var hand := probe.draft_cards(targets)
  if hand.any(func(card): return card.id == "lock_on_cartridge"):
   var copy: Dictionary = hand.filter(func(card): return card.id == "lock_on_cartridge").front()
   check(copy.options.keys() == ["omochao", "orbot"] and not probe.choose(copy.id, "dooms_eye"), "Default to the matching source and keep future options without the costly rate")
   check(probe.remove("orbot") and probe.remove("omochao") and not probe.draft_cards().any(func(card): return card.id == "lock_on_cartridge"), "A paid source alone cannot keep a stale copy option alive")
   seen = true
   break
 check(seen, "Test a real seeded copy selector with a paid source")

func _specialists() -> void:
 for row: Array in [["froggy","lane",20], ["omochao","switch",15], ["chao","ring",3], ["dooms_eye","ring",10],
   ["cheese","ring_rack",20], ["yellow_wisp","loop",25], ["pecky","spinner_goal",20], ["koco","lane_set",25],
   ["blue_wisp","switch_bank",25], ["egg_golem","switch_bank",25], ["egg_carrier","score_chute",20]]:
  equip([row[0]])
  source_type = "drop_target_bank" if row[0] == "blue_wisp" else "switch_target"
  check(scoring.award_mechanic(row[1], "feature", 100) == 100 + row[2], "Catalog rate for " + row[0])
  check(build.choose(row[0]), "Upgrade " + row[0])
  scoring.award_bonuses = build.modifiers()
  scoring.reset("Upgrade")
  check(scoring.award_mechanic(row[1], "feature", 100) == 100 + 2 * row[2], "Upgrade replaces rate for " + row[0])
 equip(["orbot","pecky"])
 check(scoring.award_spinner(5) == 6 and scoring.last_award.buddy_bonuses == {"orbot":1}, "Orbot rewards half-turns after rounding")
 check(scoring.award_mechanic(&"spinner_goal", "spin", 300) == 360 and scoring.last_award.buddy_bonuses == {"pecky":60}, "Pecky only rewards the goal")
 equip(["omochao","cubot","blue_wisp","egg_golem"])
 check(scoring.award_mechanic(&"switch", "bank/target_0", 25) == 25, "Drop targets do not qualify for either switch specialist")
 source_type = "wall_switch"
 for id in ["a","b","a","c"]: check(scoring.award_mechanic(&"wall_switch", id, 100) == 115, "A repeated switch cannot advance Cubot")
 check(scoring.award_mechanic(&"switch", "d", 100) == 195, "Fourth distinct switch adds 80")
 check(scoring.award_mechanic(&"switch_bank", "bank", 100) == 125, "Ordinary switch bank gets Egg Golem only")
 source_type = "drop_target_bank"
 check(scoring.award_mechanic(&"switch_bank", "drop", 100) == 150, "Drop bank also gets Blue Wisp")

func _combinations() -> void:
 equip(["knuckles_omochao","orbot"])
 check(not build.choose("lock_on_cartridge", "chip") and build.choose("lock_on_cartridge", "knuckles_omochao"), "Copy only owned fixed rates")
 check(build.choose("dreamcast") and build.choose("death_egg", "enemy"), "Amplifier and signed award can coexist")
 check(build.choose("knuckles_omochao"), "Original card can still upgrade")
 scoring.award_bonuses = build.modifiers()
 scoring.team = preload("res://data/teams/sonic.tres")
 check(scoring._award("bumper", 100, 1, 0, true) == 183, "100 + 5 Team + 50 + 13 Dreamcast + 25 snapshot − 10 penalty")
 check(scoring.last_award.buddy_bonuses == {"knuckles_omochao":50, "dreamcast":13, "lock_on_cartridge":25, "death_egg":-10}, "Dreamcast gets the pre-rounding delta and cannot amplify Lock-On")
 check(scoring._award("enemy", 100, 1, 0, false) == 140, "Selected category adds 35%")
 check(scoring._award("future", 100, 1, 0, false) == 105, "Unknown categories are neutral")
 check(scoring._award("lane", 1, 1, 0, false) == 1 and scoring._award("lane", 0, 1, 0, false) == 0, "Penalty preserves positive floors and zero awards")
 check(build.state().copied_level == 1 and build.state().chosen_category == "enemy", "Run snapshot records choices")
 equip(["omochao"])
 check(build.score_example("lock_on_cartridge", "omochao").after == 130 and build.score_example("dreamcast").after == 119, "Preview shows exact copy and pre-rounded amplifier")
 check(build.choose("lock_on_cartridge", "omochao"), "Copy conditional source")
 scoring.award_bonuses = build.modifiers()
 check(scoring.award_mechanic(&"switch", "drop", 100) == 100, "A copied switch rate keeps the source restriction")

func _event_awards() -> void:
 equip(["mini_mother_wisp","ricky","tornado_2","mini_ark","tornado"])
 build.rail_completed(scoring)
 scoring.award_mechanic(&"enemy", "e1", 200)
 check(scoring.last_award.buddy_bonuses == {"tornado":100}, "First builder after the rail pays once")
 for i in 3: scoring.award_ring(str(i))
 check(scoring.last_award.buddy_bonuses == {"ricky":90} and charges.mini_mother_wisp == 10, "Only the last real Ring of the first link qualifies")
 scoring.award_mechanic(&"enemy", "e2", 200)
 for i in 3: scoring.award_ring(str(i))
 check(charges == {"mini_mother_wisp":10.0, "tornado_2":15.0} and scoring.last_award.buddy_bonuses.is_empty(), "Second link reaches ×4 without a second link reward")
 check(scoring.award_homing(&"enemy","cash",200) == 1500, "Mini ARK uses the pre-hit tier paid by Target Boost")
 check(scoring.multiplier == 4, "A Target Boost defeat preserves the combo")
 check(scoring.award_homing(&"enemy","again",200) == 1200, "The second ×4 defeat cannot pay Mini ARK")
 build.begin_act(3, false, 1)
 scoring.reset("Act changed")
 build.rail_completed(scoring)
 build.ball_lost(true,false)
 check(scoring.award_mechanic(&"enemy", "e3", 200) == 200, "Drain clears pending Tornado")
 for ability in ["homing", "table_smash"]:
  equip(["tornado", "caliburn"])
  build.rail_completed(scoring)
  if ability == "homing": scoring.award_homing(&"enemy", "target", 200)
  else: scoring.award_area("enemy", "table_smash", 1, null, "target", 200)
  check(scoring.last_award.buddy_bonuses == {"tornado":100, "caliburn":150}, "Special defeat is one builder and one impact: " + ability)
  check(scoring.award_mechanic(&"enemy", "target", 200) == 400, "A respawn builds again without repeating first-hit bonuses")
 equip(["caliburn","clucky","orca"])
 var bumpers := [Node.new(), Node.new(), Node.new()]
 check(scoring.award_bumper(bumpers[0]) == 100, "No Orca before the final Ball")
 last_ball = true
 check(scoring.award_bumper(bumpers[0]) == 100, "Used bumper cannot earn Orca")
 check(scoring.award_bumper(bumpers[1]) == 250, "Fresh last-Ball bumper earns 25%")
 check(scoring.award_area("bumper","table_smash",1,bumpers[2]) == 300, "First Special hit plus third distinct bumper, no Orca")
 check(scoring.award_area("bumper","table_smash",1,bumpers[2]) == 100, "Area repetitions do not pay twice")
 build.begin_act(3, false, 1)
 scoring.reset("Next Act")
 check(scoring.award_homing(&"bumper","first",100) == 650, "Next Act resets Caliburn")
 for node in bumpers: node.free()
 equip(["orange_wisp","pink_wisp"])
 build.spring_used()
 build.spring_used()
 check(charges.orange_wisp == 12 and build.run_counters["charge:orange_wisp"] == 12, "One Spring charge receipt per Act")
 scoring.award_mechanic(&"enemy","e",200)
 build.rail_completed(scoring)
 build.rail_completed(scoring)
 check(scoring.remaining == 4.0 and scoring.multiplier == 1, "One rail second and no extra tier")

func _progression() -> void:
 equip(["master_king_koco","hero_koco","picky","flicky"])
 check(scoring._award("bumper", 100, 1, 0, true) == 110, "Master King Koco starts at 10%")
 for i in 8:
  build.cleared_act(true,true,true)
  build.begin_act(3,false,0)
 for i in 12: build.special_used()
 for id in ["a","b","a"]: build.rack_cleared(id)
 check(scoring._award("bumper", 100, 1, 0, true) == 135, "Bumper growth caps at 35% and duplicate racks do not count")
 build.rack_cleared("c")
 build.begin_act(3,false,2)
 check(scoring._award("ring", 100, 1, 0, false) == 122, "Ring growth caps at 20 and Picky persists at 2%")
 for i in 5: build.physical_ring_collected()
 check(build.run_counters.virtual_rings == 1 and build.cadence.flicky == 0, "Flicky counts every fifth physical claim only")
 check(build.remove("hero_koco") and build.remove("picky"), "Store earned progress before reacquisition")
 build.draft_cards({"ring":true, "three_racks":true, "next_act":{"bumper":true}, "later_acts":[{"ring":true}]})
 check(build.offer_timing("picky") == "Next Act" and build.offer_timing("hero_koco") == "In 2 Acts", "Reacquisition recognizes unlocked all-score and Ring bonuses")

func _clean_ball_and_growth() -> void:
 equip(["hero_chaos", "jade_wisp"])
 check(scoring._award("enemy", 100, 1, 0, false) == 106 and scoring._award("ring", 15, 1, 0, false) == 16, "Clean bonus applies to every category and rounds once")
 check(build.ball_lost(true, false) and scoring._award("enemy", 100, 1, 0, false) == 102, "A refunded drain still ends the clean rate")
 check(build.choose("hero_chaos") and build.choose("lock_on_cartridge", "hero_chaos") and build.choose("dreamcast"), "Upgrade, copy and amplify the fixed rate")
 scoring.award_bonuses = build.modifiers()
 build.begin_act(3, true, 1)
 check(scoring._award("enemy", 100, 1, 0, false) == 117 and scoring.last_award.buddy_bonuses == {"hero_chaos":12, "lock_on_cartridge":4, "dreamcast":1}, "A new Act resets Hero, without copying or amplifying its conditional bonus")
 build.ball_lost(false, true)
 check(scoring._award("enemy", 100, 1, 0, false) == 109 and scoring.last_award.buddy_bonuses.hero_chaos == 4, "A Practice retry leaves the upgraded fixed rate")
 equip(["master_king_koco"])
 for step in 6:
  check(scoring._award("bumper", 100, 1, 0, true) == 110 + 5 * step, "Exactly five percentage points per equipped clear")
  build.cleared_act(true, true, true)
  build.cleared_act(true, true, true)
  build.begin_act(3, false, 1)
 check(build.run_counters.master_king_koco == 5 and scoring._award("enemy", 100, 1, 0, false) == 100, "Growth stops at the cap and affects only Bumpers")
 equip([])
 for i in 4:
  build.cleared_act(true, true, true)
  build.begin_act(3, false, 1)
 check(build.score_example("master_king_koco").after == 110 and build.choose("master_king_koco"), "Late acquisition cannot count past clears")
 build.cleared_act(false, true, true)
 check(build.remove("master_king_koco"), "Remove Koco after an imperfect clear")
 build.begin_act(3, false, 2)
 build.cleared_act(true, true, true)
 check(build.score_example("master_king_koco").after == 115 and build.choose("master_king_koco"), "Reacquisition remembers only earned growth")
 build.cleared_act(true, true, true)
 check(scoring._award("bumper", 100, 1, 0, true) == 115, "Reacquiring after a clear cannot settle it twice")

func _wish_and_rings() -> void:
 equip(["shahra"])
 build.cleared_act(true, true, true)
 build.special_used()
 build.begin_act(3, false, 1)
 build.special_used()
 check(charges.is_empty() and not build.choose("shahra") and build.progress("shahra") == "Wish expired", "An unused wish expires on clear and never rearms")
 equip(["flicky", "rc_ufo"])
 for level in [1, 2]:
  if level == 2:
   check(build.choose("flicky") and build.choose("rc_ufo"), "Upgrade both Ring rewards")
   build.begin_act(3, false, 1)
  var points := 0
  for i in range(1, 21):
   var bonuses := {}
   build.physical_ring_collected(str(i), bonuses)
   check(bonuses.get("flicky", 0) == (25 * level if i % 5 == 0 else 0), "Flat payout on every fifth claim")
   points += Buddies.total(bonuses)
  build.cleared_act(true, true, true)
  check(points == 100 * level and build.act_counters["charge:rc_ufo"] == 20 * level, "Both rewards stack at Ring twenty")
  check(build.act_counters.virtual_rings == 9 * level and build.act_counters.physical_rings == 20 and build.ring_bank == 20 * level, "Virtual Rings never recurse or enter the bank")
 build.begin_act(3, true, 1)
 for i in 3: build.physical_ring_collected("repeat")
 check(build.remove("rc_ufo") and build.remove("flicky"), "Both cadences can be paused")
 build.physical_ring_collected("repeat")
 check(build.choose("rc_ufo") and build.choose("flicky"), "Reacquisition starts at level one")
 build.physical_ring_collected("repeat")
 var bonus := {}
 build.physical_ring_collected("repeat", bonus)
 build.cleared_act(false, false, false)
 check(bonus == {"flicky":25} and build.act_counters["charge:rc_ufo"] == 4 and build.ring_bank == 41, "Only equipped physical claims advance cadence, and repeated sources bank once")

func _new_buddies() -> void:
 var targets := ActGeometry.new()
 targets.gameplay_objects = [{"type":"round_bumper"}]
 var trail := ActGeometry.new()
 trail.ring_trails = [{"start": Vector2(100, 100), "end": Vector2(100, 300), "spacing": 100.0}]
 var split := Buddies.Course.targets([targets, trail], false, "speed", false, 3)
 check(split.bumper and split.ring and not split.has("ring_bumper") and not split.has("tier_two"), "Separate tables cannot supply a sequence or a second combo tier")
 targets.ring_trails = trail.ring_trails
 var together := Buddies.Course.targets([targets], false, "speed", false, 3)
 check(together.ring_bumper and together.tier_two and not together.has("ring_bumper_enemy"), "A Ring Link can reach ×2 but a trio still needs an enemy")
 var bumper := Node.new()
 equip(["chocola", "red_wisp", "game_gear", "dark_chao", "light_chaos_chao"])
 build.special_used()
 build.special_used()
 build.enemy_destroyed(&"buzz_bomber", "e1", &"contact")
 scoring.award_mechanic(&"enemy", "e1", 200)
 check(charges == {"red_wisp":6.0} and build.act_counters.virtual_rings == 1, "Enemy charge stacks with Dark Chao")
 scoring.award_bumper(bumper)
 check(scoring.last_award.buddy_bonuses.is_empty() and build.progress("light_chaos_chao") == "Need Ring", "A virtual Ring cannot prime Chocola or complete the trio")
 check(build.act_counters.powered_rings == 6, "Special charges stack without spending on a virtual Ring")
 scoring.award_ring("r1")
 check(scoring.last_award.buddy_bonuses == {"game_gear":50, "light_chaos_chao":200}, "A physical Ring can close a set and cash out one powered pickup")
 scoring.award_ring("r1")
 var snapshot: Dictionary = build.state()
 scoring.award_bumper(bumper)
 check(scoring.last_award.buddy_bonuses == {"chocola":30}, "Two physical Rings prime just one bumper")
 scoring.award_bumper(bumper)
 check(scoring.last_award.buddy_bonuses.is_empty(), "Repeated bumpers cannot spend a bonus twice")
 scoring.award_area("enemy", "table_smash", 1, null, "e2", 200)
 check(scoring.last_award.buddy_bonuses.light_chaos_chao == 200 and snapshot.act.trio == {"ring":true}, "A Special can finish the next set without mutating earlier snapshots")
 build.ball_lost(true, true)
 for i in 5: scoring.award_ring("r1")
 check(build.contributions.game_gear == 300 and not scoring.last_award.buddy_bonuses.has("game_gear"), "Each successful spend powers exactly three physical pickups across retries")
 check(build.choose("chocola") and build.choose("red_wisp"), "Both new Commons upgrade in a full loadout")
 build.enemy_destroyed(&"buzz_bomber", "e3", &"homing")
 scoring.award_homing(&"enemy", "e3", 200)
 scoring.award_area("bumper", "table_smash", 1, bumper)
 check(charges.red_wisp == 18.0 and scoring.last_award.buddy_bonuses == {"chocola":60, "light_chaos_chao":200}, "Upgraded Commons pay on Special hits, including bumper-last sets")
 build.special_used()
 scoring.award_ring("r1")
 for id in ["chocola", "game_gear", "light_chaos_chao"]:
  check(build.remove(id) and build.choose(id), "Reacquire " + id)
 scoring.award_bumper(bumper)
 check(scoring.last_award.buddy_bonuses.is_empty() and not build.act_counters.has("powered_rings") and build.progress("light_chaos_chao") == "Need Ring + Enemy", "Removal clears pending event bonuses")
 build.special_used()
 scoring.award_ring("r1")
 build.cleared_act(false, false, true)
 build.begin_act(3, false, 1)
 check(build.ring_bank == 1 and build.act_counters.is_empty(), "One physical source banks once and no unspent bonus crosses Acts")
 equip(["cyan_wisp", "pixel_chao", "ricky", "tornado_2"])
 scoring.award_bumper(bumper)
 for i in 3: scoring.award_ring(str(i))
 check(scoring.remaining == 4.0 and scoring.last_award.buddy_bonuses == {"ricky":90, "pixel_chao":40}, "An actual Ring Link extends a fresh window and can pay two bonuses")
 scoring.award_mechanic(&"enemy", "enemy", 100)
 check(scoring.remaining == 3.0 and scoring.last_award.buddy_bonuses.pixel_chao == 60, "A normal builder refreshes the normal window")
 for i in 3: scoring.award_ring(str(i))
 check(scoring.remaining == 4.0 and scoring.last_award.buddy_bonuses.pixel_chao == 80 and charges.tornado_2 == 15, "A second Ring Link reaches the cap and rewards both Buddies")
 scoring.award_mechanic(&"enemy", "again", 100)
 scoring.reset("Drain")
 build.ball_lost(true, false)
 scoring.award_bumper(bumper)
 scoring.award_mechanic(&"enemy", "again", 100)
 check(build.contributions.pixel_chao == 180 and build.run_counters.cyan_wisp == 2, "Cap refreshes and retries do not repay tiers")
 build.begin_act(3, false, 1)
 scoring.reset("Next Act")
 scoring.award_bumper(bumper)
 scoring.award_mechanic(&"enemy", "again", 100)
 check(build.act_contributions.pixel_chao == 40, "Combo tier rewards reset each Act")
 bumper.free()

func _slot_upgrades() -> void:
 equip(["chocola", "red_wisp", "cyan_wisp", "pixel_chao", "game_gear"])
 check(build.slot_capacity() == 5 and not build.can_acquire("froggy"), "A fresh loadout has five slots")
 check(build.choose("magic_lamp") and build.slot_capacity() == 6 and build.choose("froggy"), "Magic Lamp grants one net slot at capacity")
 check(build.choose("merlina") and build.slot_capacity() == 8 and build.choose("chip") and build.choose("ricky"), "Merlina adds two more usable slots")
 for id in ["merlina", "magic_lamp"]:
  check(not build.choose(id) and not build.remove(id) and not Buddies.Catalog.definition(id).consumable, "Slot unlock cannot upgrade, disappear or be farmed: " + id)
 build.begin_act(3, true, 1)
 check(build.persistent_slots() == 8 and not build.can_acquire("cubot") and build.state().slot_capacity == 8, "Eight-slot limit persists across Zones")
 check(build.remove("chip") and build.choose("cubot") and build.slot_capacity() == 8, "Replacement never changes earned capacity")
 var now := {"acts":1, "challenge":true, "bumper":true}
 var future := {"acts":2, "future_pick":true, "challenge":true, "ring":true, "bumper":true, "next_act":now}
 var fresh := Buddies.new()
 check(fresh.slot_capacity() == 5 and not fresh._matches("merlina", future), "Do not sell capacity that the remaining draft count cannot fill")
 var grants := {"magic_lamp":0, "merlina":0}
 for seed_value in 512:
  var maxed := Buddies.new()
  maxed.run_seed = seed_value
  for id in ["chip", "caliburn", "cubot", "ricky", "orca", "shahra", "rc_tornado"]: maxed.choose(id)
  for card in maxed.draft_cards(future):
   if grants.has(card.id): grants[card.id] += 1
 check(grants.magic_lamp > grants.merlina and grants.merlina > 0 and grants.magic_lamp < 256, "The two slot grants stay discoverable without forcing either one at capacity")
 for seed_value in 64:
  var probe := Buddies.new()
  probe.run_seed = seed_value
  for id in ["chip", "caliburn", "cubot", "yacker", "orca"]: probe.choose(id)
  check(probe._matches("merlina", future) and not probe._matches("magic_lamp", now), "Capacity needs another draft to be useful")
  probe.ring_bank = 90
  var previous := []
  for roll in 4:
   if roll: check(probe.reroll(), "Keep the sole eligible upgrade on paid draws")
   var hand := probe.draft_cards(future)
   var ids := hand.map(func(card): return card.id)
   check(hand.size() == 3 and ids.count("yacker") == 1 and hand.any(func(card): return card.id == "yacker" and card.level == 2 and not card.needs_slot), "A future-only upgrade survives one-shots and next-Act corrections")
   check(ids.any(func(id): return id not in previous) and ids.any(func(id): return probe._useful_next(id)), "A paid hand still changes and covers the next Act")
   previous = ids
  check(probe.choose("yacker") and probe.persistent_slots() == 5, "An upgrade at capacity never requires removal")
  check(not probe.draft_cards(now).any(func(card): return card.acquired), "No phantom upgrades for a maxed roster")

func _ball_economy() -> void:
 equip(["hero_chao","chip","jade_wisp"])
 check(build.choose("shahra") and build.choose("rc_tornado"), "Shahra and RC Fighter Jet can coexist")
 check(build.begin_act(3,false,0) == 4 and build.begin_act(3,false,0) == 3, "Only RC Fighter Jet adds a Ball")
 check(not build.ball_lost(true,true) and not build.ball_lost(false,false) and build.ball_lost(true,false), "Jade Wisp requires a pre-target Challenge loss")
 check(not build.ball_lost(true,false) and build.rescue() and not build.rescue(), "Jade refund and Chip rescue have independent uses")
 build.cleared_act(false,true,true)
 build.cleared_act(true,true,false)
 check(build.begin_act(3,false,0) == 3, "A drain or final Act cannot trigger Hero Chao")
 build.cleared_act(true,true,true)
 check(build.begin_act(3,false,1) == 4, "Clean Act earns one Ball")
 build.cleared_act(true,true,true)
 check(build.begin_act(3,false,1) == 3, "Hero Chao cannot repeat")
 for id: String in ["chip", "hero_chao", "jade_wisp"]:
  check(build.remove(id) and not build.can_acquire(id), "Removing a spent reward cannot reset " + id)
 equip(["dooms_eye"])
 check(build.begin_act(1,false,0) == 1 and build.begin_act(3,false,1) == 2, "Doom's Eye reduces Challenge stock with a floor")

func _removal() -> void:
 equip(["chip", "sonic_omochao", "tails_omochao", "yacker", "hero_chaos", "rc_tornado", "shahra"])
 for id: String in ["sonic_omochao", "tails_omochao", "yacker", "hero_chaos"]:
  check(build.choose(id), "Can upgrade a full roster")
 check(not build.remove("rc_tornado") and not build.remove("unknown"), "One-shots never take a slot")
 var locked: Array = build.draft_cards({"acts":1, "challenge":true, "ring":true})
 check(locked.size() == 3 and build.offers().is_empty() and not build.choose(locked[0].id), "At capacity, replacements stay visible but blocked")
 check(build.remove("yacker") and not build.remove("yacker") and build.persistent_slots() == 4, "One minus frees exactly one slot")
 check(not build.physics_modifier().multipliers.has("ring_magnet_radius") and build.state().removed.yacker == 2, "Physics clears and results keep the old level")
 var ids := func(card): return card.id
 check(build.offers().map(ids) == locked.map(ids) and not build.continue_without_pick(), "Same hand unlocks without a reroll")
 check(build.choose(locked[0].id) and build.persistent_slots() == 5, "Replacement fills the free slot")
 equip(["chip", "caliburn", "cubot", "orange_wisp", "orca", "shahra", "rc_tornado"])
 build.draft_cards({"acts":1, "challenge":true, "ring":true})
 check(build.continue_without_pick() and not build.continue_without_pick(), "Keep a full roster exactly once when no card fits")
 check(build.draft_history.size() == 1 and build.draft_history[0].outcome == "kept" and not build.draft_history[0].has("pick"), "Keeping a roster never records a phantom pick")
 equip(["chao", "chao"])
 check(build.choose("lock_on_cartridge", "chao") and build.remove("chao"), "Original score source can be removed")
 check(build.modifiers().has("lock_on_cartridge") and build.copied_level == 2, "The copy keeps its snapshot")
 check(build.remove("lock_on_cartridge") and build.copied_id.is_empty() and build.modifiers().is_empty(), "Removing the copy ends the bonus")
 check(build.choose("chao") and build.levels.chao == 1 and not build.state().removed.has("chao"), "Reacquisition starts at level one")
 check(build.choose("death_egg", "enemy") and build.remove("death_egg") and build.chosen_category.is_empty(), "Category cleared when Death Egg leaves")
 build.choose("tornado")
 build.rail_completed(scoring)
 check(build.state().rail_armed and build.remove("tornado") and not build.state().rail_armed, "Pending rail bonus ends when Tornado leaves")
