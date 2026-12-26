extends RefCounted
## Layer the side camera's depth and sunlight adjustments over authored data in memory.
const SUNSETS := {"green_hill": "GH2", "rooftop_run": "empire_city"}

# The skyline begins about 10 units from the camera. The distant hills sit
# around 35 units away. Keep the two sides of the sky horizon continuous.
const ROOFTOP := {
 "default": {
  "sky": "0967c7", "horizon": "ffdaa2", "ground": "f7cba2", "curve": .067,
  "fog": "93b3df", "density": .88, "start": 9.2, "end": 35.0,
  "pitch": -38.0, "yaw": -38.0, "sun": "ffe0b0", "energy": 1.24, "ambient": .58,
 },
 "RR1": {
  "sky": "0878bf", "horizon": "ccfff4", "ground": "7ebbc7", "curve": .054,
  "fog": "84ced6", "density": .82, "start": 8.6, "end": 33.0,
  "pitch": -43.0, "yaw": 39.0, "sun": "fff1cf", "energy": 1.36, "ambient": .56,
 },
 "RR2": {
  "sky": "302e58", "horizon": "c1d9e8", "ground": "7785a0", "curve": .062,
  "fog": "828fad", "density": .91, "start": 7.8, "end": 28.0,
  "pitch": -29.0, "yaw": -51.0, "sun": "d3e6ff", "energy": .48, "ambient": .87,
 },
 "empire_city": {
  "sky": "833567", "horizon": "ffce7e", "ground": "c7745e", "curve": .072,
  "fog": "df8993", "density": .87, "start": 8.8, "end": 34.0,
  "pitch": -17.0, "yaw": -47.0, "sun": "ffb36a", "energy": 1.60, "ambient": .61,
 },
 "spagonia_night": {
  "sky": "131c65", "horizon": "bb95d8", "ground": "535997", "curve": .056,
  "fog": "655ca0", "density": .91, "start": 8.6, "end": 32.0,
  "pitch": -32.0, "yaw": 40.0, "sun": "a0baff", "energy": 1.05, "ambient": .54,
 },
 "speed_highway": {
  "sky": "040d2a", "horizon": "4499cf", "ground": "163876", "curve": .049,
  "fog": "276098", "density": .86, "start": 8.4, "end": 34.0,
  "pitch": -28.0, "yaw": -58.0, "sun": "80cdff", "energy": .96, "ambient": .48,
 },
}

static func for_board(theme: String, authored: Dictionary) -> Dictionary:
 var result := authored.duplicate(true)
 var values: Dictionary = result.values
 if theme == "green_hill" and authored.id == "GH2":
  values.merge({
   "sun_pitch": -2.6, "sun_yaw": -105.0,
   "env/ambient_light_energy": 0.88, "env/ambient_light_color": Color("fff1ed"),
   "sky/sky_curve": 0.42, "sky/sun_angle_max": 6.0,
   "palette/ocean_deep": Color("904866"), "palette/ocean_wave": Color("d77668"),
   "palette/ocean_reflection": Color("ffc984"), "palette/ocean_sun_width": 0.135,
   "palette/ocean_sun_strength": 0.75
  }, true)
 if theme != "rooftop_run" or not ROOFTOP.has(authored.id):
  var distant := {
   "stardust_speedway": "251839", "crazy_gadget": "212344", "egg_fleet": "759ec4",
   "ice_cap": "799ee0", "emerald_coast": "6fbecb", "cryptic_castle": "805466",
   "meridian_garden": "bdd5b2", "amber_archive": "dca976", "prism_foundry": "8bacc0"
  }
  var horizon: Color = values.get("sky/sky_horizon_color", values.get("env/fog_light_color", Color(distant.get(theme, "9cb5d3"))))
  var haze: Color = values.get("env/fog_light_color", horizon)
  if theme in ["meridian_garden", "prism_foundry", "amber_archive", "tapestry_heights"]:
   values["sky/sky_horizon_color"] = horizon
   values["sky/ground_bottom_color"] = horizon
   values["sky/sky_curve"] = 0.12
  values.merge({
   "sky/ground_horizon_color": horizon,
   "env/fog_enabled": true, "env/fog_mode": Environment.FOG_MODE_DEPTH,
   "env/fog_depth_begin": 9.0, "env/fog_depth_end": 39.0,
   "env/fog_density": 0.58 if theme in ["emerald_coast", "egg_fleet"] else 0.79, "env/fog_sky_affect": 0.0,
   "env/fog_light_color": haze.lerp(horizon, 0.38)
  }, true)
  return result
 var light: Dictionary = ROOFTOP[authored.id]
 result.values.merge({
  "sky/sky_top_color": Color(light.sky),
  "sky/sky_horizon_color": Color(light.horizon),
  "sky/ground_horizon_color": Color(light.horizon),
  "sky/ground_bottom_color": Color(light.ground),
  "sky/sky_curve": light.curve,
  "env/fog_enabled": true,
  "env/fog_mode": Environment.FOG_MODE_DEPTH,
  "env/fog_density": light.density,
  "env/fog_depth_begin": light.start,
  "env/fog_depth_end": light.end,
  "env/fog_light_color": Color(light.fog),
  "env/fog_sky_affect": 0.0,
  "env/ambient_light_energy": light.ambient,
  "sun_pitch": light.pitch,
  "sun_yaw": light.yaw,
  "sun/light_color": Color(light.sun),
  "sun/light_energy": light.energy,
 }, true)
 return result
