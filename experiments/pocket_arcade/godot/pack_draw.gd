extends RefCounted
## Shared natural draw. Packs contain five different Buddies when possible.
const FAMILIES := ["circuit", "coast", "shift", "lunar", "wave"]
const FINISHES := ["standard", "metallic", "holographic", "rainbow", "secret"]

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

static func draw(catalog: Dictionary, key: String, tier := 7, odds := {}, roster := []) -> Array:
	var pool: Array = catalog.keys() if roster.is_empty() else roster
	var deal := Stream.new("pocket-deal-v1/" + key)
	var ink := Stream.new("pocket-print-v1/" + key)
	var holos := 3 if tier >= 14 else 2 if tier >= 10 else 1 if tier >= 7 else 0
	var bag := []
	var prints := []
	for i in 5:
		if bag.is_empty():
			bag.assign(pool)
		var id: String = bag.pop_at(int(deal.roll() * bag.size()))
		# Always draw all five rolls so unrelated layers stay fixed. Slots 1–3,
		# 4 and 5 reserve separate guarantees.
		var extra := ink.roll() * 100 < float(odds.get("upgrade", 18))
		var shiny := 2 if ink.roll() < 0.5 else 1
		var rainbow := ink.roll() * 100 < float(odds.get("rainbowChance", 2))
		var secret := ink.roll() * 100 < float(odds.get("secretChance", 0.5))
		var full := ink.roll() * 100 < float(odds.get("fullChance", 5)) or (i == 3 and tier >= 20)
		var grade := 4 if secret else 3 if rainbow else 2 if i < holos else shiny if extra else 0
		if i == 4 and tier >= 30:
			grade = 3
		# Preserve the v1 stream position for the next print's upgrades.
		ink.roll()
		prints.append({
			"id": id,
			"finish": FINISHES[grade],
			"layout": "full_art" if full else "regular",
			"family": catalog[id].design.family
		})
	return prints
