extends RefCounted
## Deliberate art-direction vocabulary. This is not a material/property inspector.
## Bindings are consumed on atmosphere changes, never by a per-frame traversal.
const FIELDS := {
 "crisis_city": [
  ["Concrete and paint tint", "architecture_tint"], ["Exposed steel tint", "metal_tint"],
  ["Glass and sign tint", "glass_tint"], ["Fire color", "fire_tint"], ["Skyline and smoke tint", "skyline_tint"],
  ["Fire intensity", "fire_energy", "number", 0.0, 3.0, 0.01],
  ["Lower asphalt tint", "asphalt_tint"], ["Upper road tint", "roof_tint"],
  ["Road paint tint", "marking_tint"], ["Facade tint", "facade_tint"], ["Wreckage tint", "wreck_tint"],
 ],
 "crazy_gadget": [
  ["Lower deck", "gadget_deck"], ["Upper deck", "gadget_upper"],
  ["Floor sill", "gadget_sill"], ["Raised ledge", "gadget_ledge"],
  ["Wall panels", "gadget_bulkhead"], ["Structural inserts", "gadget_inserts"],
  ["Ramp and loop deck", "gadget_tread"], ["Ramp guards and loop trim", "gadget_guard"],
  ["Mechanical housing tint", "gadget_shell"], ["Gravity machinery", "gadget_gravity"],
  ["Field energy", "gadget_field"], ["Field emission color", "gadget_field_light"],
  ["Emitter and well core", "gadget_cell"], ["Core emission color", "gadget_cell_light"],
  ["Station hull", "gadget_station"], ["Module emission", "gadget_block_glow", "number", 0.0, 1.0, 0.01],
  ["Red enamel", "gadget_red"], ["Yellow enamel", "gadget_yellow"], ["Blue enamel", "gadget_blue"],
  ["Green enamel", "gadget_green"], ["Purple enamel", "gadget_purple"],
  ["Orbital haze", "gadget_haze"], ["Planet limb", "gadget_limb"],
 ],
 "chaos_island": [
  ["Lower volcanic ground", "ground_color"], ["Upper vault paving", "upper_color"],
  ["Basalt and ash", "basalt_tint"], ["Ancient masonry", "masonry_tint"],
  ["Geothermal deposits", "sulfur_tint"], ["Mineral chimney tips", "mineral_tip"], ["Hot spring water", "spring_tint"],
  ["Vault light", "vault_tint"], ["Vault hot center", "vault_core"], ["Technology contacts", "circuit_color"],
  ["Lava flows", "magma_tint"], ["Lava hot center", "magma_core"],
  ["Distant mountains", "range_color"], ["Volcano slopes", "cone_tint"],
  ["Ash sea shadow", "sea_shadow"], ["Ash sea highlight", "sea_highlight"],
  ["Plume shadow", "plume_shadow"], ["Plume highlight", "plume_light"],
  ["Sky horizon", "caldera_horizon"], ["Upper sky", "caldera_upper"], ["Cloud banks", "caldera_cloud"],
  ["Eclipse corona", "eclipse", "number", 0.0, 1.0, 0.01],
 ],
 "cryptic_castle": [
  ["Masonry tint", "castle_stone"], ["Lantern flame", "castle_lantern"], ["Witchfire", "witchfire"],
  ["Painted sky ink", "castle_sky_ink"], ["Sky ink strength", "castle_sky_strength", "number", 0.0, 1.0, 0.01],
 ],
 "meridian_garden": [
  ["Clockwork metal tint", "clockwork_tint"], ["Observatory stone tint", "observatory_stone"], ["Flower petals", "flower_petals"],
 ],
 "prism_foundry": [
  ["Cooling glass", "cool_glass"], ["Ribbon glass", "ribbon_glass"], ["Molten glass", "molten_glass"], ["Furnace metal tint", "foundry_metal"],
 ],
 "amber_archive": [
  ["Fossil bone tint", "fossil_tint"], ["Exposed mineral", "exposed_mineral"], ["Archive stone tint", "archive_stone"],
 ],
 "tapestry_heights": [
  ["Workshop timber tint", "workshop_timber"], ["Rope tint", "workshop_rope"], ["Dyed cloth tint", "dyed_cloth"],
 ],
 "stardust_speedway": [
  ["District window lights", "district_window_light"], ["Viaduct and rooftop trim", "district_trim"],
  ["Lit rooftop grilles", "district_skylights", "number", 0.0, 2.0, 0.05],
 ],
 "emerald_coast": [
  ["Ocean tint", "coast_water"], ["Sky panorama tint", "coast_sky"],
  ["Sand tint", "coast_sand"], ["Coastal structures tint", "coast_structures"],
 ],
 "green_hill": [
  ["Nearby sand", "local_sand"], ["Rock tint", "rock_tint"],
  ["Ocean deep", "ocean_deep"], ["Ocean wave", "ocean_wave"],
  ["Sky reflection", "ocean_reflection"], ["Sun highlight", "ocean_sun"],
  ["Sun reflection strength", "ocean_sun_strength", "number", 0.0, 1.0, 0.01],
  ["Sun reflection width", "ocean_sun_width", "number", 0.03, 1.0, 0.01],
  ["Ocean wave speed", "ocean_wave_speed", "number", 0.0, 4.0, 0.05],
  ["Cloud shadow", "cloud_shadow"], ["Cloud highlight", "cloud_highlight"],
  ["Distant vegetation tint", "vegetation_tint"], ["Distant sand / stone tint", "shore_tint"],
 ],
 "rooftop_run": [
  ["Roof tint", "roof_tint"],
  ["City neon emission", "city_glow", "number", 0.0, 3.0, 0.05],
  ["Paved borders", "paved_borders", "bool"],
  ["Canal deep", "canal_deep"], ["Canal reflection", "canal_reflection"],
  ["Distant haze", "distant_haze"], ["Architecture tint", "architecture_tint"],
  ["Vegetation tint", "vegetation_tint"],
 ],
 "casino_night": [
  ["Housing tint", "housing_tint"], ["Decorative metal tint", "metal_tint"],
  ["Neon pink", "neon_pink"], ["Neon aqua", "neon_aqua"],
  ["Neon mint", "neon_mint"], ["Neon amber", "neon_amber"],
  ["Skyline tint", "skyline_tint"], ["Purple accent", "purple_accent"],
  ["Window gold", "window_gold"], ["Marquee", "marquee"],
  ["Warm spill light", "warm_spill"], ["Blue spill light", "blue_spill"],
 ],
 "ice_cap": [
  ["Snow tint", "snow_tint"], ["Solid ice tint", "ice_tint"], ["Mountain ridge tint", "ridge_tint"],
  ["Sky horizon", "ice_horizon"], ["Sky upper", "ice_upper"],
  ["Sky aurora glow", "ice_sky_glow"], ["Star tint", "star_tint"],
  ["Star intensity", "star_intensity", "number", 0.0, 3.0, 0.01],
  ["Frozen lake", "lake_base"], ["Lake aurora reflection", "lake_reflection"],
  ["Aurora primary", "aurora_primary"], ["Aurora secondary", "aurora_secondary"],
  ["Aurora tertiary", "aurora_tertiary"],
  ["Aurora strength", "aurora_strength", "number", 0.0, 3.0, 0.01],
  ["Crystal tint", "crystal_tint"],
 ],
 "aquarium_park": [
  ["Architecture tint", "architecture_tint"], ["Roof tint", "roof_tint"],
  ["Lagoon deep", "lagoon_deep"], ["Lagoon wave", "lagoon_wave"],
  ["Caustic glow", "caustic"], ["Water reflection", "water_reflection"],
  ["Lantern reflection", "lantern_reflection"], ["Glass base", "glass_base"],
  ["Glass glow tint", "glass_glow_tint"], ["Lantern paper", "lantern_paper"],
  ["Lantern emission", "lantern_emission"], ["Coral", "coral"],
  ["Aquatic accent tint", "aquatic_tint"],
  ["Left lantern spill", "lantern_left"], ["Right lantern spill", "lantern_right"],
 ],
}

# Only these shader uniforms participate. Raw vec3 colors intentionally retain
# the old shader's linear constants; the Lab converts color-picker sRGB once on
# apply. This avoids changing the authored image when introducing uniforms.
const SHADERS := {
 "crazy_gadget_sky": {"orbital_haze":"gadget_haze","limb_color":"gadget_limb"},
 "chaos_island_sky": {"horizon_color":"caldera_horizon", "upper_color":"caldera_upper", "cloud_color":"caldera_cloud", "eclipse":"eclipse"},
 "cryptic_castle_sky": {"ink_color": "castle_sky_ink", "ink_strength": "castle_sky_strength"},
 "green_hill_ocean": {"deep_color": "ocean_deep", "wave_color": "ocean_wave", "reflection_color": "ocean_reflection", "sun_color": "ocean_sun", "sun_reflection_strength": "ocean_sun_strength", "sun_reflection_width": "ocean_sun_width", "wave_speed": "ocean_wave_speed"},
 "green_hill_cloud": {"shadow_color": "cloud_shadow", "highlight_color": "cloud_highlight"},
 "rooftop_canal": {"deep_color": "canal_deep", "reflection_color": "canal_reflection"},
 "ice_sky": {"horizon_color": "ice_horizon", "upper_color": "ice_upper", "glow_color": "ice_sky_glow", "star_color": "star_tint", "star_intensity": "star_intensity"},
 "ice_lake": {"base_color": "lake_base", "reflection_color": "lake_reflection"},
 "ice_aurora": {"primary_color": "aurora_primary", "secondary_color": "aurora_secondary", "tertiary_color": "aurora_tertiary", "atmosphere_strength": "aurora_strength"},
 "ice_crystal": {"atmosphere_tint": "crystal_tint"},
 "aquarium_water": {"deep_color": "lagoon_deep", "wave_color": "lagoon_wave", "caustic_color": "caustic", "reflection_color": "water_reflection", "lantern_color": "lantern_reflection"},
 "aquarium_glass": {"base_color": "glass_base", "glow_tint": "glass_glow_tint"},
}

static func tag(target: Object, property: String, key: String, mode := "direct", extra: Dictionary = {}) -> void:
 # Resource.duplicate() can retain shared metadata dictionaries. Retagging a
 # scenery copy must not overwrite the source material's palette ownership.
 var bindings: Dictionary = target.get_meta("atmosphere_bindings", {}).duplicate(true)
 var binding := {"key": key, "mode": mode}
 binding.merge(extra)
 bindings[property] = binding
 target.set_meta("atmosphere_bindings", bindings)

static func color(material: BaseMaterial3D, key: String, mode := "direct") -> void:
 tag(material, "albedo_color", key, mode)
 if material.emission_enabled: tag(material, "emission", key, mode)

static func foliage(material: Material) -> void:
 material.set_meta("atmosphere_hue", "foliage")

static func is_foliage(material: Material) -> bool:
 if material.get_meta("atmosphere_hue", "") == "foliage": return true
 for binding: Dictionary in material.get_meta("atmosphere_bindings", {}).values():
  if binding.get("key") == "vegetation_tint": return true
 return false

const HARDWARE_FIELDS := [
 ["Gameplay emission", "hardware_glow", "number", 0.0, 2.0, 0.01],
 ["Rubber / casings", "hardware_rubber"],
 ["Faces / insets", "hardware_face"],
 ["Metal trim / stripes", "hardware_trim"],
 ["Markings / chevrons", "hardware_mark"],
 ["Bumper and spring stars", "hardware_star"],
 ["Flipper face", "hardware_paddle"],
 ["Hardware base", "hardware_base"],
 ["Mechanism accent", "mechanism_light"],
 ["Rail accent", "rail_accent"],
 # Preserve older Lab values on load/save. Without material bindings these
 # fields stay hidden and cannot override the shared hardware swatches.
 ["Mechanism body", "mechanism_body"],
 ["Mechanism trim", "mechanism_trim"],
 ["Spinner frame", "spinner_frame"],
 ["Spinner paddle", "spinner_paddle"],
 ["Spinner accent / inset", "spinner_accent"],
 ["Dash chassis", "dash_chassis"],
 ["Dash frame", "dash_frame"],
 ["Dash chevrons", "dash_chevrons"],
]

static func fields(theme: String) -> Array:
 var result: Array = []
 for field: Array in FIELDS.get(theme, []) + HARDWARE_FIELDS:
  var spec := field.duplicate()
  spec[1] = "palette/" + spec[1]
  if spec.size() == 2: spec.append("color")
  result.append(spec)
 return result
