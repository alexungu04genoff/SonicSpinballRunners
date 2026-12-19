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
  check(build.choose(selected) and same.choose(selected), "Offered acquisition advances matching draft state")
 var fresh := Buddies.new()
 fresh.choose("hero_chaos")
 check(fresh.score_example("knuckles_omochao") == {"kind": "bumper", "before": 102, "after": 127}, "Draft example includes the current squad's score bonuses")
 fresh.choose("knuckles_omochao")
 check(fresh.score_example("knuckles_omochao").after == 152 and fresh.levels.knuckles_omochao == 1, "Upgrade example replaces the current level without applying the pick")
 check(fresh.score_example("wizard_chao").before == 102 and fresh.score_example("rc_tornado").is_empty(), "Draft examples respect award types and one-shot effects")
 fresh = Buddies.new()
 check(fresh.offers().size() == 3 and not fresh.choose("unknown"), "Fresh run offers exactly three valid entries")
 var adventure := ["chip", "dark_chao", "dark_chaos", "hero_chaos", "knuckles_omochao", "rc_tornado", "rc_ufo", "sonic_omochao", "tails_omochao", "wizard_chao", "yacker"]
 check(Buddies.CATALOG.size() == 44 and Buddies.CATALOG.has_all(adventure) and not Buddies.CATALOG.has("ring_scout"), "All eleven Adventure Buddies and 33 additional distinct entries form the gameplay catalogue")
 var sources: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Buddies.Catalog.PORTRAITS + "sources.json"))
 var reference: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/buddy_candidates.json"))
 for entry in reference.candidates:
  check(Buddies.Catalog.RARITIES[entry.id] == entry.rumble_rarity, "Catalog rarity for " + entry.name)
 for id: String in Buddies.CATALOG:
  var definition := Buddies.Catalog.definition(id)
  check(definition.source_game == "Sonic Rumble Party" and load(definition.art_path) is Texture2D and definition.source_art_url.begins_with("https://static.wikia.nocookie.net/sonic/"), "Rumble Party artwork and source metadata: " + id)
  check(definition.art_path == "res://assets/ui/buddies/rumble_party/" + id + ".png" and not definition.has("emblem"), "Dedicated Rumble Party portrait for " + id)
  check(definition.name == sources[id].buddy and FileAccess.get_sha256(definition.art_path) == sources[id].sha256, "Portrait matches supplied name and checksum for " + id)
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
 check(build.offers().is_empty(), "Maxed persistent slots and consumed rewards leave no invalid offers")
 var last := Buddies.new()
 for id: String in ["chip", "sonic_omochao", "tails_omochao", "yacker", "hero_chaos"]:
  last.choose(id)
  if id != "chip": last.choose(id)
 var available := last.offers({"challenge": true})
 check(available.size() == 1 and available[0].id in ["rc_tornado", "shahra"], "A full build can take exactly one of the two equivalent Challenge one-shots")
 check(last.choose(available[0].id) and last.persistent_slots() == 5 and last.begin_act(3, false, 1) == 4, "One-shot fits without removing a Buddy")
 check(last.offers({"challenge": false}).is_empty(), "Practice offers no stock reward on a maxed build")
 tuning.free()
 scoring.free()
 bumper.free()
 print("RESULT | Buddy scoring | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
