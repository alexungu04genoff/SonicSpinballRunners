extends RefCounted
## One promotion decision per theme. Diagnostic selection never writes preferences.
const IDS := preload("res://scripts/themes/theme_roster.gd").DEFAULT_IDS
const THEMES := IDS
# Keep the five-way comparison roster separate from the additional scenery
# that uses only the native motion clock.
const SCENERY_IDS := IDS + ["emerald_coast", "egg_fleet", "space_colony_ark"]
const PRODUCTION := {"green_hill":"C", "casino_night":"B", "ice_cap":"C", "rooftop_run":"C", "aquarium_park":"C"}
const TIERS := ["NATIVE", "STATIC", "SIGNATURE", "FULL"]
const SYSTEMS := {
 "green_hill_ocean":"green_hill", "green_hill_cloud":"green_hill",
 "rooftop_canal":"rooftop_run",
 "ice_aurora":"ice_cap", "ice_lake":"ice_cap", "ice_snow":"ice_cap",
 "aquarium_water":"aquarium_park"
}
const CONCEPTS := {
 "green_hill":["Current ocean and Flickies", "Bounded cloud travel", "Broad coastal tide"],
 "rooftop_run":["Current canal reflection", "Architectural clock hands", "Distant balloon drift"],
 "casino_night":["Current static theatrical scenery", "Staggered sign illumination", "Mechanical rotating signs"],
 "ice_cap":["Current aurora, snow and frozen lake", "Current retained; no additional motion", "Current retained; no additional motion"],
 "aquarium_park":["Current animated water", "Broad water caustic travel", "Bounded tank-fish route"]
}

static func description(theme: String, candidate := "C") -> String:
 return str(CONCEPTS.get(theme, ["Excluded", "Excluded", "Excluded"])[["C", "A", "B"].find(candidate)]) if candidate in ["C", "A", "B"] else "Invalid candidate"

static func shader_id(material: Material) -> String:
 if not material is ShaderMaterial or material.shader == null: return ""
 var path: String = material.shader.get_meta("atmosphere_source_path", material.shader.resource_path)
 return str(material.get_meta("atmosphere_shader_id", path.get_file().get_basename()))

static func primary(theme: String, candidate: String, system: String) -> bool:
 match theme:
  "green_hill": return system == "green_hill_ocean"
  "rooftop_run": return system == "rooftop_canal" if candidate == "C" else system == "binding"
  "casino_night": return system == "binding"
  "ice_cap": return system == "ice_aurora"
  "aquarium_park": return system == "binding" if candidate == "B" else system == "aquarium_water"
 return false

static func binding_error(value: Variant) -> String:
 if not value is Dictionary: return "Theme Motion binding must be a dictionary."
 if value.get("kind", "") not in ["rotate", "drift", "signal", "sway"]: return "Unknown Theme Motion binding kind."
 if value.get("candidate", "") not in ["A", "B", "C"]: return "Theme Motion binding needs candidate A, B or C."
 var period: Variant = value.get("period", 0.0)
 var amplitude: Variant = value.get("amplitude", 0.0)
 var phase: Variant = value.get("phase", 0.0)
 if not (period is float or period is int) or not is_finite(float(period)) or float(period) <= 0.0: return "Theme Motion period must be finite and positive."
 if not (amplitude is float or amplitude is int) or not is_finite(float(amplitude)): return "Theme Motion amplitude must be finite."
 if not (phase is float or phase is int) or not is_finite(float(phase)): return "Theme Motion phase must be finite."
 if value.kind != "signal":
  var axis: Variant = value.get("axis")
  if not axis is Vector3 or not axis.is_finite() or axis.length_squared() < 0.000001: return "Theme Motion axis must be a finite nonzero vector."
 return ""
