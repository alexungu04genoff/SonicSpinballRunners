extends RefCounted
## The only list of available production themes; Acts never store these IDs.
const IDS := preload("res://scripts/themes/theme_roster.gd").IDS
const NAMES := preload("res://scripts/themes/theme_roster.gd").NAMES
const DEFAULT_IDS := preload("res://scripts/themes/theme_roster.gd").DEFAULT_IDS
const GreenHill = preload("res://scripts/themes/green_hill_theme.gd")

static func create(theme_id: String) -> RefCounted:
 var theme := _create(theme_id)
 var roles := {"floor_material": "terrain_ground", "top_material": "terrain_upper", "side_material": "terrain_walls", "cliff_material": "terrain_walls", "floor_border_material": "terrain_borders", "top_border_material": "terrain_ledges"}
 for property: String in roles:
  var material: Material = theme.get(property)
  if material != null:
   material.set_meta("atmosphere_hue", roles[property])
   if property == "floor_border_material": material.set_meta("atmosphere_trim_split", true)
   preload("res://scripts/atmosphere/surface_controls.gd").prepare(material)
 return theme

static func _create(theme_id: String) -> RefCounted:
 if theme_id == "chaos_island":
  return load("res://scripts/themes/chaos_island_theme.gd").new()
 if theme_id == "crazy_gadget":
  return load("res://scripts/themes/crazy_gadget_theme.gd").new()
 if theme_id == "crisis_city":
  return load("res://scripts/themes/crisis_city_theme.gd").new()
 if theme_id == "cryptic_castle":
  return load("res://scripts/themes/cryptic_castle_theme.gd").new()
 if theme_id == "tapestry_heights":
  return load("res://scripts/themes/tapestry_heights_theme.gd").new()
 if theme_id == "amber_archive":
  return load("res://scripts/themes/amber_archive_theme.gd").new()
 if theme_id == "prism_foundry":
  return load("res://scripts/themes/prism_foundry_theme.gd").new()
 if theme_id == "meridian_garden":
  return load("res://scripts/themes/meridian_garden_theme.gd").new()
 if theme_id == "stardust_speedway":
  return load("res://scripts/themes/stardust_speedway_theme.gd").new()
 if theme_id == "space_colony_ark":
  return load("res://scripts/themes/space_colony_ark_theme.gd").new()
 if theme_id == "emerald_coast":
  return load("res://scripts/themes/emerald_coast_theme.gd").new()
 if theme_id == "egg_fleet":
  return load("res://scripts/themes/egg_fleet_theme.gd").new()
 if theme_id == "aquarium_park":
  return load("res://scripts/themes/aquarium_park_theme.gd").new()
 if theme_id == "ice_cap":
  return load("res://scripts/themes/ice_cap_theme.gd").new()
 if theme_id == "casino_night":
  return load("res://scripts/themes/casino_night_theme.gd").new()
 if theme_id == "rooftop_run":
  return load("res://scripts/themes/rooftop_run_theme.gd").new()
 return GreenHill.new()
