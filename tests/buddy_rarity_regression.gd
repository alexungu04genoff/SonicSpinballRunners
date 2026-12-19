extends SceneTree
## Run with -- --simulate to include paired finite and Endless courses.
const Buddies = preload("res://scripts/prototype/buddies.gd")
const Plan = preload("res://scripts/prototype/run_plan.gd")
const Catalog = Buddies.Catalog
const TIERS := ["Common", "Rare", "Epic", "Legendary"]
# Distinct source counts from five scripted attempts per table in the effect review.
const INCOME = [[22,16,17,20,16,17,9,14,11,9],[9,13,16,15,17,15,5,11,8,10],[24,17,18,20,18,17,10,15,15,9],[20,16,17,14,19,17,11,11,11,7],[11,7,12,11,17,18,8,12,8,11]]
const TABLES = ["Kitefall Bend","Corkscrew Quay","Parallax Pier","Latchkey Rise","Ribbon Viaduct","Moonpool Orbit","Bell Tower Drop","Picket Pass","Windmill Weave","Switchyard Spiral"]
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
 check(counts == [10, 10, 18, 6], "Every Buddy has exactly one gameplay tier")
 check(Catalog.definition("flicky").source_rarity == "Rare" and Catalog.gameplay_rarity("flicky") == "Common", "A Common can retain Rare source metadata")
 check(Catalog.gameplay_rarity("rc_tornado") == "Rare", "Unlisted RC Fighter Jet keeps the game's Rare tier")
 var rng := RandomNumberGenerator.new()
 rng.seed = 9341
 var commons := 0
 for i in 10000:
  var id := Buddies._weighted_pick(["chao", "chip", "orbot", "shahra", "cubot"], rng)
  if id == "chao": commons += 1
 check(absf(commons / 10000.0 - 50.0 / 66.0) < 0.02, "Missing tiers redistribute proportionally without weighting by roster size")
 check(Buddies._weighted_pick(["mini_ark"], rng) == "mini_ark", "Last remaining entry is always reachable")
 var build := Buddies.new()
 for id in ["chao", "chao", "tails_omochao", "tails_omochao", "sonic_omochao", "sonic_omochao", "shahra"]:
  build.choose(id)
 var valid := build.draft_cards({"challenge":false})
 check(valid.size() == 3 and valid.all(func(card): return card.rarity != "Common"), "A course without eligible Commons still fills the hand")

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
 var columns := config.selected_act_paths.map(func(path): return TABLES.find(path.get_file().get_basename()))
 check(-1 not in columns, "Every selected table has a measured pickup pattern")
 var opening := [0, 0, 0, 0]
 var saved := [0, 0, 0, 0]
 var spent := [0, 0, 0, 0]
 var saw_gold := [0, 0]
 var purchases := 0
 var full := 0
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
  var route: Array = INCOME[seed_value % INCOME.size()]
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
    for i in route[columns[course[act].id]]: build.physical_ring_collected(str(i))
    build.cleared_act(false, true, not last)
    if last: continue
    var cards := build.draft_cards(targets)
    if act == 0 and policy == 0: _record(cards, opening)
    while true:
     _record(cards, saved if policy == 0 else spent)
     check(cards.any(func(card): return build._useful_next(card.id)), "A next-Act match survives weighted draws")
     if build.persistent_slots() == 5: full += 1
     if policy == 0 or build.ring_bank < build.reroll_cost(): break
     if not build.reroll():
      check(false, "An affordable fresh deal exists on this rotation")
      break
     purchases += 1
     cards = build.draft_cards()
    var available := build.offers()
    check(build.continue_without_pick() if available.is_empty() else build.choose(available[0].id), "Keep a full roster or take the first legal offer")
    check(build.persistent_slots() <= 5, "Capacity respected")
  if saved[3] > prior[0]: saw_gold[0] += 1
  if spent[3] > prior[1]: saw_gold[1] += 1
 print("COURSE | endless=", endless, " pairs=", seeds, " open=", opening, " save=", saved, " spend=", spent, " gold_runs=", saw_gold, " purchases=", purchases, " full=", full)
