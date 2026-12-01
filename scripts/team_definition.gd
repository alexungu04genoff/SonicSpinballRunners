class_name TeamDefinition
extends Resource
## Permanent passive data. Rates are fractions; starting values are provisional.
@export var id := ""
@export var display_name := ""
@export_enum("all", "enemy", "gimmick", "physical_ring", "bumper") var score_category := "all"
@export_range(0.0, 5.0, 0.01) var score_bonus_percent := 0.0
@export_range(0.0, 5.0, 0.01) var special_charge_bonus_percent := 0.0
@export_range(0.0, 5.0, 0.01) var combo_duration_bonus_percent := 0.0

func score_bonus(category: String, normal_total: int) -> int:
 if normal_total <= 0 or (score_category != "all" and score_category != category): return 0
 return maxi(0, roundi(normal_total * score_bonus_percent))

func passive_description() -> String:
 var parts := PackedStringArray()
 if score_bonus_percent > 0.0:
  var category_label: String = {"all": "all", "physical_ring": "physical Ring"}.get(score_category, score_category)
  parts.append("+%s%% %s score" % [_percent(score_bonus_percent), category_label])
 if special_charge_bonus_percent > 0.0:
  parts.append("+%s%% Special charge" % _percent(special_charge_bonus_percent))
 if combo_duration_bonus_percent > 0.0:
  parts.append("+%s%% combo duration" % _percent(combo_duration_bonus_percent))
 return ", ".join(parts) if not parts.is_empty() else "No passive bonus"

static func _percent(rate: float) -> String:
 return String.num(rate * 100.0, 2).trim_suffix(".0")

func snapshot() -> Dictionary:
 return {"id": id, "name": display_name, "score_category": score_category,
  "score_bonus_percent": score_bonus_percent, "special_charge_bonus_percent": special_charge_bonus_percent,
  "combo_duration_bonus_percent": combo_duration_bonus_percent}
