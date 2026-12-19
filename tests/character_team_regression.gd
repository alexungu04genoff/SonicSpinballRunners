extends SceneTree
## Deterministic Type/Team contracts, using real award, charge and telemetry code.
const Buddies = preload("res://scripts/prototype/buddies.gd")
const Telemetry = preload("res://scripts/prototype/run_telemetry.gd")
const TEAMS := {
 "sonic": preload("res://data/teams/sonic.tres"), "dark": preload("res://data/teams/dark.tres"),
 "rose": preload("res://data/teams/rose.tres"), "chaotix": preload("res://data/teams/chaotix.tres"),
 "eggman": preload("res://data/teams/eggman.tres"), "sol_future": preload("res://data/teams/sol_future.tres"),
 "ancients": preload("res://data/teams/ancients.tres"),
}
class ChargeHost extends Node:
 var tuning := PhysicsTuning.new()
 var special_meter := 0.0
 var character_id := ""
 var _target_awards := {}
var checks := 0
var failures := 0

func check(value: bool, label: String) -> void:
 checks += 1
 if not value: failures += 1; push_error("FAIL | " + label)

func _initialize() -> void:
 _roster()
 _score_passives()
 _combo()
 _charge()
 _telemetry()
 print("RESULT | Character Types and Teams | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func _roster() -> void:
 var expected := {"sonic": ["speed", "sonic"], "tails": ["fly", "sonic"], "knuckles": ["power", "sonic"],
  "shadow": ["speed", "dark"], "rouge": ["fly", "dark"], "amy": ["speed", "rose"],
  "cream": ["fly", "rose"], "big": ["power", "rose"], "sage": ["fly", "eggman"], "blaze": ["power", "sol_future"],
  "metal_sonic": ["speed", "eggman"], "emerl": ["speed", "ancients"], "chaos": ["power", "ancients"], "eggman": ["power", "eggman"],
  "omega": ["power", "dark"], "espio": ["speed", "chaotix"], "charmy": ["fly", "chaotix"], "vector": ["power", "chaotix"],
  "marine": ["speed", "sol_future"], "silver": ["fly", "sol_future"], "tikal": ["fly", "ancients"]}
 var representatives := {"speed": "sonic", "fly": "tails", "power": "knuckles"}
 var profiles := {"speed": PhysicsTuning.BALANCED, "fly": PhysicsTuning.TAILS, "power": PhysicsTuning.KNUCKLES}
 check(CharacterSpecials.CHARACTER_IDS.size() == expected.size() and CharacterSpecials.CHARACTERS.size() == expected.size(), "Roster contains all 21 playable characters")
 check(expected.has_all(CharacterSpecials.CHARACTER_IDS) and expected.keys().all(func(id): return id in CharacterSpecials.CHARACTER_IDS), "Editor and player offer the same 21 characters")
 var inspector := ""
 var game_script: Script = preload("res://scripts/game.gd")
 for property: Dictionary in game_script.get_script_property_list():
  if property.name == "character_id": inspector = property.hint_string
 check(inspector == ",".join(CharacterSpecials.CHARACTERS.keys()), "Inspector lists all runners in picker order")
 check(TEAMS.sol_future.id == "sol_future" and TEAMS.sol_future.display_name == "Sol", "Sol keeps its saved Team ID")
 check(CharacterSpecials.CHARACTERS.tails.type_action.label() == "Flight", "Flight appears once in runner descriptions")
 for id: String in expected:
  var definition: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
  var type: String = expected[id][0]
  var representative: CharacterDefinition = CharacterSpecials.CHARACTERS[representatives[type]]
  check(definition.character_type == type and definition.team == TEAMS[expected[id][1]], "Shared Type and Team identity: " + id)
  check(definition.type_action == representative.type_action and definition.profile == profiles[type], "Identical base physics and Special resource: " + id)
  check(definition.meter_capacity == representative.meter_capacity and definition.meter_cost == representative.meter_cost and definition.ring_charge == representative.ring_charge and definition.bumper_charge == representative.bumper_charge, "Identical Type charge contract: " + id)
  check(definition.selection_label.contains(definition.team.display_name) and definition.description.contains(definition.team.passive_description()), "Selection exposes Team affiliation and configurable passive: " + id)
 var custom: TeamDefinition = TEAMS.sonic.duplicate()
 custom.score_bonus_percent = 0.125
 check(custom.score_bonus("gimmick", 100) == 13 and custom.passive_description().contains("12.5%"), "Fractional balance tuning drives both calculation and UI")
 check(TEAMS.sonic.score_bonus_percent == 0.05, "Instance tuning does not mutate shared defaults")

func _score_passives() -> void:
 var scoring := Scorecraft.new()
 scoring.config = ScorecraftConfig.new()
 var bumper := Node.new()
 # Five score Teams: every known category plus an unknown future source.
 var rates := {"sonic": {"*": 0.05}, "dark": {"enemy": 0.15}, "rose": {"gimmick": 0.15},
  "chaotix": {"physical_ring": 0.30}, "ancients": {"bumper": 0.25}, "eggman": {}, "sol_future": {}}
 var kinds := {"ring": "physical_ring", "bumper": "bumper", "enemy": "enemy", "switch": "gimmick",
  "switch_bank": "gimmick", "spinner_tick": "gimmick", "spinner_goal": "gimmick", "lane": "gimmick",
  "lane_set": "gimmick", "ring_rack": "gimmick", "score_chute": "gimmick", "loop": "gimmick", "future_award": "other"}
 for id: String in TEAMS:
  scoring.team = TEAMS[id]
  for kind: String in kinds:
   var rate: float = rates[id].get("*", rates[id].get(kinds[kind], 0.0))
   var points := scoring._award(kind, 25, 1, 0, false)
   check(points == 25 + roundi(25 * rate) and scoring.last_award.category == kinds[kind], "%s category/rounding: %s" % [id, kind])
   check(scoring.last_award.normal_total == 25 and scoring.last_award.buddy_bonuses.is_empty(), "Team leaves normal and Buddy receipts intact")
 scoring.team = TEAMS.rose
 check(scoring.award_mechanic(&"wall_switch", "wall", 25) == 29 and scoring.last_award.category == "gimmick", "Wall Switch alias uses gimmick category")
 check(scoring.award_mechanic(&"spinner", "spin", 100) == 29 and scoring.last_award.normal_total == 25, "Spinner alias retains tick cap before passive")
 var build := Buddies.new()
 build.choose("hero_chaos")
 build.choose("knuckles_omochao")
 scoring.award_bonuses = build.modifiers()
 scoring.team = TEAMS.sonic
 scoring.reset("Stacking")
 scoring.chain = 2
 scoring.multiplier = 2
 check(scoring.award_bumper(bumper) == 396 and scoring.last_award.normal_total == 300, "300 normal + 15 Team + 6 Hero + 75 Knuckles; no compounding")
 check(scoring.last_award.team_bonus == 15 and scoring.last_award.buddy_bonuses == {"hero_chaos": 6, "knuckles_omochao": 75}, "Stacked contributions remain independently attributable")
 build.record_score(scoring.last_award)
 check(Buddies.total(build.contributions) == 81, "Buddy ledger excludes Team points")
 scoring.team = TEAMS.chaotix
 scoring.reset("Rounding")
 check(scoring.award_ring() == 20 and scoring.last_award.team_bonus == 5 and scoring.last_award.buddy_bonuses.is_empty(), "15-point Ring: Team 4.5 rounds up, Hero 0.3 rounds independently to zero")
 scoring.team = TEAMS.ancients
 check(scoring._award("bumper", 2, 1, 0, false) == 4, "Each 0.5 Team/Buddy contribution rounds up separately")
 var received: Array[Dictionary] = []
 scoring.score_awarded.connect(func(details): received.append(details))
 check(scoring._award("bumper", 0, 1, 0, false) == 0 and scoring._award("bumper", -10, 1, 0, false) == 0 and received.is_empty(), "Nonpositive awards emit no receipt and manufacture no passive points")
 scoring.award_bonuses = {}
 scoring.team = TEAMS.dark
 scoring.config.multiplier_cap = 4
 scoring.chain = 4
 scoring.multiplier = 4
 check(scoring.award_homing(&"enemy", "target", 200) == 1380 and scoring.last_award.normal_total == 1200 and scoring.last_award.team_bonus == 180 and scoring.chain == 4 and scoring.remaining == scoring.combo_window(), "Dark applies to the complete Target Boost award and the enemy refreshes the capped combo")
 scoring.team = TEAMS.ancients
 scoring.chain = 4
 scoring.multiplier = 4
 scoring.remaining = 0.75
 check(scoring.award_area("bumper", "table_smash", 1, bumper) == 125 and scoring.chain == 4 and scoring.remaining == 0.75, "Ancients boosts fixed Smash base without building or refreshing combo")
 scoring.team = TEAMS.chaotix
 check(scoring.award_area("ring", "table_smash", 1) == 20, "Smash claims a physical Ring, eligible for Chaotix")
 scoring.team = TEAMS.sonic
 scoring.enabled = false
 check(scoring.award_bumper(bumper) == 105 and scoring.last_award.normal_total == 100, "Combo-disabled mode retains permanent Team passive")
 scoring.award_bonuses = {"flat": {"kinds": ["*"], "points": 7}}
 check(scoring._award("switch_bank", 2000000, 1, 0, false) == 2100007, "Large awards and fixed Buddy points use the same normal award")
 for reason: String in ["Drain", "Checkpoint transfer", "Act advanced", "Run ended", "Character changed", "New run"]:
  scoring.reset(reason, true)
  check(scoring.team == TEAMS.sonic and scoring.last_award.is_empty() and scoring.chain == 0 and scoring.award_bonuses.has("flat"), "Combo reset clears transient state without altering passives: " + reason)
 scoring.free()
 bumper.free()

func _combo() -> void:
 var scoring := Scorecraft.new()
 scoring.config = ScorecraftConfig.new()
 scoring.config.multiplier_cap = 4
 scoring.config.tiered_decay = true
 scoring.team = TEAMS.sol_future
 var telemetry := Telemetry.new()
 telemetry.begin_act(0, null, "blaze")
 scoring.team_combo_window_assigned.connect(telemetry.record_team_combo_window)
 var bumper := Node.new()
 scoring.award_bumper(bumper)
 check(is_equal_approx(scoring.remaining, 3.6), "Sol applies 20% to initial builder window")
 scoring.remaining = 1.0
 scoring.award_bumper(bumper)
 check(scoring.remaining == 1.0 and telemetry.team_contributions.combo_windows == 1, "Repeated bumper cannot manufacture extra combo time")
 scoring.award_ring(); scoring.award_ring(); scoring.award_ring()
 check(is_equal_approx(scoring.remaining, 3.6) and scoring.multiplier == 2, "Ring Link uses extended window with unchanged eligibility")
 scoring.support_combo(&"spring", "spring")
 scoring.remaining = 0.5
 check(not scoring.support_combo(&"spring", "spring") and scoring.remaining == 0.5, "Duplicate extender remains ineligible")
 scoring.award_mechanic(&"switch_bank", "bank", 500)
 scoring.award_mechanic(&"lane_set", "lanes", 500)
 scoring._physics_process(3.6)
 check(scoring.multiplier == 3 and is_equal_approx(scoring.remaining, 3.6), "Tiered decay assigns extended window at next tier")
 check(telemetry.team_contributions.combo_windows == 6 and is_equal_approx(telemetry.team_contributions.combo_window_seconds, 3.6), "Combo telemetry counts assigned extra seconds, including decay, exactly once")
 scoring.traversal_event(&"elevated_rail", "rail", &"entered")
 scoring._physics_process(1.0)
 check(is_equal_approx(scoring.remaining, 3.6) and is_equal_approx(scoring.rail_protection_remaining, scoring.config.rail_protection_budget - 1.0), "Rail protection budget and combo freeze remain unchanged")
 scoring.reset("Act advanced", true)
 check(scoring.remaining == 0.0 and scoring.protected_rail.is_empty() and scoring.team == TEAMS.sol_future, "Act reset clears active combo and rail without dropping Team")
 scoring.team = TEAMS.sonic
 scoring.award_bumper(bumper)
 check(scoring.remaining == 3.0, "Changing Team removes Sol duration without residual stacking")
 scoring.free()
 bumper.free()

func _charge() -> void:
 var host := ChargeHost.new()
 var specials := CharacterSpecials.new()
 specials.game = host
 var telemetry := Telemetry.new()
 telemetry.begin_act(0, null, "sage")
 specials.team_charge_added.connect(telemetry.record_team_charge)
 var charged: Array[float] = []
 specials.meter_replenished.connect(func(amount): charged.append(amount))
 specials.select_character("sage")
 specials.charge(5)
 check(host.special_meter == 6.0 and charged == [6.0] and telemetry.team_contributions.special_charge == 1.0, "Eggman adds 20% charge; existing signal reports total actual gain once")
 var modifier := PhysicsModifier.new()
 modifier.multipliers.special_meter_charge_multiplier = 1.5
 host.tuning.set_temporary("test_charge", modifier)
 specials.charge(5)
 check(host.special_meter == 15.0 and telemetry.team_contributions.special_charge == 2.5, "Team scales resolved charge, preserving session/PhysicsModifier tuning")
 host.special_meter = 92.0
 specials.charge(5)
 check(host.special_meter == 100.0 and telemetry.team_contributions.special_charge == 3.0, "Capacity attributes only the retained 0.5 extra charge")
 specials.charge(5)
 check(charged.size() == 3 and telemetry.team_contributions.special_charge == 3.0, "Full meter emits no phantom recharge or Team gain")
 host.special_meter = 97.0
 specials.charge(5)
 check(telemetry.team_contributions.special_charge == 3.0 and charged.back() == 3.0, "Ordinary charge fills near-full meter before any Team attribution")
 for reason: String in ["Drain", "Checkpoint transfer", "Act advanced", "Run ended"]:
  specials.reset(false, reason)
  check(host.special_meter == 100.0 and specials.definition.team == TEAMS.eggman, "Transient Special reset retains meter and permanent Team: " + reason)
 specials.select_character("tails")
 check(host.special_meter == 0 and host.tuning.base == PhysicsTuning.TAILS and host.tuning._temporary.size() == 1, "Character change clears meter, shares Fly baseline and retains independent modifiers")
 specials.charge(5)
 check(host.special_meter == 7.5 and telemetry.team_contributions.special_charge == 3.0, "Switching out of Eggman removes charge bonus immediately")
 specials.select_character("sage")
 specials.charge(5)
 check(host.special_meter == 9.0, "Reselecting Eggman cannot accumulate duplicate bonuses")
 specials.reset(true, "New run")
 check(host.special_meter == 0.0, "Fresh run clears meter")
 specials.free()
 host.tuning.free()
 host.free()

func _telemetry() -> void:
 var telemetry := Telemetry.new()
 var scoring := Scorecraft.new()
 scoring.team = TEAMS.sonic
 scoring.award_bonuses = {"buddy": {"kinds": ["*"], "percent": 0.25}}
 telemetry.begin_act(10, null, "sonic")
 scoring.score_awarded.connect(telemetry.record_score)
 scoring._award("bumper", 100, 1, 0, false)
 telemetry.target_ready(12, 130, 25)
 scoring._award("enemy", 200, 1, 0, false)
 telemetry.target_ready(13, 390, 75)
 var row := {"zone": 1, "zone_act": 1, "act": 1, "title": "Team fixture", "source": "fixture", "cleared": true, "target": 100, "score": 390, "drains": 1, "buddy_contributions": {"buddy": 75}}
 var result := telemetry.finish_act(row, 15)
 check(result.normal_score == 300 and result.final_team_score == 15 and result.final_buddy_score == 75, "Act ledger reconciles normal + Team + Buddies")
 check(result.team_score_at_target == 5 and result.team_score_after_target == 10 and result.score_at_target == 130, "Target snapshots separate Team contribution and remain immutable")
 check(result.team.id == "sonic" and result.team_contributions.score_by_category == {"bumper": 5, "enemy": 10} and result.score_by_category.bumper == 100, "Team category attribution leaves normal category telemetry intact")
 telemetry.record_team_charge(2.5)
 telemetry.record_team_combo_window(0.6)
 telemetry.begin_act(20, null, "sonic")
 check(telemetry.team_contributions == Telemetry.empty_team_contributions() and telemetry.run_team_contributions.score == 15 and telemetry.run_team_contributions.special_charge == 2.5, "Act/Zone boundary resets only Act contributions")
 check(telemetry.team_at_target == null and result.team_contributions.score == 15, "New Act clears target snapshot without mutating archived Act data")
 var summary := {"won": true, "seed": 1, "practice": true, "character": "sonic", "score": 390, "normal_score": 300, "buddy_contributions": {"buddy": 75}, "buddies": {"buddy": 1}, "seconds": 5.0, "drains": 1, "acts": [{"telemetry": result}], "team": TEAMS.sonic.snapshot(), "team_contributions": telemetry.run_team_contributions}
 var exported: Dictionary = JSON.parse_string(JSON.stringify(Telemetry.export_run(summary)))
 check(exported.telemetry_format_version == 6 and exported.total_score == exported.normal_score + exported.team_score + exported.buddy_score and exported.team.score_bonus_percent == 0.05, "V6 JSON exports Team balance snapshot and reconciles run total")
 check(Telemetry.new().run_team_contributions == Telemetry.empty_team_contributions(), "Fresh run/replay starts with empty Team ledgers")
 scoring.free()
