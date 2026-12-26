extends RefCounted
## Pocket Arcade reward rules. The caller supplies the catalogue and any run JSON.
## This object never opens a file or reads a pinball profile.

const FAMILIES := ["circuit", "coast", "shift", "lunar", "wave"]
const FINISHES := ["standard", "metallic", "holographic", "rainbow", "secret"]
const WEIGHTS := {"Common": 50, "Rare": 30, "Epic": 16, "Legendary": 4}
const TEAMS := {
	"Sonic": ["Sonic", "Tails", "Knuckles"], "Dark": ["Shadow", "Rouge", "Omega"],
	"Rose": ["Amy", "Cream", "Big"], "Chaotix": ["Espio", "Charmy", "Vector"],
	"Eggman": ["Metal Sonic", "Sage", "Eggman"], "Sol": ["Marine", "Silver", "Blaze"],
	"Ancients": ["Emerl", "Tikal", "Chaos 0"]
}

# Keep the 32-bit arithmetic and independent streams from Buddy Clash.
# Changing a foil setting must never change which five Buddies are dealt.
class Stream:
	var x := 2166136261

	func _init(key: String) -> void:
		for character in key:
			var code := character.unicode_at(0)
			if code > 0xffff:
				code = 0xd800 + ((code - 0x10000) >> 10)
			x = ((x ^ code) * 16777619) & 0xffffffff

	func roll() -> float:
		x = (x ^ (x << 13)) & 0xffffffff
		x ^= x >> 17
		x = (x ^ (x << 5)) & 0xffffffff
		return x / 4294967296.0

var error := ""
var _cards: Dictionary
var _ids: Array
var _runner_pattern := RegEx.create_from_string("^[a-zA-Z0-9_]{1,48}$")
var _time_pattern := RegEx.create_from_string("^\\d{4}-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\d$")

func _init(catalog: Dictionary) -> void:
	_cards = catalog
	_ids = catalog.keys()
	_ids.sort_custom(func(a, b): return _cards[a].number < _cards[b].number)

func milestone(zones: int) -> int:
	for mark in [30, 20, 14, 10, 7]:
		if zones >= mark:
			return mark
	return 0

func pack(options: Dictionary) -> Array:
	error = ""
	if options.get("run") != null:
		var run: Variant = options.run
		if not run is Dictionary or not run.get("eligible", false) or not run.get("picks") is Array:
			error = "This run does not qualify for a booster."
			return []
		# Challenge claims ignore every override from the simulation controls.
		var recruits := []
		for pick in run.picks:
			if pick is Dictionary:
				recruits.append(pick.get("id"))
		options = {"key": run.get("key", ""), "roster": recruits}
	var pool := []
	var roster: Variant = options.get("roster", _ids)
	if roster is Array or roster is PackedStringArray:
		for id in roster:
			if id is String and _cards.has(id) and id not in pool:
				pool.append(id)
	if pool.is_empty():
		error = "Select at least one Buddy in the catalogue."
		return []
	var key := str(options.get("key", "undefined"))
	var deal := Stream.new("pocket-deal-v1/" + key)
	var ink := Stream.new("pocket-print-v1/" + key)
	var tier := milestone(int(options.get("zones", 0)))
	var holos := 3 if tier >= 14 else 2 if tier >= 10 else 1 if tier >= 7 else 0
	var bag := []
	var prints := []
	for i in 5:
		if bag.is_empty():
			bag.assign(pool)
		var id: String = prints[0].id if i > 0 and options.get("duplicate", false) else bag.pop_at(int(deal.roll() * bag.size()))
		# Always draw all five rolls so unrelated layers stay fixed. Slots 1–3,
		# 4 and 5 reserve separate guarantees before manual Lab overrides.
		var extra := ink.roll() * 100 < float(options.get("upgrade", 18))
		var shiny := 2 if ink.roll() < 0.5 else 1
		var rainbow := ink.roll() * 100 < float(options.get("rainbowChance", 2))
		var secret := ink.roll() * 100 < float(options.get("secretChance", 0.5))
		var full := ink.roll() * 100 < float(options.get("fullChance", 5)) or (i == 3 and tier >= 20)
		var grade := 4 if secret else 3 if rainbow else 2 if i < holos else shiny if extra else 0
		if i == 4 and tier >= 30:
			grade = 3
		if options.get("exceptional", false):
			grade = 4 if i == 4 else 3
			full = true
		var design: String = FAMILIES[int(ink.roll() * FAMILIES.size())]
		prints.append({
			"id": id,
			"finish": options.finish if options.get("finish") in FINISHES else FINISHES[grade],
			"layout": options.layout if options.get("layout") in ["regular", "full_art"] else ("full_art" if full else "regular"),
			"family": options.family if options.get("family") in FAMILIES else design
		})
	return prints

# These are fictional Lab receipts. Natural draws use Standard weights without
# replacement. A controlled pool can include any of the 100 catalogue entries.
func simulate(options: Dictionary) -> Dictionary:
	error = ""
	var key := str(options.get("key", "undefined"))
	var rng := Stream.new("pocket-lab-v1/" + key)
	var runner := _title(str(options.get("runner", "Cream")))
	var team := ""
	for name in TEAMS:
		if runner in TEAMS[name]:
			team = name
	var zones := int(options.get("zones", 7))
	var acts := zones * 3
	var run_seed := int(rng.roll() * 4294967296.0)
	var score := roundi(acts * (1800 + 5000 * rng.roll()))
	var roster: Variant = options.get("roster", [])
	if not (roster is Array or roster is PackedStringArray) or zones < 1:
		error = "Choose a roster and a positive Zone count."
		return {}
	var custom: bool = not roster.is_empty()
	var pool := []
	for id in _ids:
		if (id in roster if custom else _cards[id].pool == "standard"):
			pool.append(id)
	if pool.is_empty():
		error = "Select at least one Buddy in the catalogue."
		return {}
	var count := pool.size()
	if not custom:
		count = mini(count, mini(acts - 1, 6 + floori(zones / 2.0 + rng.roll() * 5)))
	var picks := []
	for i in count:
		# Keep tiers in the order of their first remaining card, just as in HTML.
		var tiers := {}
		var total := 0
		for id in pool:
			var rarity: String = _cards[id].rarity
			if not tiers.has(rarity):
				tiers[rarity] = []
				total += WEIGHTS[rarity]
			tiers[rarity].append(id)
		var ticket := rng.roll() * total
		var chosen := ""
		for rarity in tiers:
			ticket -= WEIGHTS[rarity]
			if ticket < 0:
				chosen = tiers[rarity][int(rng.roll() * tiers[rarity].size())]
				break
		pool.erase(chosen)
		var act: Variant = 1 + floori(i * maxf(1, (acts - 1.0) / count)) if i < acts - 1 else null
		var level := int(_cards[chosen].maxLevel) if rng.roll() < 0.35 else 1
		picks.append({"id": chosen, "act": act, "level": level,
			"score": roundi(score * rng.roll() * 0.28 / count), "removed": i < count - 5})
	return {"key": key, "runner": runner, "team": team, "zones": zones, "acts": acts, "score": score,
		"seed": run_seed, "mode": "simulation", "won": false, "ended": "", "eligible": false,
		"reason": "Playtest Lab only.", "picks": picks}

func _title(id: String) -> String:
	return "Chaos 0" if id == "chaos" else id.capitalize()

func _integer(value: Variant) -> bool:
	return (value is int or value is float) and absf(value) <= 9007199254740991.0 and value == floor(value)

func _matches(value: Variant, expected: int) -> bool:
	return value == null or (_integer(value) and int(value) == expected)

func parse(json: Variant) -> Array:
	error = ""
	if json is String:
		var reader := JSON.new()
		if reader.parse(json) != OK:
			error = "Invalid run JSON on line %d." % reader.get_error_line()
			return []
		json = reader.data
	if json is Dictionary and json.get("runs") is Array:
		json = json.runs
	var runs: Array = json if json is Array else [json]
	if runs.is_empty():
		error = "This archive contains no runs."
		return []
	var results := []
	for item in runs:
		var run := _read_run(item)
		if not error.is_empty():
			return []
		results.append(run)
	return results

func _read_run(data: Variant) -> Dictionary:
	if not data is Dictionary or not _integer(data.get("telemetry_format_version")) or data.telemetry_format_version < 1 or data.telemetry_format_version > 6:
		error = "Choose a Prototype run export (telemetry versions 1–6)."
		return {}
	if not _integer(data.get("run_seed")) or not data.get("character") is String or not _runner_pattern.search(data.character) \
			or data.get("mode") not in ["challenge", "practice"] or not data.get("won") is bool \
			or not data.get("acts") is Array or (data.get("buddy_drafts") != null and not data.buddy_drafts is Array):
		error = "Malformed run. Check the seed, runner, mode, result, Acts and Buddy drafts."
		return {}
	var config: Dictionary = data.run_configuration if data.get("run_configuration") is Dictionary else {}
	var mode: String = "endless" if config.get("endless", false) else data.mode
	var acts := 0
	var full_course: bool = data.acts.size() == 21 and not config.get("single_act_test", false) \
		and _matches(config.get("zone_count"), 7) and _matches(config.get("acts_per_zone"), 3)
	for i in data.acts.size():
		var row: Variant = data.acts[i]
		if not row is Dictionary or not row.get("cleared") is bool:
			error = "Each Act needs a cleared flag."
			return {}
		if row.cleared:
			acts += 1
		full_course = full_course and _matches(row.get("run_act"), i + 1) \
			and _matches(row.get("zone"), floori(i / 3.0) + 1) and _matches(row.get("act"), i % 3 + 1)

	# Only confirmed draft picks provide identities. A final tally augments a
	# known recruit with their contribution, even after they left the team.
	var drafts: Array = data.buddy_drafts if data.get("buddy_drafts") is Array else []
	var totals: Dictionary = data.buddies if data.get("buddies") is Dictionary else {}
	var recruits := {}
	for draft in drafts:
		if not draft is Dictionary or str(draft.get("outcome")) != "picked" or not draft.get("pick") is Dictionary:
			continue
		var pick: Dictionary = draft.pick
		if not pick.get("id") is String or not _cards.has(pick.id):
			continue
		var act: Variant = draft.get("after_act")
		if act != null and (not _integer(act) or act < 1 or act > acts or (data.won and act == acts)):
			error = "Recruitment Act falls outside this run’s between-Act drafts."
			return {}
		var previous: Dictionary = recruits.get(pick.id, {})
		var report: Dictionary = totals[pick.id] if totals.get(pick.id) is Dictionary else {}
		if previous.get("act") != null and (act == null or previous.act < act):
			act = previous.act
		var level := 0
		for value in [pick.get("level"), previous.get("level"), report.get("level")]:
			if _integer(value):
				level = maxi(level, int(value))
		recruits[pick.id] = {"id": pick.id, "act": int(act) if act != null else null,
			"level": level if level else null, "removed": is_same(report.get("removed"), true),
			"score": int(report.score_contribution) if _integer(report.get("score_contribution")) else null}

	var reason := ""
	if mode != "challenge":
		reason = "Only finite Challenge runs earn packs."
	elif not data.won or is_same(data.get("started"), false) or is_same(data.get("completed"), false) \
			or (data.get("termination_reason") != null and str(data.termination_reason) != "completed"):
		reason = "Challenge unfinished. Recruits remain in Run Memories."
	elif not full_course or acts != 21:
		reason = "A full course needs seven Zones with 21 cleared Acts in order."
	elif drafts.is_empty():
		reason = "No draft history. This report cannot confirm Buddy picks."
	elif recruits.is_empty():
		reason = "No confirmed picks from the 100-Buddy catalogue."

	var score: Variant = int(data.total_score) if _integer(data.get("total_score")) else null
	var ended: String = data.ended_at_local if data.get("ended_at_local") is String and _time_pattern.search(data.ended_at_local) != null else ""
	var stamp := ended.replace("-", "").replace(":", "") if not ended.is_empty() else "score-" + ("null" if score == null else str(score))
	var key := "%s-%s-%d-%s" % [mode, data.character, int(data.run_seed), stamp]
	var team: String = data.team.name.left(60) if data.get("team") is Dictionary and data.team.get("name") is String else ""
	return {"key": key, "runner": _title(data.character), "team": team, "zones": floori(acts / 3.0),
		"acts": acts, "score": score, "seed": int(data.run_seed), "ended": ended, "mode": mode,
		"won": data.won, "eligible": reason.is_empty(), "reason": reason, "picks": recruits.values()}
