extends SceneTree
## Exercise settlement and paid draws without relying on presentation timing.
const Buddies = preload("res://scripts/prototype/buddies.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error("FAIL | " + label)

func _initialize() -> void:
 for practice in [false, true]:
  var run := Buddies.new()
  run.choose("flicky")
  run.choose("rc_ufo")
  run.choose("dark_chao")
  run.begin_act(3, practice, 0)
  for retry in 4:
   for i in 10: run.physical_ring_collected("trail:ring_%d" % i)
   run.enemy_destroyed(&"enemy", "foe", &"table_smash")
   run.ball_lost(true, practice)
  check(run.run_counters.physical_rings == 40 and run.run_counters.virtual_rings == 22, "Respawn and enemy rewards still work")
  check(run.state().ring_bank == 0 and not run.reroll(), "No deposit for partial Acts or retries")
  run.cleared_act(false, not practice, true)
  run.cleared_act(false, not practice, true)
  check(run.ring_bank == 10 and run.act_counters.rings_deposited == 10, "Each source banks once across all Balls and repeated clears")
  var hand := run.draft_cards()
  check(not run.reroll() and run.draft_cards() == hand and run.ring_bank == 10 and run.reroll_index == 0, "Insufficient funds leave the draw untouched")
  check(run.choose(hand[0].id), "Choose after a rejected purchase")
  check(run.draft_history.size() == 1 and run.draft_history[0].hands.size() == 1 and run.draft_history[0].pick.id == hand[0].id, "Rejected purchases, setup picks and refreshes leave no phantom events")
  run.begin_act(3, practice, 1)
  for i in 10: run.physical_ring_collected("trail:ring_%d" % i)
  run.cleared_act(true, not practice, false)
  check(run.ring_bank == 20 and run.run_counters.rings_deposited == 20 and not run.reroll(), "The same table in another Zone pays again, even on a final clear")
 var bare := ActGeometry.new()
 bare.gameplay_objects = [{"type":"round_bumper"}]
 var targets := Buddies.Course.targets([bare], true, "fly", false, 3)
 var useful := ["sonic_omochao", "tails_omochao", "chao", "hero_chaos", "dark_chaos", "death_egg", "knuckles_omochao", "shahra", "master_king_koco"]
 var impossible := ["chip", "rc_tornado", "hero_chao", "jade_wisp", "orca", "dooms_eye", "wizard_chao", "yacker", "dark_chao", "caliburn"]
 var seen := {}
 for seed_value in 40:
  var left := Buddies.new()
  var right := Buddies.new()
  for run in [left, right]:
   run.run_seed = seed_value
   run.begin_act(3, true, 0)
   for i in 140: run.physical_ring_collected(str(i))
   run.cleared_act(true, false, true)
   run.draft_cards(targets)
  var balance := 140
  for price in [20, 30, 40, 50]:
   var old := left.draft_cards().map(func(card): return card.id)
   check(left.has_reroll() and left.reroll_cost() == price and left.reroll() and right.reroll(), "Four repeatable paid draws")
   balance -= price
   var cards := left.draft_cards()
   check(left.ring_bank == balance and left.draft_index == 0 and cards == right.draft_cards(), "Exact cost and deterministic draw without advancing the Act")
   check(cards.size() == 3 and cards.any(func(card): return card.id in useful), "Paid hand has a next-Act option")
   check(not cards.any(func(card): return card.id in old or card.id in impossible), "Fresh cards respect mode and course")
   var ids := cards.map(func(card): return card.id)
   for id: String in ids:
    check(ids.count(id) == 1 and Buddies.Catalog.ALTERNATIVES.get(id, "") not in ids, "Unique, compatible reroll choices")
   seen[str(ids)] = true
  check(not left.reroll() and left.ring_bank == 0 and left.run_counters.rings_spent == 140 and left.run_counters.rerolls == 4, "No overdraft at exact spend")
  check(left.choose(left.offers()[0].id) and left.draft_index == 1 and left.reroll_cost() == 20 and not left.has_reroll(), "A pick ends the old hand and resets its price")
  var draft: Dictionary = left.draft_history.front()
  check(draft.after_act == 1 and draft.deposited == 140 and draft.outcome == "picked" and draft.hands.size() == 5, "A draft contains the opening hand and each successful purchase")
  check(draft.hands.map(func(hand): return hand.price) == [0,20,30,40,50] and draft.hands.map(func(hand): return hand.balance) == [140,120,90,50,0], "Every payment reconciles against the balance")
  check(draft.hands.all(func(hand): return hand.offers.size() == 3 and hand.offers.any(func(card): return card.useful_next)), "Recorded offers include the next-Act match")
  check(draft.hands.back().offers.any(func(card): return card.id == draft.pick.id and card.level == draft.pick.level and card.rarity == draft.pick.rarity), "Picked card is attributable to its paid hand")
  check(not left.state().has("buddy_drafts") and not left.state().has("draft_history"), "Per-Act state never duplicates prior draft history")
 check(seen.size() > 10, "Seeds still produce varied choices")
 print("RESULT | Ring Bank | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
