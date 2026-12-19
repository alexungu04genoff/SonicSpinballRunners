extends SceneTree
## Optional scoring experiment. Only local copies of the live modifiers change.
## The data and limitations are documented in docs/BUDDY_DRAFT_PLAYTEST.md.
const Buddies = preload("res://scripts/prototype/buddies.gd")
# Normal points per award -> count. Exclude the third Ball for the Ball-cost pair.
const FIRST := {10: 28, 15: 180, 20: 12, 25: 18, 30: 32, 40: 29, 45: 20, 50: 4, 60: 17, 75: 3, 100: 50, 125: 2, 155: 3, 200: 27, 300: 8, 310: 1, 365: 15, 400: 12, 465: 1, 500: 1, 510: 1, 515: 1, 600: 3, 620: 1, 650: 1, 715: 4, 800: 5}
const LAST := {10: 11, 15: 42, 20: 7, 25: 9, 30: 22, 45: 16, 60: 14, 75: 1, 100: 32, 155: 2, 200: 21, 250: 1, 300: 7, 310: 1, 365: 5, 375: 1, 400: 9, 420: 1, 500: 3, 515: 1, 560: 1, 600: 3, 650: 1, 715: 4, 800: 4}
const SPINS := {10: 48, 20: 19, 30: 16, 40: 29}
const GOALS := {365: 22}
const BANKS := {500: 3, 510: 1, 515: 2}
const DROP := {510: 1}

func _initialize() -> void:
 for level: int in [1, 2]:
  var dark := _rate("dark_chaos", level)
  var doom := _rate("dooms_eye", level)
  var first := _sum(FIRST, dark)
  var last := _sum(LAST, dark)
  print("Dark Chaos Chao Lv.", level, " live=", first + last, " last Ball doubled=", first + _sum(LAST, dark, 2.0), " Doom's Eye=", _sum(FIRST, doom) + _sum(LAST, doom))
  var spin := _rate("orbot", level)
  var flat := 5 * level
  print("Orbot Lv.", level, " live=", _sum(SPINS, spin), " flat=", _sum(SPINS, {"kinds": spin.kinds, "points": flat}), " floor=", _sum(SPINS, spin, 1.0, flat))
  _compare("pecky", level, GOALS, 0.40)
  _compare("egg_golem", level, BANKS, 0.35)
  _compare("blue_wisp", level, DROP, 0.45)
  _bank_stack(level, false)
  _bank_stack(level, true)
 quit()

func _rate(id: String, level: int) -> Dictionary:
 var build := Buddies.new()
 for i in level: build.choose(id)
 return build.modifiers()[id]

func _sum(sample: Dictionary, rate: Dictionary, factor := 1.0, floor_points := 0) -> int:
 var total := 0
 for points: int in sample:
  var bonus := Scorecraft.buddy_bonus(rate.kinds[0], points, rate, factor)
  total += maxi(floor_points, bonus) * int(sample[points])
 return total

func _compare(id: String, level: int, sample: Dictionary, proposed: float) -> void:
 var rate := _rate(id, level)
 var before := _sum(sample, rate)
 rate.percent = proposed * level
 print(Buddies.CATALOG[id].name, " Lv.", level, " live=", before, " proposed=", _sum(sample, rate))

func _bank_stack(level: int, proposed: bool) -> void:
 var build := Buddies.new()
 for id in ["wizard_chao", "egg_golem", "blue_wisp"]:
  for i in level: build.choose(id)
 build.choose("lock_on_cartridge", "blue_wisp")
 build.choose("dreamcast")
 var rates := build.modifiers()
 if proposed:
  rates.egg_golem.percent = 0.35 * level
  rates.blue_wisp.percent = 0.45 * level
  rates.lock_on_cartridge.percent = rates.blue_wisp.percent
 for source in ["drop_target_bank", "switch_target"]:
  var bonuses := {}
  for id: String in rates:
   bonuses[id] = Scorecraft.buddy_bonus("switch_bank", 510, rates[id])
  var award := {"kind": "switch_bank", "category": "gimmick", "normal_total": 510, "buddy_bonuses": bonuses}
  build.resolve_award(award, false, rates, source, false)
  print("Stack Lv.", level, " ", "proposed" if proposed else "live", " ", source, " +", Buddies.total(bonuses), " ", bonuses)
