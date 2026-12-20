extends SceneTree
const Plan = preload("res://scripts/prototype/run_plan.gd")
const Profile = preload("res://scripts/prototype/build_profile.gd")
const Menu = preload("res://scripts/prototype/run_setup_menu.gd")
const Variants = preload("res://scripts/atmosphere/variants.gd")
const Swatches = preload("res://scripts/prototype/variant_swatches.gd")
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

func check_swatches(theme: String, ids: Array) -> void:
 var looks: Dictionary = Swatches.LOOKS.get(theme, {})
 check(looks.size() == ids.size() and looks.has_all(ids), "Swatch catalogue matches the authored variants for " + theme)
 var button := Button.new()
 for id: String in ids:
  if not looks.has(id): continue
  var look: Array = looks[id]
  var colors := look.slice(1)
  check(colors.size() == 3 and Plan.Configuration._unique(colors).size() == 3 and colors.all(func(code: String): return code.length() == 6 and code.is_valid_html_color()), "Three distinct material colors for " + theme + "/" + id)
  button.icon = null
  button.text = id
  Swatches.decorate(button, theme, id)
  check(button.icon != null and button.icon.get_size() == Vector2(80, 24) and Swatches.SYMBOLS.has(look[0]) and button.accessibility_description == look[0], "Readable setting and icon for " + theme + "/" + id)
 button.free()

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
 check(migrated.selected_theme_ids == player_themes, "A retired-only selection falls back to all playable themes")
 legacy.set_value("run_setup", "atmosphere_overrides", {"crisis_city": ["after_the_sirens", "westopolis"]})
 migrated.read_preferences(legacy, [])
 check(migrated.selected_variants("crisis_city") == ["westopolis"], "Retiring After the Sirens preserves other saved choices")
 var defaults := ConfigFile.new()
 defaults.set_value("player", "sound", true)
 migrated.read_preferences(defaults, [])
 check(migrated.selected_theme_ids == player_themes, "An unrelated preference does not narrow the starting pool")
 for theme: String in player_themes:
  var authored := Variants.new().read(theme).filter(func(record: Dictionary): return record.name.ends_with(" · Authored"))
  var total := 0.0
  for record: Dictionary in authored: total += record.weight
  check(is_equal_approx(total, 100.0) and authored.all(func(record: Dictionary): return record.weight > 0), theme + " has 100 points across all authored variants")
  var ids := authored.map(func(record: Dictionary): return record.id)
  ids.sort()
  check(migrated.selected_variants(theme) == ids, theme + " starts with every authored variant and no editor-only looks")
  check_swatches(theme, ids)
 defaults.set_value("run_setup", "all_authored_variants", true)
 migrated.set_variants("green_hill", [])
 migrated.write_preferences(defaults, [])
 migrated.read_preferences(defaults, [])
 check(migrated.selected_variants("green_hill").is_empty() and not migrated.selected_variants("ice_cap").is_empty(), "Random survives a round trip alongside All variants")
 defaults.set_value("run_setup", "atmosphere_overrides", {})
 migrated.read_preferences(defaults, [])
 check(migrated.atmosphere_overrides.is_empty(), "An explicit empty saved pool keeps weighted Random for every theme")
 var old_themes: Variant = ProjectSettings.get_setting("playtest/themes")
 var old_characters: Variant = ProjectSettings.get_setting("playtest/characters")
 ProjectSettings.set_setting("playtest/themes", THEMES)
 ProjectSettings.set_setting("playtest/characters", ["sonic", "tails"])
 check(Profile.theme_ids() == THEMES and Profile.character_ids() == ["sonic", "tails"], "Export content limits are authoritative")
 check(Profile.default_themes() == THEMES, "Playtest defaults include every allowed theme")
 var paths := Plan.source_paths()
 var config := Plan.Configuration.new(paths)
 config.read_preferences(ConfigFile.new(), paths)
 check(config.selected_theme_ids == THEMES and config.atmosphere_overrides.size() == THEMES.size() and config.atmosphere_overrides.has_all(THEMES), "Fresh settings follow the packaged theme limits")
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
   check(allowed.size() == 6, theme + " includes six authored variants")
   if theme == "crisis_city":
    check(not allowed.any(func(record): return record.id == "after_the_sirens"), "After the Sirens stays out of player runs")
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
 # Snow Hill has one quarter of Default's weight. A seven-Zone run can
 # legitimately draw only Default, so exercise multiple complete runs.
 var seen := {}
 for run_seed in [18, 19, 20, 21]:
  var finite := Plan.build(documents, run_seed, config)
  var stream := Plan.StreamPlan.new(run_seed, true)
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
 check(panel.variant_buttons.CN1.get_node("Weight").text == "×6" and panel.selection.text.ends_with("Total weight 100"), "Run Settings shows the saved VIP weight and the selected total")
 panel.variant_buttons.CN1.pressed.emit()
 check(panel.selection.text.ends_with("Total weight 94"), "The weight total follows the checked variants")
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
