extends RefCounted
## Authoring settings for Pocket Arcade's low terrace camera. Start with a
## private copy of each Rooftop atmosphere to retain its palette and weather.
const Variants = preload("res://scripts/atmosphere/variants.gd")
const THEME := "rooftop_run"

# The skyline begins about 10 units from the camera. The distant hills sit
# around 35 units away. Keep the two sides of the sky horizon continuous.
const LIGHTS := {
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

static func for_background(authored: Dictionary) -> Dictionary:
	var result := authored.duplicate(true)
	if not LIGHTS.has(authored.id):
		return result
	var light: Dictionary = LIGHTS[authored.id]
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
