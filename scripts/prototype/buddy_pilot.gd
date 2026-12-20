extends RefCounted
## Editor-only roster for the isolated Buddy Pilot. The normal game never opens
## the design inventory or the local portrait folder.
const PORTRAITS := "res://assets/ui/buddies/pilot/"
const INVENTORY := "res://docs/buddy_100_candidates.json"

# These three live triggers have no qualifying Board in the numbered rotation.
const BOARD_RULES := {
 "cheese": {"requires":"ring_bumper", "effects":[{"id":"bumper_primes_ring", "values":[30, 60]}],
  "descriptions":["Hit a bumper to give your next physical Ring +30 points. Hold one bonus.",
   "Hit a bumper to give your next physical Ring +60 points. Hold one bonus."]},
 "cubot": {"requires":"tier_two", "effects":[{"id":"combo_four", "every":4, "values":[80]}],
  "descriptions":["Every fourth combo-building hit this Act earns 80 points. Ring Links count."]},
 "picky": {"requires":"ring", "effects":[{"id":"ring_growth", "every":8, "values":[0.02], "cap":0.06}],
  "descriptions":["Each 8 different physical Rings add 2% to all scoring, up to 6%. Repeated pickups in an Act count once."]},
}

static func enabled() -> bool:
 if not OS.has_feature("editor") or Engine.is_editor_hint(): return false
 var root := OS.get_environment("SSR_BUDDY_PILOT").replace("\\", "/").trim_suffix("/")
 return not root.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(root + "/")

static func expand(base: Dictionary, conflicts: Dictionary) -> Dictionary:
 var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INVENTORY))
 var art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PORTRAITS + "sources.json"))
 var entries := base.duplicate()
 var families := {}
 for row: Dictionary in plan.existing:
  families[row.id] = row.planning_families
 for id: String in BOARD_RULES:
  entries[id] = base[id].duplicate(true)
  entries[id].merge(BOARD_RULES[id], true)
 families.cheese = ["bumper_ring"]
 for row: Dictionary in plan.candidates:
  # The local archive has no Christmas Yeti image. Keep the same Rare source
  # tier and combo rule with a distinct seasonal Buddy that has verified art.
  var id: String = "holiday_omochao" if row.id == "christmas_yeti" else row.id
  var descriptions := [row.level_1]
  if row.max_level > 1: descriptions.append(row.level_2)
  entries[id] = {"name":art[id].buddy, "source_rarity":row.source.original_rarity,
   "source_art_url":art[id].asset_url, "pilot":true, "rarity":row.gameplay_rarity,
   "max_level":int(row.max_level), "persistent":row.persistent,
   "descriptions":descriptions, "effects":row.effects}
  if row.eligibility != "any": entries[id].requires = row.eligibility
  # Compare once against earlier entries. Preserve every legal live pair.
  conflicts[id] = []
  for other: String in families:
   if not row.planning_families.any(func(family): return family in families[other]): continue
   if not conflicts.has(other): conflicts[other] = []
   conflicts[other].append(id)
   conflicts[id].append(other)
  families[id] = row.planning_families
 entries.make_read_only()
 return entries
