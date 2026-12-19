extends SceneTree
## Integration boundary: real editor selection, catalog switching and source isolation.
const Themes = preload("res://scripts/themes/theme_registry.gd")
const Roster = preload("res://scripts/themes/theme_roster.gd")
const Variants = preload("res://scripts/atmosphere/variants.gd")
const Profile = preload("res://scripts/prototype/build_profile.gd")
const NEW_ZONES := ["chaos_island", "crazy_gadget", "crisis_city"]
const EXPANDED_ZONES := ["cryptic_castle", "meridian_garden", "prism_foundry", "amber_archive", "tapestry_heights"]
const DEFAULTS := ["green_hill", "casino_night", "ice_cap", "rooftop_run", "aquarium_park"]
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(label)

func frames(count := 2) -> void:
 for i in count: await process_frame

func material_state(material: Material) -> Dictionary:
 var result := {}
 for property: Dictionary in material.get_property_list():
  if int(property.usage) & PROPERTY_USAGE_STORAGE:
   result[property.name] = material.get(property.name)
 return result

func is_controller_material(material: Material) -> bool:
 # These instance-owned full-screen passes intentionally change with weather.
 # They are not cached asset materials or editable palette source resources.
 return material is ShaderMaterial and material.shader != null and material.shader.resource_path in [
  "res://scripts/atmosphere/directional_fog.gdshader",
  "res://scripts/atmosphere/weather_surface.gdshader",
  "res://scripts/atmosphere/weather_wet_surface.gdshader"]

func run() -> void:
 check(Themes.IDS.size() == 16 and Themes.IDS.size() == Themes.NAMES.size() and Themes.IDS.size() == Roster.GAMES.size(), "All 16 registered Zones have aligned labels and games")
 check(Themes.DEFAULT_IDS == DEFAULTS and Profile.default_themes() == DEFAULTS, "Five-Zone default rotation is unchanged")
 var editor = load("res://scenes/act_geometry_editor.tscn").instantiate()
 root.add_child(editor)
 editor.workspace_tools.autosave_enabled.button_pressed = false
 var fingerprint: String = editor.document.fingerprint()
 check(editor.decor_theme_field.item_count == Themes.IDS.size(), "Act editor exposes all 16 Zones")
 for index in Themes.IDS.size():
  editor.decor_theme_field.select(index)
  editor.decor_theme_field.item_selected.emit(index)
  check(editor.canvas.decor_footprints.skin.skin_id == Themes.IDS[index], "Editor selects " + Themes.IDS[index])
  check(editor.document.fingerprint() == fingerprint, "Theme selection preserves the Act: " + Themes.IDS[index])
 editor.free()
 if DisplayServer.get_name() == "headless":
  push_error("Zone switching and material isolation require a real renderer.")
  quit(1)
  return
 var game = load("res://experiments/lighting_lab/lighting_lab.tscn").instantiate()
 root.add_child(game)
 paused = true
 await frames(4)
 var deadline := Time.get_ticks_msec() + 180000
 while game.loading_act and Time.get_ticks_msec() < deadline: await process_frame
 check(not game.loading_act and game.last_source_error.is_empty(), "Review Act finishes loading before switching themes")
 var panel = game.lighting_controls
 var registry := Variants.new()
 var appearance_count := 0
 for theme: String in Themes.IDS:
  appearance_count += registry.read(theme).size()
 check(appearance_count == 131, "Combined catalog contains 131 appearances, including Defaults")
 var world_id: int = game.world.get_instance_id()
 var act_hash: String = game.authored_document.fingerprint()
 check(game.theme_selector.item_count == Themes.IDS.size(), "Atmosphere Lab exposes all 16 Zones")
 var test_themes: Array = Themes.IDS.duplicate()
 for argument: String in OS.get_cmdline_user_args():
  if argument.begins_with("--themes="): test_themes = Array(argument.trim_prefix("--themes=").split(","))
 for theme: String in test_themes:
  print("ZONE_BEGIN | ", theme)
  await game._select_theme(Themes.IDS.find(theme))
  await frames()
  var records := registry.read(theme)
  check(registry.error.is_empty(), "Valid atmosphere catalog: " + theme)
  check(game.presentation.theme_definition.theme_id == theme, "Lab activates " + theme)
  var sources := {}
  for material: Material in panel.emission.materials:
   if not is_controller_material(material): sources[material] = material_state(material)
  for material: Material in panel.emission.scenery_materials:
   if not is_controller_material(material): sources[material] = material_state(material)
  check(not sources.is_empty(), "Material bindings exist: " + theme)
  for record: Dictionary in records:
   var found := -1
   for index in panel.variants.selector.item_count:
    if panel.variants.selector.get_item_metadata(index) == record.id: found = index
   check(found >= 0, "Manual picker includes " + theme + "/" + record.id)
   if found < 0: continue
   panel.variants.selector.select(found)
   panel.variants.selector.item_selected.emit(found)
   await frames(1)
   check(panel.variants.context.selected == record.id, "Picker activates " + theme + "/" + record.id)
   check(registry.choose(theme, 18, 0, record.id).values == record.values, "Explicit runtime selection retains saved appearance: " + theme + "/" + record.id)
   for key: String in record.values:
    if key.begins_with("palette/"):
     check(panel.emission.palette_originals.has(key), "Saved palette role binds to loaded artwork: " + theme + "/" + record.id + "/" + key)
   for material: Material in sources:
    var current := material_state(material)
    if current != sources[material]:
     for key: String in current:
      if current[key] != sources[material].get(key): print("SOURCE_DIFF | ", theme, "/", record.id, " | ", material.resource_name, " | ", key, " | ", sources[material].get(key), " -> ", current[key])
    check(current == sources[material], "Atmosphere preserves shared source material: " + theme + "/" + record.id)
   check(game.world.get_instance_id() == world_id and game.authored_document.fingerprint() == act_hash, "Atmosphere switching preserves physics and authored Act")
   if theme in NEW_ZONES or theme in EXPANDED_ZONES:
    check(record.enabled == (record.id == "default"), "Unapproved alternate stays outside rotation")
    check(record.values.get("shadow/levels", -1) == 0 and record.values.get("ssao/levels", -1) == 0, "New Zone uses smooth shadows")
    check(float(record.values.get("ssao/strength", 0)) > 0, "New Zone requests native contact shading")
    check(game.terrain_shadows.cast_levels == 0 and game.terrain_shadows.contact_levels == 0, "Live renderer receives smooth shadow settings")
    var environment: Environment = game.presentation._world_environment.environment
    check(environment.ssao_enabled == (RenderingServer.get_current_rendering_method() == "forward_plus"), "Native SSAO follows renderer support")
  if theme in NEW_ZONES or theme in EXPANDED_ZONES:
   for seed_value in 20: check(registry.choose(theme, seed_value, 0).id == "default", "Random selection excludes alternates: " + theme)
  print("ZONE_INTEGRATION | ", theme, " | appearances=", records.size(), " | sources=", sources.size())
 game.free()
 print("RESULT | Zone integration | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
