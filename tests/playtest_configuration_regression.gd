extends SceneTree
const Plan = preload("res://scripts/prototype/run_plan.gd")
const Profile = preload("res://scripts/prototype/build_profile.gd")
const Menu = preload("res://scripts/prototype/run_setup_menu.gd")
const Variants = preload("res://scripts/atmosphere/variants.gd")
const Palette = preload("res://scripts/themes/theme_atmosphere.gd")
const THEMES := ["green_hill", "casino_night", "ice_cap", "rooftop_run", "aquarium_park"]
var checks := 0
var failures := 0

func check(value: bool, label: String) -> void:
 checks += 1
 if not value:
  failures += 1
  push_error(label)

func _initialize() -> void: run.call_deferred()

func run() -> void:
 var player_themes := Profile.theme_ids()
 check(player_themes == Plan.Configuration.Registry.IDS and player_themes.size() == 16, "Run Setup and the tools share the same 16 themes")
 var legacy := ConfigFile.new()
 legacy.set_value("run_setup", "selected_themes", ["space_colony_ark", "egg_fleet"])
 legacy.set_value("run_setup", "atmosphere_overrides", {"space_colony_ark": "ARK1", "egg_fleet": ["ark_orbital", "EF1"]})
 var migrated := Plan.Configuration.new()
 migrated.read_preferences(legacy, [])
 check(migrated.selected_theme_ids == ["egg_fleet"] and migrated.atmosphere_overrides == {"egg_fleet": "EF1"}, "Old saves keep only current themes and their valid variants")
 legacy.set_value("run_setup", "selected_themes", ["space_colony_ark"])
 migrated.read_preferences(legacy, [])
 check(migrated.selected_theme_ids == Profile.default_themes(), "A retired-only selection falls back to playable themes")
 var old_themes: Variant = ProjectSettings.get_setting("playtest/themes")
 var old_characters: Variant = ProjectSettings.get_setting("playtest/characters")
 ProjectSettings.set_setting("playtest/themes", THEMES)
 ProjectSettings.set_setting("playtest/characters", ["sonic", "tails"])
 check(Profile.theme_ids() == THEMES and Profile.character_ids() == ["sonic", "tails"], "Export content limits are authoritative")
 check(Profile.default_themes() == THEMES, "Playtest defaults include every allowed theme")
 var paths := Plan.source_paths()
 var config := Plan.Configuration.new(paths)
 config.atmosphere_overrides = {"casino_night": "CN1", "green_hill": "GH1"}
 config.selected_theme_ids = THEMES.duplicate()
 var settings := ConfigFile.new()
 config.write_preferences(settings, paths)
 var restored := Plan.Configuration.new(paths)
 restored.read_preferences(settings, paths)
 check(restored.snapshot() == config.snapshot(), "Named atmosphere choices survive preferences")
 settings.set_value("run_setup", "atmosphere_overrides", {"casino_night": "removed_variant", "lava_reef": "default"})
 restored.read_preferences(settings, paths)
 check(restored.atmosphere_overrides.is_empty(), "Removed variants and excluded themes do not poison saved setup")
 settings.set_value("run_setup", "selected_themes", ["sky_sanctuary"])
 restored.read_preferences(settings, paths)
 check(restored.selected_theme_ids == THEMES, "A retired-only preference migrates to the current roster")
 config.selected_theme_ids.append("lava_reef")
 check(not config.validation_error().is_empty(), "Unavailable theme is rejected")
 config.selected_theme_ids.erase("lava_reef")
 var documents: Array = []
 for path: String in paths: documents.append(Plan.Document.load_document(path).document)
 for count in [1, 7]:
  config.zone_count = count
  var course := Plan.build(documents, 18, config)
  check(course.size() == count * 3, "Run length remains three Acts per Zone")
  for entry: Dictionary in course:
   check(entry.theme in THEMES, "Course excludes unavailable themes")
   if config.atmosphere_overrides.has(entry.theme):
    check(entry.atmosphere.id == config.atmosphere_overrides[entry.theme], "Course uses the player's named atmosphere")
 var registry := Variants.new()
 for invalid: Dictionary in [{"palette/castle_stone": 0.4}, {"palette/castle_sky_strength": 1.1}, {"palette/flower_petals": Color.WHITE}]:
  var castle := Variants.baseline()
  castle.values = invalid
  check(not Variants.validate("cryptic_castle", [castle]).is_empty(), "Castle palette validation rejects invalid types, ranges and unrelated slots")
 for theme: String in Variants.THEMES:
  var records := registry.read(theme)
  check(registry.error.is_empty(), "Imported atmospheres validate: " + theme)
  check(records[0].id == "default", "Every theme retains its editable Default")
  for choice: Dictionary in registry.choices(theme):
   if not choice.id.begins_with("look_"): continue
   var preset := registry.choose(theme, 18, 0, choice.id)
   check(preset.id == choice.id and preset.name == choice.name and Variants.Fields.valid_values(theme, preset.values), "Selectable preset resolves and validates: " + theme + "/" + choice.name)
   check(preset.values["ssao/strength"] > 0 and preset.values["sun/shadow_enabled"] and preset.values["env/ambient_light_energy"] >= 0.8, "Preset lights and grounds the table: " + choice.name)
   for field: Array in Palette.HARDWARE_FIELDS:
    var key: String = "palette/" + field[1]
    check(not preset.values.has(key), "Preset preserves authored hardware colors: " + theme + "/" + choice.name + "/" + key)
  check(registry.choices(theme).any(func(record): return record.id == "look_sunset"), theme + " retains the stock Sunset look for the Lab")
  if theme in player_themes:
   var allowed := registry.choices(theme, true)
   var expected := records.filter(func(record: Dictionary): return record.name.ends_with(" · Authored"))
   check(not allowed.is_empty() and allowed.size() == expected.size() and allowed.all(func(choice): return choice.name.ends_with(" · Authored")), theme + " offers only the marked versions")
   if theme in ["amber_archive", "chaos_island", "crazy_gadget", "crisis_city", "cryptic_castle", "meridian_garden", "prism_foundry", "stardust_speedway", "tapestry_heights"]:
    check(allowed.size() == (7 if theme == "crisis_city" else 6), theme + " includes every saved version")
 for zone in 12:
  check(registry.choose("emerald_coast", 18, zone, "", true).name.ends_with(" · Authored"), "Weighted rotation cannot pick an unmarked Emerald Coast")
 for name: String in ["GateDash", "DropTarget-SW-SP-DT"]:
  var path: String = Plan.SOURCE_DIRECTORY.path_join(name + ".tres")
  var loaded := Plan.Document.load_document(path)
  check(path in paths and loaded.document != null and loaded.document.validation_errors().is_empty(), "Imported Act remains valid and discoverable: " + name)
 config.set_variants("green_hill", ["GH1", "default", "GH1"])
 var pool := ["GH1", "default"]
 check(config.atmosphere_overrides.green_hill == pool, "A variant pool is sorted and deduplicated")
 config.selected_theme_ids = ["green_hill"]
 config.write_preferences(settings, paths)
 restored.read_preferences(settings, paths)
 check(restored.fingerprint() == config.fingerprint(), "A mixed pool survives a settings round trip")
 settings.set_value("run_setup", "atmosphere_overrides", {"green_hill": ["missing", "default", "GH1", "GH4", "look_sunset"]})
 restored.read_preferences(settings, paths)
 check(restored.selected_variants("green_hill") == pool, "Removing an obsolete variant preserves the other selections")
 var finite := Plan.build(documents, 18, config)
 var stream := Plan.StreamPlan.new(18, true)
 var seen := {}
 for zone in config.zone_count:
  var batch := stream.next_zone(documents, config.selected_theme_ids, config.atmosphere_overrides, true)
  var chosen: String = batch[0].atmosphere.id
  seen[chosen] = true
  check(chosen in pool and batch.all(func(act): return act.atmosphere.id == chosen), "Endless uses one selected variant for the whole Zone")
  check(finite.slice(zone * 3, zone * 3 + 3).all(func(act): return act.atmosphere.id == chosen), "Finite and Endless runs reproduce the same seeded selection")
 check(seen.has_all(pool), "The two choices both appear in the seeded rotation")
 config.selected_theme_ids = THEMES.duplicate()
 var menu := Menu.new()
 var button := Button.new()
 root.add_child(menu)
 root.add_child(button)
 # Empty source selection makes validation synchronous; this test needs no bakes.
 config.selected_act_paths = []
 menu.configure(config, [], button)
 var panel := menu.advanced
 check(not panel.visible, "Settings start closed")
 check(menu.theme_checks.size() == THEMES.size() and panel.theme_buttons.size() == THEMES.size(), "Menu only shows the five allowed themes and their variant selectors")
 panel.theme_buttons.casino_night.pressed.emit()
 check(panel.variant_buttons.default.text == "Default", "The player sees a clean Default label while the saved atmosphere ID stays intact")
 check(panel.random_description.contains("only Default") and not panel.random_description.contains("Authored"), "Random explains the single enabled authored choice using the player label")
 check(panel.variant_buttons.CN1.button_pressed, "Shortening atmosphere names preserves the saved selection")
 panel.variant_buttons.default.pressed.emit()
 check(config.selected_variants("casino_night") == ["CN1", "default"], "Another click adds a variant to the existing selection")
 panel.theme_buttons.green_hill.pressed.emit()
 check(panel.variant_buttons.GH1.button_pressed and panel.variant_buttons.default.button_pressed, "Each theme retains its own variant selections")
 panel.theme_buttons.casino_night.pressed.emit()
 panel.variant_buttons.CN1.pressed.emit()
 check(config.atmosphere_overrides.casino_night == "default", "UI selects Default explicitly")
 panel.all_button.pressed.emit()
 check(config.selected_variants("casino_night").size() == panel.variant_buttons.size(), "All variants selects exactly the authored pool")
 panel.random_button.pressed.emit()
 check(not config.atmosphere_overrides.has("casino_night"), "Random restores weighted selection")
 menu.zones.value = 1
 check("3 Acts" in menu.run_length.text, "Run length updates immediately")
 menu.theme_checks.casino_night.button_pressed = false
 check(panel.theme_buttons.casino_night.disabled and panel.selected_theme != "casino_night", "Atmosphere picker follows theme selection")
 menu.free()
 button.free()
 ProjectSettings.set_setting("playtest/themes", old_themes)
 ProjectSettings.set_setting("playtest/characters", old_characters)
 print("RESULT | Playtest configuration | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
