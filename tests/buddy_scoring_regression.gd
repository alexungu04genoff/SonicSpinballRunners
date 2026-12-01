extends SceneTree
const Buddies = preload("res://scripts/prototype/buddies.gd")
var failures := 0
var checks := 0
var virtual_rings := 0

func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else: failures += 1; push_error("FAIL | " + label)

func _initialize() -> void:
 var build := Buddies.new()
 var same := Buddies.new()
 build.run_seed = 487
 same.run_seed = 487
 for draft in 8:
  var offers := build.offers()
  check(offers == same.offers() and offers == build.offers(), "Seeded draft %d is reproducible and cannot reroll on refresh" % draft)
  var ids: Array = offers.map(func(offer): return offer.id)
  var unique := {}
  for id: String in ids: unique[id] = true
  check(ids.size() <= 3 and ids.size() == unique.size(), "Draft has at most three distinct cards")
  if offers.is_empty(): break
  var selected: String = offers[0].id
  var replace_id: String = build.inventory()[0].id if offers[0].requires_replacement else ""
  check(build.choose(selected, replace_id) and same.choose(selected, replace_id), "Offered acquisition advances matching draft state")
 var fresh := Buddies.new()
 fresh.choose("hero_chaos")
 check(fresh.score_example("knuckles_omochao") == {"kind": "bumper", "before": 102, "after": 127}, "Draft example includes the current squad's score bonuses")
 fresh.choose("knuckles_omochao")
 check(fresh.score_example("knuckles_omochao").after == 152 and fresh.levels.knuckles_omochao == 1, "Upgrade example replaces the current level without applying the pick")
 check(fresh.score_example("wizard_chao").before == 102 and fresh.score_example("rc_tornado").is_empty(), "Draft examples respect award types and one-shot effects")
 fresh = Buddies.new()
 check(fresh.offers().size() == 3 and not fresh.choose("unknown"), "Fresh run offers exactly three valid entries")
 check(Buddies.CATALOG.size() == 11 and not Buddies.CATALOG.has("ring_scout"), "Only the eleven Adventure Buddies form the gameplay catalogue")
 for id: String in Buddies.CATALOG:
  var definition := Buddies.Catalog.definition(id)
  check(definition.source_game == "Sonic Runners Adventure" and load(definition.art_path) is Texture2D and not definition.source_art_url.is_empty(), "Local Adventure art and source metadata: " + id)
 build = Buddies.new()
 for id: String in ["hero_chaos", "dark_chaos", "knuckles_omochao"]: build.choose(id)
 var scoring := Scorecraft.new()
 scoring.config = ScorecraftConfig.new()
 var bumper := Node.new()
 scoring.award_bonuses = build.modifiers()
 scoring.chain = 2
 scoring.multiplier = 2
 check(scoring.award_bumper(bumper) == 405 and scoring.last_award.normal_total == 300, "300 normal + 6 Hero + 24 Dark + 75 Knuckles = 405")
 check(scoring.last_award.buddy_bonuses == {"hero_chaos": 6, "dark_chaos": 24, "knuckles_omochao": 75}, "Every percentage contribution is independently attributable")
 build.record_score(scoring.last_award)
 check(scoring.last_award.total == scoring.last_award.normal_total + Buddies.total(build.contributions), "Results reconcile normal and Buddy totals")
 check(scoring._award("switch_bank", 2000000, 1, 0, false) == 2200000, "Percentage rewards remain exact for large normal awards")
 check(build.choose("dark_chaos") and not build.choose("dark_chaos"), "Duplicate upgrades stop at max level")
 check(build.begin_act(3, false, 0) == 2 and build.begin_act(1, false, 1) == 1 and build.begin_act(3, true, 1) == 3, "Dark Chaos level two still costs only one starting Ball; minimum and Practice work")
 check(build.contributions.size() == 3 and build.act_contributions.is_empty(), "Act changes preserve run contributions and reset the Act ledger")
 build = Buddies.new()
 build.choose("wizard_chao")
 scoring.award_bonuses = build.modifiers()
 for kind: String in ["ring_rack", "switch_bank", "spinner_goal", "lane_set"]:
  check(scoring.award_mechanic(kind, "feature", 300) == 375, "Wizard applies only to typed completion: " + kind)
 scoring.reset("Ordinary award exclusions")
 for kind: String in ["spinner_tick", "switch", "gate", "ring", "enemy"]:
  scoring.reset("Independent ordinary event")
  check(scoring.award_mechanic(kind, "ordinary", 20) == 20, "Wizard excludes ordinary event: " + kind)
 check(scoring.award_mechanic(&"ring_rack", "silent", 0) == 0, "A zero-point source cannot manufacture a Buddy award")
 build.choose("dark_chao")
 build.virtual_rings_awarded.connect(func(amount, _id): virtual_rings += amount)
 scoring.award_bonuses = build.modifiers()
 scoring.reset("Enemy Buddy calculation")
 check(scoring.award_mechanic(&"enemy", "badnik", 200) == 250 and scoring.chain == 1 and scoring.remaining == 3.0, "Dark Chao applies after the normal 200-point enemy builder")
 build.enemy_destroyed(&"future_badnik", "enemy_id", &"ability")
 check(virtual_rings == 1, "Dark Chao reacts to generic enemy types and sources")
 build.choose("dark_chao")
 scoring.award_bonuses = build.modifiers()
 check(scoring.award_mechanic(&"enemy", "badnik2", 200) == 600, "Dark Chao level two adds 50% after the enemy reaches x2")
 build.enemy_destroyed(&"buzz_bomber", "enemy2", &"contact")
 check(virtual_rings == 3, "Dark Chao level two grants two virtual Rings")
 build.choose("rc_ufo")
 for i in 3: build.physical_ring_collected()
 build.begin_act(3, false, 1)
 build.physical_ring_collected()
 check(virtual_rings == 4 and build.cadence.rc_ufo == 0, "RC UFO carries physical progress across Acts; virtual awards cannot recurse")
 build.choose("rc_ufo")
 for i in 4: build.physical_ring_collected()
 check(virtual_rings == 6 and build.run_counters.physical_rings == 8, "RC UFO upgrade awards two virtual Rings per four real pickups")
 build = Buddies.new()
 for id: String in ["chip", "sonic_omochao", "tails_omochao", "yacker", "hero_chaos"]: build.choose(id)
 check(build.persistent_slots() == 5 and not build.choose("dark_chao") and build.choose("yacker"), "Five unique persistent slots: upgrades use no extra slot")
 check(build.choose("rc_tornado") and build.persistent_slots() == 5 and not build.choose("rc_tornado"), "RC Tornado is a one-shot acquisition with no slot or upgrade")
 check(build.begin_act(3, false, 0) == 4 and build.begin_act(3, false, 0) == 3, "RC Tornado adds exactly one Ball to the upcoming Act only")
 check(build.rescue() and not build.rescue(), "Chip rescues only once")
 build.begin_act(3, false, 1)
 check(not build.rescue() and build.summary().contains("rescue used"), "Chip stays consumed across Act and Zone boundaries")
 var tuning := PhysicsTuning.new()
 tuning.set_temporary("run_buddies", build.physics_modifier())
 check(is_equal_approx(tuning.effective.rolling_acceleration, tuning.base.rolling_acceleration * 1.10) and is_equal_approx(tuning.effective.gravity_scale, tuning.base.gravity_scale * 0.92) and is_equal_approx(tuning.effective.ring_magnet_radius, tuning.base.ring_magnet_radius * 1.50), "Speed, Float and Magnet use centralized PhysicsModifier resolution")
 build.choose("sonic_omochao")
 build.choose("tails_omochao")
 tuning.set_temporary("run_buddies", build.physics_modifier())
 check(is_equal_approx(tuning.effective.rolling_acceleration, tuning.base.rolling_acceleration * 1.20) and is_equal_approx(tuning.effective.max_downward_speed, tuning.base.max_downward_speed * 1.04 * 0.88), "Level two replaces the earlier physics contribution")
 tuning.clear_temporary("run_buddies")
 check(tuning.effective == tuning.base.as_values(), "Clearing the run modifier restores baseline physics")
 build.choose("hero_chaos")
 var full_offers := build.offers()
 check(full_offers.size() == 3 and full_offers.all(func(offer): return offer.requires_replacement), "Full maxed build still offers new persistent Buddies through replacement")
 var last := Buddies.new()
 for id: String in ["chip", "sonic_omochao", "tails_omochao", "yacker", "hero_chaos"]:
  last.choose(id)
  if id != "chip": last.choose(id)
 last.rarity_weights = {"rare": 1.0}
 var rare_ids := last.offers().map(func(offer): return offer.id)
 rare_ids.sort()
 check(rare_ids == ["rc_tornado", "wizard_chao"], "Fewer than three eligible entries shows every valid entry")
 inventory_regression()
 tuning.free()
 scoring.free()
 bumper.free()
 print("RESULT | Adventure Buddies | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func inventory_regression() -> void:
 var build := Buddies.new()
 var untouched := Buddies.new()
 check(build.inventory() == [{}, {}, {}, {}, {}], "Fresh run exposes five empty ordered slots")
 var selections := ["chip", "sonic_omochao", "hero_chaos", "rc_ufo", "dark_chao"]
 for id: String in selections: build.choose(id)
 var old_slots := build.inventory()
 check(old_slots.map(func(slot): return slot.id) == selections and build.persistent_slots() == 5, "Acquisition fills slots in order")
 build.rarity_weights = {"epic": 4.0}
 var seeded := RandomNumberGenerator.new()
 seeded.seed = 754
 seed(754)
 var offers := build.offers()
 check(offers.size() == 1 and offers[0].id == "dark_chaos" and offers[0].requires_replacement, "Tier weights filter offers even on a full build")
 check(randi() == seeded.randi(), "Drawing uses no global RNG state")
 check(build.swap_slots(0, 1) and build.slot_of("chip") == 1 and build.slot_of("sonic_omochao") == 0, "Equipment order and slot identity update on swap")
 check(build.offers() == offers and not build.swap_slots(0, 5), "Reorder never rerolls the open draft and rejects out-of-range slots")
 offers[0].id = "bogus"
 old_slots[0].id = "bogus"
 check(build.offers()[0].id == "dark_chaos" and build.slot_of("chip") == 1, "Offer and inventory snapshots cannot mutate authority")
 var index := build.draft_index
 check(not build.choose("dark_chaos") and not build.choose("hero_chaos", "chip") and build.draft_index == index, "Reject missing replacement target and unoffered acquisition without advancing")
 var preview := build.preview_pick("dark_chaos", "sonic_omochao")
 check(preview.slots[0].id == "dark_chaos" and build.slot_of("sonic_omochao") == 0, "Replacement preview leaves the existing slot in place until confirmation")
 var score := Scorecraft.new()
 score.config = ScorecraftConfig.new()
 score.team = load("res://data/teams/sonic.tres")
 score.award_bonuses = build.modifiers()
 var normal := score.award_mechanic(&"switch_bank", "fixture", 100)
 build.record_score(score.last_award)
 check(normal == 107 and build.contributions.hero_chaos == 2, "Team and Buddy both add independently to the same normal award")
 check(build.choose("dark_chaos", "sonic_omochao") and build.inventory() == preview.slots and build.draft_index == index + 1
  and build.physics_modifier().multipliers.is_empty(), "Confirm replaces in-place and discards outgoing physics")
 check(build.remove("hero_chaos") and not build.modifiers().has("hero_chaos") and build.contributions.hero_chaos == 2, "Removal ends future scoring and preserves historical attribution")
 check(build.rescue() and build.remove("chip") and build.choose("chip") and not build.rescue(), "Reacquiring Chip does not refresh its run-wide rescue")
 build.physical_ring_collected()
 check(build.remove("rc_ufo") and build.cadence.rc_ufo == 1, "Unequipping preserves run-local cadence")
 build.physical_ring_collected()
 check(build.cadence.rc_ufo == 1 and build.choose("rc_ufo") and build.cadence.rc_ufo == 1, "Unequipped cadence stays frozen until reacquisition")
 check(build.choose("rc_tornado") and build.next_act_balls == 1 and build.slot_of("rc_tornado") < 0, "Consumable use is queued outside the slots")
 check(build.begin_act(3, false, 1) == 3 and build.begin_act(3, false, 1) == 2 and not build.choose("rc_tornado"), "One-shot resolves once with equipped starting-stock effects")
 build.rarity_weights = {}
 check(build.offers().is_empty(), "Zero or absent weights can exhaust a draft")
 index = build.draft_index
 var slots := build.inventory()
 check(build.skip() and not build.skip() and build.inventory() == slots and build.draft_index == index + 1, "Skip closes exactly one draft without modifying slots")
 check(untouched.contributions.is_empty() and untouched.rescues_used.is_empty() and untouched.consumables().is_empty()
  and untouched.persistent_slots() == 0 and untouched.draft_index == 0, "Fresh run owns independent slots, rewards and ledgers")
 # Compare first picks over fixed seeds, with every tier still eligible.
 var epic_first := 0
 for test_seed in 64:
  var weighted := Buddies.new()
  weighted.run_seed = test_seed
  weighted.rarity_weights.epic = 100.0
  if weighted.offers()[0].prototype_rarity == "epic": epic_first += 1
 check(epic_first >= 48, "Positive rarity weights materially shift the first-pick distribution across fixed seeds")
 score.free()
