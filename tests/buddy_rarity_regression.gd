extends SceneTree
## Run with -- --simulate to include paired finite and Endless courses.
const Buddies = preload("res://scripts/prototype/buddies.gd")
const Plan = preload("res://scripts/prototype/run_plan.gd")
const Catalog = Buddies.Catalog
const TIERS := ["Common", "Rare", "Epic", "Legendary"]
# Distinct physical sources from one scripted attempt per numbered board.
# See the Buddy playtest notes for the route, time limit and clear assumption.
const INCOME := {
 "Board 1": 17, "Board 2": 7, "Board 3": 10, "Board 4": 11, "Board 5": 20,
 "Board 6": 16, "Board 7": 7, "Board 8": 12, "Board 9": 14, "Board 10": 8,
 "Board 11": 10, "Board 12": 13, "Board 13": 7, "Board 14": 13, "Board 15": 14,
 "Board 16": 3, "Board 17": 6, "Board 18": 6, "Board 19": 6, "Board 20": 7,
 "Board 21": 9, "Board 22": 11, "Board 23": 10, "Board 24": 6, "Board 25": 10,
 "Board 26": 11, "Board 27": 8, "Board 28": 9, "Board 29": 13, "Board 30": 14,
}
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  if failures < 10: push_error("FAIL | " + label)

func _initialize() -> void:
 _catalog_and_shortages()
 var large := "--simulate" in OS.get_cmdline_user_args()
 _sample_draws(10000 if large else 2000)
 if large:
  _courses(false, 1000)
  _courses(true, 1000)
 print("RESULT | Buddy rarity | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func _catalog_and_shortages() -> void:
 var counts := [0, 0, 0, 0]
 for id: String in Buddies.CATALOG:
  var card := Catalog.definition(id)
  check(card.rarity in TIERS and card.rarity == Catalog.gameplay_rarity(id), "Gameplay tier for " + id)
  check(card.source_rarity == ("" if id == "rc_tornado" else Catalog.SOURCE_RARITIES[id]), "Provenance for " + id)
  counts[TIERS.find(card.rarity)] += 1
 check(counts == [26, 16, 8, 2], "The 52 Buddies fill the intended gameplay tiers")
 for i in TIERS.size():
  var quota := Buddies.CATALOG.size() * float(Catalog.DRAW_WEIGHTS[TIERS[i]]) / 100.0
  check(counts[i] == roundi(quota), "Roster share rounds to the slot target for " + TIERS[i])
 var additions := {"chocola": "Rare", "red_wisp": "Rare", "cyan_wisp": "Rare", "pixel_chao": "Rare",
  "game_gear": "Epic", "light_chaos_chao": "Legendary", "magic_lamp": "Rare", "merlina": "Legendary"}
 for id: String in additions:
  var tier: String = {"chocola":"Common", "red_wisp":"Common", "cyan_wisp":"Common", "pixel_chao":"Common",
   "game_gear":"Rare", "light_chaos_chao":"Epic"}.get(id, additions[id])
  check(Catalog.definition(id).source_rarity == additions[id] and Catalog.gameplay_rarity(id) == tier, "Rumble Party and gameplay tiers for " + id)
 check(Catalog.definition("flicky").source_rarity == "Rare" and Catalog.gameplay_rarity("flicky") == "Common", "A Common can retain Rare source metadata")
 check(Catalog.gameplay_rarity("rc_tornado") == "Rare", "Unlisted RC Fighter Jet keeps the game's Rare tier")
 var rng := RandomNumberGenerator.new()
 rng.seed = 9341
 var commons := 0
 for i in 10000:
  var id := Buddies._weighted_pick(["froggy", "chip", "death_egg", "dark_chaos", "light_chaos_chao"], rng)
  if id == "froggy": commons += 1
 check(absf(commons / 10000.0 - 50.0 / 66.0) < 0.02, "Missing tiers redistribute proportionally without weighting by roster size")
 check(Buddies._weighted_pick(["mini_ark"], rng) == "mini_ark", "Last remaining entry is always reachable")
 var build := Buddies.new()
 for id in ["chao", "chao", "tails_omochao", "tails_omochao", "sonic_omochao", "sonic_omochao", "shahra"]:
  build.choose(id)
 var valid := build.draft_cards({"challenge":false})
 check(valid.size() == 3 and valid.all(func(card): return card.rarity != "Common"), "A course without eligible Commons still fills the hand")
 var capped := Buddies.new()
 for id in ["master_king_koco", "merlina"]:
  check(Catalog.gameplay_rarity(id) == "Legendary" and capped.choose(id), "Can take the Legendary " + id)
 capped.ring_bank = capped.reroll_cost()
 for hand in 2:
  if hand: check(capped.reroll(), "An exhausted Legendary pool still allows a paid draw")
  var cards := capped.draft_cards()
  check(cards.size() == 3 and cards.all(func(card): return card.rarity != "Legendary"), "No reoffers after both Legendaries are owned")

func _record(cards: Array, counts: Array) -> void:
 var ids := cards.map(func(card): return card.id)
 check(ids.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "Three distinct cards")
 for card in cards:
  counts[TIERS.find(card.rarity)] += 1
  check(Catalog.ALTERNATIVES.get(card.id, "") not in ids, "No conflicting offers")

func _sample_draws(seeds: int) -> void:
 var first := [0, 0, 0, 0]
 var paid := [0, 0, 0, 0]
 for seed_value in seeds:
  var build := Buddies.new()
  build.run_seed = seed_value
  var cards := build.draft_cards()
  _record(cards, first)
  build.ring_bank = build.reroll_cost()
  check(build.reroll(), "A funded reroll has fresh eligible cards")
  _record(build.draft_cards(), paid)
 for counts in [first, paid]:
  for i in TIERS.size():
   var share: float = counts[i] / (3.0 * seeds)
   check(absf(share - Catalog.DRAW_WEIGHTS[TIERS[i]] / 100.0) < 0.02, "Full-pool slot weight for " + TIERS[i])
 print("SLOTS | seeds=", seeds, " free=", first, " paid=", paid)

func _courses(endless: bool, seeds: int) -> void:
 var config := Plan.Configuration.new(Plan.StreamPlan.ROTATION_PATHS)
 var docs := config.selected_act_paths.map(func(path): return Plan.Document.load_document(path).document)
 var names := config.selected_act_paths.map(func(path): return path.get_file().get_basename())
 check(INCOME.has_all(names) and names.size() == INCOME.size(), "Every selected board has a measured pickup count")
 if not INCOME.has_all(names): return
 var opening := [0, 0, 0, 0]
 var saved := [0, 0, 0, 0]
 var spent := [0, 0, 0, 0]
 var saw_gold := [0, 0]
 var no_gold_available := [0, 0]
 var legendary := Buddies.CATALOG.keys().filter(func(id): return Catalog.gameplay_rarity(id) == "Legendary")
 var purchases := 0
 var affordable := [0, 0]
 var full := 0
 var upgrade_hands := 0
 var expanded := 0
 var contexts := []
 if endless:
  for doc in docs:
   contexts.append(Buddies.Course.targets(docs, false, "speed", true, 3, doc))
 for seed_value in seeds:
  var course := []
  if endless:
   var planner := Plan.StreamPlan.new(seed_value, true)
   for zone in 4: course.append_array(planner.next_zone(docs, Plan.Configuration.Profile.theme_ids()))
  else:
   course = Plan.build(docs, seed_value, config)
  var tables := course.map(func(entry): return docs[entry.id])
  var builds := [Buddies.new(), Buddies.new()]
  for build in builds: build.run_seed = seed_value
  var prior := [saved[3], spent[3]]
  for act in course.size():
   var last := act == course.size() - 1
   var targets := {}
   if not last:
    targets = contexts[course[act + 1].id] if endless else Buddies.Course.targets(tables.slice(act + 1), false, "speed", false, 3)
   for policy in 2:
    var build: Buddies = builds[policy]
    build.begin_act(3, false, course[act].zone)
    for i in INCOME[names[course[act].id]]: build.physical_ring_collected(str(i))
    build.cleared_act(false, true, not last)
    if last: continue
    if policy == 0 and act < 2 and build.ring_bank >= build.reroll_cost(): affordable[act] += 1
    var cards := build.draft_cards(targets)
    if not legendary.any(func(id): return build._eligible(id) and build._matches(id, targets)):
     no_gold_available[policy] += 1
    if act == 0 and policy == 0: _record(cards, opening)
    while true:
     _record(cards, saved if policy == 0 else spent)
     check(cards.any(func(card): return build._useful_next(card.id)), "A next-Act match survives weighted draws")
     if build.slot_capacity() > Buddies.BASE_SLOTS: expanded += 1
     if build.persistent_slots() == build.slot_capacity():
      full += 1
      var eligible := build.levels.keys().any(func(id): return build._eligible(id) and build._matches(id, targets))
      if eligible:
       upgrade_hands += 1
       check(cards.any(func(card): return card.acquired and not card.needs_slot), "A full roster always sees an eligible upgrade")
     if policy == 0 or build.ring_bank < build.reroll_cost(): break
     if not build.reroll():
      check(false, "An affordable fresh deal exists on this rotation")
      break
     purchases += 1
     cards = build.draft_cards()
    var available := build.offers()
    check(build.continue_without_pick() if available.is_empty() else build.choose(available[0].id), "Keep a full roster or take the first legal offer")
    check(build.persistent_slots() <= build.slot_capacity() and build.slot_capacity() <= 8, "Capacity respected")
  if saved[3] > prior[0]: saw_gold[0] += 1
  if spent[3] > prior[1]: saw_gold[1] += 1
 print("COURSE | endless=", endless, " pairs=", seeds, " open=", opening, " save=", saved, " spend=", spent, " gold_runs=", saw_gold, " no_gold_available=", no_gold_available, " purchases=", purchases, " full=", full, " upgrades=", upgrade_hands, " expanded=", expanded, " affordable=", affordable)
