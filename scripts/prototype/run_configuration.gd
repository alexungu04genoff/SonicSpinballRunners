extends RefCounted
## Stable, run-local input. Preferences store exclusions so new Acts opt in.
const Registry = preload("res://scripts/themes/theme_registry.gd")
const Physics = preload("res://scripts/prototype/run_physics.gd")
const Profile = preload("res://scripts/prototype/build_profile.gd")
const Variants = preload("res://scripts/atmosphere/variants.gd")
const EXPORT_DEFAULTS_PATH := "res://data/prototype_export_defaults.cfg"
const ACTS_PER_ZONE := 3
# The original Act filenames were stored in the list of unchecked boards.
# Keep their numbers stable even when the rotation order changes.
const PREVIOUS_BOARD_NAMES := [
 "Kitefall Bend", "Corkscrew Quay", "Tollhouse Turn",
 "Latchkey Rise", "Ribbon Viaduct", "Moonpool Orbit",
 "Sailcloth Run", "Picket Pass", "Windmill Weave",
 "Halo Heights", "Crown Ascent", "Bramble Bowl",
 "Riptide Relay", "Twin Comets", "Clockwork Cut",
 "Skyglass Steps", "Marble Gallery", "Belfry Banks",
 "Crosswind Cape", "Lantern Locks", "Mainsail Mile",
 "Tumbler Court", "Parade Arch", "Mirror Falls",
 "Copper Cascade", "Sundial Switch", "Treetop Trestle",
 "Afterglow Alley", "Kestrel Crags", "Mosaic Reach",
]
# An absent key uses rotation weights. Preserve existing single-ID saves and
# fingerprints, and store a sorted list only when the player chooses a pool.
var atmosphere_overrides := {}
var physics := Physics.preferences()
var zone_count := 2
var endless := false
var selected_theme_ids: Array = []
var selected_act_paths: Array = []
var single_act_test := false
## Run-local verification option: use the normal validated disk library for one Act.
## Never saved as a player preference; editor playtests still build from source.
var single_act_use_bakes := false
var atmosphere_preview := {}
var atmosphere_preview_error := ""

func _init(paths: Array = []) -> void:
 selected_theme_ids = Profile.default_themes()
 selected_act_paths = paths.duplicate()
 selected_act_paths.sort()
 apply_cli_override()

func apply_cli_override() -> void:
 for argument: String in OS.get_cmdline_user_args():
  if argument.begins_with("--atmosphere="):
   var pair := argument.trim_prefix("--atmosphere=").split(":")
   if pair.size() == 2:
    atmosphere_overrides[pair[0]] = pair[1]
    selected_theme_ids = [pair[0]]
    zone_count = 1

func selected_variants(theme: String) -> Array:
 var choice: Variant = atmosphere_overrides.get(theme, [])
 return choice.duplicate() if choice is Array else [choice]

func set_variants(theme: String, ids: Array) -> void:
 var pool := _unique(ids)
 if pool.is_empty(): atmosphere_overrides.erase(theme)
 elif pool.size() == 1: atmosphere_overrides[theme] = pool[0]
 else: atmosphere_overrides[theme] = pool

func validation_error() -> String:
 if not atmosphere_preview_error.is_empty(): return atmosphere_preview_error
 if not atmosphere_preview.is_empty():
  var error := preload("res://scripts/atmosphere/playtest_snapshot.gd").validation_error(atmosphere_preview)
  if not error.is_empty(): return error
  if not single_act_test or selected_theme_ids != [atmosphere_preview.theme]: return "Atmosphere previews require an Act test in the matching theme."
 if zone_count < 1 or zone_count > 7: return "Choose 1–7 Zones."
 if selected_theme_ids.is_empty(): return "Select at least one theme."
 for id: String in selected_theme_ids:
  if id not in Profile.theme_ids(): return "Theme unavailable in this build: " + id
 for theme: String in atmosphere_overrides:
  if theme not in Profile.theme_ids(): return "Override theme unavailable in this build."
  var variants := Variants.new().choices(theme, not single_act_test).map(func(record: Dictionary): return record.id)
  var pool := selected_variants(theme)
  if pool.is_empty() or not pool.all(func(id): return id in variants): return "Unknown atmosphere override."
 if single_act_test:
  if endless: return "Choose a finite course for an Act test."
  if selected_act_paths.size() != 1 or selected_theme_ids.size() != 1 or zone_count != 1: return "An Act test needs one Act and one theme."
 elif selected_act_paths.size() < ACTS_PER_ZONE: return "Select at least 3 Acts (3 distinct Acts per Zone)."
 if selected_act_paths.size() != _unique(selected_act_paths).size(): return "Select distinct Act sources."
 return ""

static func _unique(values: Array) -> Array:
 var result: Array = []
 for value: Variant in values:
  if value not in result: result.append(value)
 result.sort()
 return result

func snapshot() -> Dictionary:
 var result := {"atmosphere_overrides": atmosphere_overrides.duplicate(true), "zone_count": zone_count, "acts_per_zone": ACTS_PER_ZONE,
  "selected_themes": _unique(selected_theme_ids), "selected_acts": _unique(selected_act_paths), "physics": physics.duplicate()}
 if endless:
  result.endless = true
  result.zone_count = 0
 if single_act_test:
  result["single_act_test"] = true
  result.acts_per_zone = 1
  if not atmosphere_preview.is_empty(): result["atmosphere_preview"] = atmosphere_preview.duplicate(true)
 return result

func fingerprint() -> String:
 return JSON.stringify(snapshot()).sha256_text()

func read_preferences(settings: ConfigFile, available: Array) -> void:
 physics = Physics.preferences(settings.get_value("run_setup", "physics", {}))
 endless = bool(settings.get_value("run_setup", "endless", endless))
 zone_count = clampi(int(settings.get_value("run_setup", "zone_count", 2)), 1, 7)
 var themes := Profile.theme_ids()
 selected_theme_ids = []
 var saved := Array(settings.get_value("run_setup", "selected_themes", themes))
 for id: Variant in saved:
  if id in themes and id not in selected_theme_ids: selected_theme_ids.append(id)
 if not saved.is_empty() and selected_theme_ids.is_empty(): selected_theme_ids = themes
 atmosphere_overrides.clear()
 # A saved empty dictionary is an explicit choice of weighted Random.
 var first_setup := not settings.has_section_key("run_setup", "atmosphere_overrides")
 var select_all := bool(settings.get_value("run_setup", "all_authored_variants", first_setup))
 var saved_variants: Variant = settings.get_value("run_setup", "atmosphere_overrides", {})
 if not saved_variants is Dictionary: saved_variants = {}
 var catalog := Variants.new()
 for theme: String in themes:
  if not select_all and not saved_variants.has(theme): continue
  var available_ids := catalog.authored_records(theme).map(func(record: Dictionary): return record.id)
  if not saved_variants.has(theme):
   set_variants(theme, available_ids)
   continue
  var choice: Variant = saved_variants[theme]
  var ids: Array = choice if choice is Array else [choice]
  set_variants(theme, ids.filter(func(id): return id in available_ids))
 var excluded: Array = settings.get_value("run_setup", "excluded_acts", []).duplicate()
 for index in PREVIOUS_BOARD_NAMES.size():
  var old_path := "res://data/acts/Authored/%s.tres" % PREVIOUS_BOARD_NAMES[index]
  if old_path in excluded and old_path not in available:
   excluded.append("res://data/acts/Authored/Board %d.tres" % (index + 1))
 selected_act_paths = []
 for path: String in available:
  if path not in excluded: selected_act_paths.append(path)
 selected_act_paths.sort()
 apply_cli_override()

func write_preferences(settings: ConfigFile, available: Array) -> void:
 settings.set_value("run_setup", "physics", physics.duplicate())
 if settings.has_section_key("run_setup", "all_authored_variants"):
  settings.erase_section_key("run_setup", "all_authored_variants")
 settings.set_value("run_setup", "endless", endless)
 settings.set_value("run_setup", "atmosphere_overrides", atmosphere_overrides.duplicate(true))
 settings.set_value("run_setup", "zone_count", zone_count)
 settings.set_value("run_setup", "selected_themes", _unique(selected_theme_ids))
 var excluded: Array = []
 for path: String in available:
  if path not in selected_act_paths: excluded.append(path)
 settings.set_value("run_setup", "excluded_acts", excluded)
