extends RefCounted
## Run Settings artwork. Keep these separate from the lighting recipes and the
## Lab catalogue. Each row describes the setting and three visible materials
## in the served Prototype view, excluding sky, HUD, pickups and characters.
const LOOKS := {
 "green_hill": {
  "default": ["Day", "57b717", "b56625", "572610"],
  "GH1": ["Day", "d3deee", "96a3b2", "91461f"],
  "GH2": ["Sunset", "8e9b23", "f37026", "6d331c"],
  "GH3": ["Sunset", "9f4827", "573475", "301e48"],
  "moonlit": ["Night", "2c874c", "80462a", "d5f564"],
  "hill_top": ["Day", "86ae1d", "60d3cb", "235959"],
 },
 "casino_night": {
  "default": ["Night", "103ab3", "e00932", "ffc14a"],
  "CN7": ["Night", "365435", "172b19", "f5f969"],
  "CN1": ["Indoors", "f5ac30", "643410", "ffeb94"],
  "CN2": ["Night", "06bde4", "f611da", "14ad47"],
  "CN3": ["Night", "073e8b", "b00a85", "48cdda"],
  "casino_park": ["Night", "e3280d", "5ae5ee", "ffc33d"],
 },
 "ice_cap": {
  "default": ["Day", "6bb8fc", "dcefff", "268bd8"],
  "IC2": ["Night", "5546df", "bcabff", "9f22b0"],
  "IC3": ["Night", "b6bae4", "6a75ae", "38405d"],
  "IC4": ["Day", "c8dbff", "fff2fd", "c000a1"],
  "IC6": ["Day", "60b2dc", "f7f3e8", "c86a26"],
  "cool_edge_night": ["Night", "598bb3", "95cde4", "284968"],
 },
 "rooftop_run": {
  "default": ["Day", "f0230b", "d4c4a4", "519815"],
  "RR1": ["Day", "0bc5ef", "eae1c8", "64b01e"],
  "RR2": ["Day", "565c63", "a19b90", "eab51e"],
  "empire_city": ["Sunset", "228673", "a56f69", "da923e"],
  "spagonia_night": ["Night", "744e58", "455773", "21531b"],
  "speed_highway": ["Night", "405d84", "162c48", "c5cf10"],
 },
 "aquarium_park": {
  "default": ["Indoors", "9cd3d1", "125c9c", "991f1b"],
  "AP6": ["Indoors", "9cb6c5", "006d88", "b6880e"],
  "AP7": ["Indoors", "8fdc58", "088100", "0d1b14"],
  "AP3": ["Indoors", "d0dadb", "2678a9", "922cca"],
  "dragon_road_night": ["Night", "68748b", "2d465f", "702f35"],
  "labyrinth": ["Indoors", "aedb69", "09667b", "d5af01"],
 },
 "egg_fleet": {
  "default": ["Day", "9fbedb", "e82621", "214891"],
  "EF1": ["Night", "5e5477", "562a76", "ff9c26"],
  "EF2": ["Night", "424c60", "7f2a40", "162739"],
  "EF6": ["Day", "aaa7a9", "f4f3f5", "e47938"],
  "egg_carrier": ["Sunset", "ae5b4e", "b5101f", "e09521"],
  "death_egg": ["Indoors", "5e71a3", "0cdcff", "141248"],
 },
 "emerald_coast": {
  "default": ["Day", "e5cdac", "6d9934", "867968"],
  "EC9": ["Night", "4b5559", "195021", "84b18a"],
  "kronos_misty_coast": ["Day", "94a65a", "51775f", "454b55"],
  "dusty_desert": ["Day", "fcb469", "c18f47", "a65924"],
  "misty_lake": ["Morning", "b6b77c", "648559", "86988b"],
  "burning_angel_island": ["Sunset", "b4a14e", "668309", "ce5c2f"],
 },
 "stardust_speedway": {
  "default": ["Night", "303e78", "66367d", "eac48e"],
  "past": ["Night", "587400", "6b413e", "f1ff3c"],
  "present": ["Night", "161186", "bd9121", "fff0aa"],
  "good_future": ["Night", "8135a7", "50736c", "fcefff"],
  "bad_future": ["Night", "28607a", "542b53", "8fcad5"],
  "mania_encore": ["Night", "32a58f", "592f4a", "effffd"],
 },
 "meridian_garden": {
  "default": ["Day", "bedfae", "30746e", "c89d6b"],
  "sky_sanctuary": ["Day", "e9dfc5", "409886", "e4a5a4"],
  "marble_garden": ["Morning", "bbb58f", "497c61", "bc9060"],
  "botanic_base": ["Day", "d1e7ce", "edc8da", "24746d"],
  "golden_equinox": ["Sunset", "d6a67d", "7a713c", "f2b650"],
  "clockwork_pyramid": ["Night", "776c8a", "21535b", "b38a7d"],
 },
 "prism_foundry": {
  "default": ["Day", "4b66ab", "b9f4f4", "c57d49"],
  "quartz_quadrant": ["Night", "814b9f", "6eb3d6", "c4afff"],
  "crystal_egg": ["Day", "a8b0a7", "eebed0", "68d6e5"],
  "evil_foundry": ["Sunset", "775044", "c27042", "b50b51"],
  "ultraviolet": ["Night", "504968", "867ad3", "34d3ed"],
  "opal_sunrise": ["Dawn", "b89698", "f4dfc8", "5abfcb"],
 },
 "amber_archive": {
  "default": ["Day", "efb582", "e68822", "4e74b4"],
  "dinosaur_jungle": ["Day", "c4d596", "699561", "d5872d"],
  "hidden_palace": ["Indoors", "a279d5", "834632", "55cdc1"],
  "sandopolis": ["Day", "eed4b4", "f0a527", "446293"],
  "fossil_frost": ["Morning", "bcdcf6", "75bbd5", "a2695b"],
  "amber_afterglow": ["Sunset", "b46a71", "9c4a21", "694552"],
 },
 "tapestry_heights": {
  "default": ["Day", "efe3c6", "654184", "c4254b"],
  "windy_valley": ["Day", "e1dfb2", "839e54", "5dc0be"],
  "kingdom_valley": ["Morning", "e0e1e2", "65a49b", "973a8e"],
  "sky_rail": ["Sunset", "f6c3af", "753d70", "e9b54b"],
  "toy_kingdom": ["Day", "eacdbb", "289f91", "d52aca"],
  "stormwoven": ["Day", "afc0df", "40495b", "784578"],
 },
 "cryptic_castle": {
  "default": ["Night", "a98078", "4b3835", "f3b853"],
  "hang_castle": ["Night", "a4a9d8", "535470", "deece7"],
  "mystic_mansion": ["Indoors", "736289", "bb44a5", "37d9d4"],
  "pumpkin_hill": ["Sunset", "c08e82", "644353", "ffac40"],
  "night_palace": ["Night", "c0d3ef", "656772", "fbf4ad"],
  "blood_moon_citadel": ["Night", "947375", "462533", "f43884"],
 },
 "chaos_island": {
  "default": ["Day", "565258", "a39687", "f34269"],
  "red_mountain": ["Sunset", "ad674e", "e79c64", "c12c42"],
  "lava_reef_2": ["Night", "534882", "6395ad", "a2ceff"],
  "flame_core": ["Indoors", "3e2d2e", "722e34", "f55227"],
  "sulfur_veil": ["Day", "807e66", "b1a88c", "ffa473"],
  "obsidian_eclipse": ["Night", "384459", "567288", "35e4fc"],
 },
 "crazy_gadget": {
  "default": ["Indoors", "61a68e", "a63222", "aece98"],
  "chemical_plant": ["Indoors", "4762a3", "e3b638", "e773d7"],
  "wacky_workbench_good_future": ["Indoors", "bbb5f2", "fff2c2", "d8678c"],
  "techno_base": ["Indoors", "2d466d", "5797bb", "ce8e43"],
  "mad_matrix": ["Indoors", "40304f", "ac4eb2", "63e1ba"],
  "overclocked": ["Indoors", "514c40", "9f6434", "f1c561"],
 },
 "crisis_city": {
  "default": ["Sunset", "483c47", "885841", "f36a25"],
  "westopolis": ["Night", "242139", "414a64", "ed361c"],
  "sunset_heights": ["Sunset", "585051", "9b826f", "fc7531"],
  "ashfall_morning": ["Morning", "706b65", "b9a58b", "3f4045"],
  "null_space": ["Night", "443855", "746191", "fc31d9"],
  "chaotic_inferno": ["Sunset", "4e291e", "97502a", "fc7b20"],
 },
}

# Each symbol uses a 24 px grid inside the same dark backing on both button states.
const SYMBOLS := {
 "Dawn": """
  <path fill="#ffb88a" d="M5 17a7 7 0 0 1 14 0Z"/>
  <path stroke="#ffb88a" d="M2 17h20M6 21h12M2 11l1.5 1M22 11l-1.5 1"/>
  <path stroke="#fff4dd" d="M9 6l3-3 3 3"/>""",
 "Morning": """
  <circle cx="14" cy="9" r="4.4" fill="#ffda45"/>
  <path stroke="#ffda45" d="M14 1v1.4M6.2 9h1.3M20.5 9H22M8.2 3.2l1.2 1.2M19.8 3.2l-1.2 1.2M20.5 14l-1.2-1.2"/>
  <path fill="#e2f5ff" d="M5 21a3.7 3.7 0 0 1 0-7.4 5 5 0 0 1 9.6 1A3.3 3.3 0 1 1 15.8 21Z"/>""",
 "Day": """
  <circle cx="12" cy="12" r="5.1" fill="#ffdf4c"/>
  <path stroke="#ffdf4c" d="M12 1.5V4M12 20v2.5M1.5 12H4M20 12h2.5M4.6 4.6l1.8 1.8M17.6 17.6l1.8 1.8M4.6 19.4l1.8-1.8M17.6 6.4l1.8-1.8"/>""",
 "Sunset": """
  <path fill="#ff8969" d="M5 17a7 7 0 0 1 14 0Z"/>
  <path stroke="#ff8969" d="M2 17h20M6 21h12M2 11l1.5 1M22 11l-1.5 1"/>
  <path stroke="#ffe0cf" d="M9 3l3 3 3-3"/>""",
 "Night": """
  <path fill="#c6c1ff" d="M10 2a10 10 0 1 0 12 12A9 9 0 0 1 10 2Z"/>
  <path fill="#f3f5ff" d="m18 2 1.3 3.6L23 7l-3.7 1.3L18 12l-1.3-3.7L13 7l3.7-1.4Z"/>""",
 "Indoors": """
  <path stroke="#8eeaff" stroke-width="2.4" d="M2 10l10-8 10 8M5 8v12h14V8"/>
  <path fill="#8eeaff" d="M9 12h6v8H9z"/>""",
}
const BADGE := """<svg xmlns="http://www.w3.org/2000/svg" width="104" height="30" viewBox="0 0 104 30">
 <g stroke="#0a162b" stroke-width="1.6" stroke-linejoin="round">
  <path fill="#%s" d="M1 28L7 2h18l-6 26Z"/>
  <path fill="#%s" d="M22 28L28 2h18l-6 26Z"/>
  <path fill="#%s" d="M43 28L49 2h18l-6 26Z"/>
 </g>
 <circle cx="89" cy="15" r="15" fill="#0a162b"/>
 <g transform="translate(77 3)" fill="none" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">%s</g>
</svg>"""
static var icons := {}

static func decorate(button: Button, theme: String, variant: String) -> void:
 var look: Array = LOOKS.get(theme, {}).get(variant, [])
 if look.is_empty(): return
 button.accessibility_description = look[0]
 var key := theme + "/" + variant
 if not icons.has(key):
  var image := Image.new()
  var svg := BADGE % [look[1], look[2], look[3], SYMBOLS[look[0]]]
  if image.load_svg_from_string(svg, 2.0) != OK: return
  var texture := ImageTexture.create_from_image(image)
  texture.set_size_override(Vector2i(80, 24))
  icons[key] = texture
 button.icon = icons[key]
