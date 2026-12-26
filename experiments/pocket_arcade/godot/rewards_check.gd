extends SceneTree
## Run with --headless --path experiments/pocket_arcade/godot --script res://rewards_check.gd.
## All run evidence is synthetic. No player profiles or telemetry archives are opened.

const Rewards := preload("res://rewards.gd")
const ROSTER := ["cheese", "cubot", "chip", "orange_wisp", "steampunk_chao"]
var failures := 0
var rewards: Rewards

func _init() -> void:
	quit(1)
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
	rewards = Rewards.new(catalog.cards)
	_check_runs()
	_check_packs()
	_check_lab()
	if failures == 0:
		print("PASS: native run import, HTML parity, simulated drafts, pack guarantees and 240 seeded deals")
		quit(0)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ids(items: Array) -> Array:
	return items.map(func(item): return item.id)

func _print_order(prints: Array) -> Array:
	return prints.map(func(c): return "%s/%s/%s/%s" % [c.id, c.finish, c.layout, c.family])

func _check_runs() -> void:
	var sample := {
		"telemetry_format_version": 6, "run_seed": 1234, "total_score": 88102,
		"character": "cream", "team": {"name": "Rose"}, "ended_at_local": "2026-12-03T12:33:19",
		"mode": "challenge", "won": true, "completed": true, "termination_reason": "completed",
		"run_configuration": {"zone_count": 7, "acts_per_zone": 3},
		"acts": [], "buddy_drafts": [],
		"buddies": {"cheese": {"level": 1, "score_contribution": 320},
			"cubot": {"level": 1, "score_contribution": 0, "removed": true}}
	}
	for i in 21:
		sample.acts.append({"run_act": i + 1, "zone": 1 + floori(i / 3.0), "act": 1 + i % 3, "cleared": true})
	for i in 20:
		var draft := {"after_act": i + 1, "outcome": "kept", "hands": [{"offers": [{"id": "chao"}]}]}
		if i <= 5 or i == 19:
			draft.outcome = "picked"
			draft.pick = {"id": ROSTER[i] if i < 5 else "cheese", "level": 2 if i == 5 else 1}
		sample.buddy_drafts.append(draft)
	var original := JSON.stringify(sample)
	var runs := rewards.parse(original)
	check(runs.size() == 1 and runs[0].eligible, "V6 Challenge should qualify: " + rewards.error)
	if runs.is_empty():
		return
	var run: Dictionary = runs[0]
	check(run.key == "challenge-cream-1234-20261203T123319" and run.zones == 7 and run.acts == 21, "Run key and Act indexing")
	check(run.team == "Rose" and run.runner == "Cream" and run.score == 88102, "Certificate fields")
	check(_ids(run.picks) == ROSTER, "Only confirmed picks including Pilot identities")
	check(run.picks[0].act == 1 and run.picks[0].level == 2 and run.picks[0].score == 320, "Recruited after Act 1, upgraded, then replaced")
	check(run.picks[1].removed and run.picks[1].score == 0 and run.picks[2].score == null, "Removed picks and unknown scores")
	# Expected deal from rewards.js, including surfaces and frame families.
	check(_print_order(rewards.pack({"run": run, "duplicate": true, "exceptional": true})) == [
		"orange_wisp/metallic/regular/wave", "cubot/holographic/regular/shift",
		"chip/holographic/regular/wave", "steampunk_chao/standard/regular/shift",
		"cheese/standard/regular/coast"], "Challenge print parity independent of sandbox overrides")
	var edited := sample.merged({"run_feel": "Revised feedback"}, true)
	check(rewards.parse({"runs": [sample, edited]})[1].key == run.key, "Feedback edits preserve the claim key")
	for changes in [{"mode": "practice"}, {"won": false}, {"completed": false}, {"buddy_drafts": null},
			{"run_configuration": {"endless": true}}, {"acts": sample.acts.slice(0, 20), "buddy_drafts": sample.buddy_drafts.slice(0, 19)},
			{"buddy_drafts": [{"outcome": "open", "hands": [{"offers": [{"id": "orbot"}]}]}]}]:
		var memories := rewards.parse(sample.merged(changes, true))
		check(memories.size() == 1, "Expected a memory: " + rewards.error)
		if memories.is_empty():
			continue
		var memory: Dictionary = memories[0]
		check(not memory.eligible and not memory.reason.is_empty(), "Keep a memory with the exclusion reason")
		check(rewards.pack({"run": memory}).is_empty() and not rewards.error.is_empty(), "Refuse ineligible claims")
	check(original == JSON.stringify(sample), "Import is read-only")
	for bad in [null, [], {}, "bad JSON", [sample, {}], sample.merged({"run_seed": "1234"}, true),
			sample.merged({"acts": [null]}, true), sample.merged({"buddy_drafts": [
				{"outcome": "picked", "after_act": 21, "pick": {"id": "cheese"}}]}, true)]:
		check(rewards.parse(bad).is_empty() and not rewards.error.is_empty(), "Reject invalid archives atomically")

func _check_packs() -> void:
	var subjects=["merlina","rc_helicopter","pirate_koco","sonic_omochao","birdie"]
	var expected=["lunar","shift","coast","circuit","wave"]
	for key in ["one","two","three"]:
		for print_copy in rewards.pack({"roster":subjects, "key":key}):
			check(print_copy.family==expected[subjects.find(print_copy.id)],"A new seed must preserve the Buddy's edition")
		var duplicates=rewards.pack({"key":key,"roster":subjects,"duplicate":true})
		check(duplicates.all(func(c):return c.id==duplicates[0].id and c.family==duplicates[0].family),"Duplicate prints keep the original edition")
	var guarantees := {0: 0, 7: 1, 10: 2, 14: 3, 20: 3, 30: 3}
	for zones in guarantees:
		check(rewards.milestone(zones + 2) == zones, "Keep highest milestone on a later loss")
		var floor_pack := rewards.pack({"key": "floor", "zones": zones, "upgrade": 0,
			"rainbowChance": 0, "fullChance": 0, "secretChance": 0})
		check(floor_pack.filter(func(c): return c.finish == "holographic").size() == guarantees[zones], "Hologram floor")
		for trial in 40:
			var pool := ROSTER.slice(0, 1 + trial % 5)
			var options := {"key": "trial-%d" % trial, "zones": zones, "roster": pool}
			var prints := rewards.pack(options)
			check(prints.size() == 5 and prints == rewards.pack(options), "Deterministic five-card deal")
			for id in pool:
				check(id in _ids(prints), "Exhaust distinct picks before repeating")
			for i in guarantees[zones]:
				check(prints[i].finish in ["holographic", "rainbow", "secret"], "Upgrade must respect floor")
			if zones >= 20:
				check(prints[3].layout == "full_art", "Independent Full Art slot")
			if zones >= 30:
				check(prints[4].finish == "rainbow", "Independent Rainbow slot")
	var forced := rewards.pack({"zones": 30, "finish": "metallic", "layout": "regular", "family": "lunar", "duplicate": true})
	check(forced.all(func(c): return c == forced[0] and c.layout == "regular" and c.finish == "metallic" and c.family == "lunar"), "Forced copies")
	check(rewards.pack({"exceptional": true}).all(func(c): return c.layout == "full_art" and c.finish in ["rainbow", "secret"]), "Exceptional pack")
	check(rewards.pack({"fullChance": 100, "rainbowChance": 100, "secretChance": 0}).all(func(c): return c.layout == "full_art" and c.finish == "rainbow"), "Independent odds")
	check(rewards.pack({"roster": ["unknown"]}).is_empty() and not rewards.error.is_empty(), "Empty pool refused")

func _check_lab() -> void:
	var natural := rewards.simulate({"key": "lab", "zones": 7, "runner": "Cream"})
	check(natural.seed == 1020088618 and natural.score == 68926 and natural.team == "Rose", "HTML simulation parity")
	check(_ids(natural.picks) == ["sonic_omochao", "dooms_eye", "dark_chaos", "tornado", "yacker",
		"dark_chao", "hero_chaos", "pixel_chao", "red_wisp"], "HTML weighted roster parity")
	check(natural.picks[4].act == 9 and natural.picks[4].level == 2 and natural.picks[4].score == 471, "Lab certificate parity")
	check(not natural.eligible and rewards.pack({"run": natural}).is_empty(), "Simulations cannot become Challenge claims")
	var controlled := rewards.simulate({"key": "lab", "zones": 7, "runner": "Metal Sonic", "roster": ROSTER})
	check(controlled.team == "Eggman" and controlled.picks.size() == 5, "Controlled Team and roster")
	for id in ROSTER:
		check(id in _ids(controlled.picks), "Every selected Buddy is available")
