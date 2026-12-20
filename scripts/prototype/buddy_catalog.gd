extends RefCounted
## Portrait source and gameplay tuning are separate. All effects are pinball adaptations.
const PORTRAITS := "res://assets/ui/buddies/rumble_party/"
const SOURCE_GAME := "Sonic Rumble Party"
# The source table leaves RC Fighter Jet blank. Its gameplay tier is provisional.
const SOURCE_RARITIES := {
 "hero_chaos": "Legendary", "dark_chaos": "Legendary", "rc_tornado": "",
 "knuckles_omochao": "Epic", "sonic_omochao": "Epic", "tails_omochao": "Epic",
 "rc_ufo": "Epic", "wizard_chao": "Epic",
 "omochao": "Rare", "orca": "Rare", "chao": "Rare", "cheese": "Rare",
 "hero_chao": "Rare", "dark_chao": "Rare", "yacker": "Rare", "yellow_wisp": "Rare",
 "pink_wisp": "Rare", "blue_wisp": "Rare", "orange_wisp": "Rare", "jade_wisp": "Rare",
 "flicky": "Rare", "clucky": "Rare", "pecky": "Rare", "picky": "Rare",
 "ricky": "Rare", "koco": "Rare", "egg_golem": "Rare",
 "froggy": "Epic", "lock_on_cartridge": "Epic", "chip": "Epic", "shahra": "Epic",
 "mini_mother_wisp": "Epic", "dooms_eye": "Epic", "orbot": "Epic", "cubot": "Epic",
 "hero_koco": "Epic", "tornado": "Epic", "tornado_2": "Epic", "egg_carrier": "Epic",
 "death_egg": "Epic", "dreamcast": "Legendary", "caliburn": "Legendary",
 "master_king_koco": "Legendary", "mini_ark": "Legendary",
 "chocola": "Rare", "red_wisp": "Rare", "cyan_wisp": "Rare", "pixel_chao": "Rare",
 "game_gear": "Epic", "light_chaos_chao": "Legendary",
 "magic_lamp": "Rare", "merlina": "Legendary"
}
const DRAW_WEIGHTS := {"Common": 50, "Rare": 30, "Epic": 16, "Legendary": 4}
# Match the roster to the slot weights at the nearest whole Buddy per tier.
# Unlisted Buddies keep their source rarity. No effect or upgrade changes tier.
const GAMEPLAY_OVERRIDES := {
 "omochao": "Common", "orca": "Common", "chao": "Common", "cheese": "Common", "yacker": "Common",
 "yellow_wisp": "Common", "pink_wisp": "Common", "blue_wisp": "Common", "orange_wisp": "Common",
 "flicky": "Common", "clucky": "Common", "pecky": "Common", "ricky": "Common", "koco": "Common",
 "egg_golem": "Common", "froggy": "Common", "mini_mother_wisp": "Common", "orbot": "Common",
 "cubot": "Common", "tornado": "Common", "tornado_2": "Common", "egg_carrier": "Common",
 "chocola": "Common", "red_wisp": "Common", "cyan_wisp": "Common", "pixel_chao": "Common",
 "rc_tornado": "Rare", "sonic_omochao": "Rare", "tails_omochao": "Rare", "knuckles_omochao": "Rare",
 "wizard_chao": "Rare", "rc_ufo": "Rare", "game_gear": "Rare", "shahra": "Rare", "hero_koco": "Rare",
 "caliburn": "Rare", "mini_ark": "Rare",
 "hero_chaos": "Epic", "dark_chaos": "Epic", "light_chaos_chao": "Epic", "dreamcast": "Epic",
}
const CATEGORIES := {"physical_ring": "Rings", "bumper": "Bumpers", "enemy": "Enemies", "gimmick": "Gimmicks"}
const ALTERNATIVES := {
 "hero_chaos": "chao", "chao": "hero_chaos", "dark_chaos": "dooms_eye", "dooms_eye": "dark_chaos",
}
const BASE_ENTRIES := {
 "chip": {"name": "Chip", "requires": "challenge", "max_level": 1, "persistent": true, "effects": [{"id": "rescue", "values": [1]}], "descriptions": ["Once per run, Chip comes to the rescue when you lose your last Ball."]},
 "dark_chao": {"name": "Dark Chao", "requires": "enemy", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["enemy"], "values": [0.25, 0.50]}, {"id": "enemy_rings", "values": [1, 2]}], "descriptions": ["Each enemy you defeat earns 25% more points and 1 virtual Ring.", "Each enemy you defeat earns 50% more points and 2 virtual Rings."]},
 "dark_chaos": {"name": "Dark Chaos Chao", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["*"], "values": [0.08, 0.16]}, {"id": "starting_balls", "values": [-1, -1]}], "descriptions": ["Get an 8% score bonus. In Challenge, start each Act with one fewer Ball.", "Get a 16% score bonus. You still start each Act with just one fewer Ball in Challenge."]},
 "hero_chaos": {"name": "Hero Chaos Chao", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["*"], "values": [0.02, 0.04], "clean": [0.04, 0.08]}], "descriptions": ["Start each Act with a 6% score bonus. Lose a Ball and it drops to 2%.", "Start each Act with a 12% score bonus. Lose a Ball and it drops to 4%."]},
 "knuckles_omochao": {"name": "Knuckles Omochao", "requires": "bumper", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["bumper"], "values": [0.25, 0.50]}], "descriptions": ["Bumper hits earn 25% more points, even when you use a Special.", "Bumper hits earn 50% more points, even when you use a Special."]},
 "rc_tornado": {"name": "RC Fighter Jet", "requires": "challenge", "max_level": 1, "persistent": false, "effects": [{"id": "next_act_balls", "values": [1]}], "descriptions": ["Start the next Act with an extra Ball."]},
 "rc_ufo": {"name": "RC Spaceship", "requires": "ring", "max_level": 2, "persistent": true, "effects": [{"id": "physical_ring_cadence", "every": 4, "values": [1, 2], "charge": [4, 8]}], "descriptions": ["Every 4 physical Rings give you 1 virtual Ring and 4 charge.", "Every 4 physical Rings give you 2 virtual Rings and 8 charge."]},
 "sonic_omochao": {"name": "Sonic Omochao", "max_level": 2, "persistent": true, "effects": [{"id": "physics", "values": [{"rolling_acceleration": 1.10, "max_rolling_speed": 1.08, "max_downward_speed": 1.02}, {"rolling_acceleration": 1.20, "max_rolling_speed": 1.16, "max_downward_speed": 1.04}]}], "descriptions": ["Pick up speed 10% faster. Your top rolling speed rises by 8% and your fall speed limit by 2%.", "Pick up speed 20% faster. Your top rolling speed rises by 16% and your fall speed limit by 4%."]},
 "tails_omochao": {"name": "Tails Omochao", "max_level": 2, "persistent": true, "effects": [{"id": "physics", "values": [{"gravity_scale": 0.92, "max_downward_speed": 0.94}, {"gravity_scale": 0.84, "max_downward_speed": 0.88}]}], "descriptions": ["Gravity pulls 8% less and your fall speed limit drops by 6%.", "Gravity pulls 16% less and your fall speed limit drops by 12%."]},
 "wizard_chao": {"name": "Magician Chao", "requires": "completion", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["ring_rack", "switch_bank", "spinner_goal", "lane_set"], "values": [0.25, 0.50]}], "descriptions": ["Earn 25% more for finishing Bonus Racks, Switch Banks, Spinner Goals and Lane Sets.", "Earn 50% more for finishing Bonus Racks, Switch Banks, Spinner Goals and Lane Sets."]},
 "yacker": {"name": "Yacker", "requires": "ring", "max_level": 2, "persistent": true, "effects": [{"id": "physics", "values": [{"ring_magnet_radius": 1.25}, {"ring_magnet_radius": 1.50}]}], "descriptions": ["Your Ring magnet reaches 25% farther.", "Your Ring magnet reaches 50% farther."]},
 # The Rumble Party shortlist uses the proposed pinball effects. Keep event rewards at one level.
 "froggy": {"name": "Froggy", "requires": "lane", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["lane"], "values": [0.20, 0.40]}], "descriptions": ["Earn 20% more on lanes. Find Big fishing each Act. Playing as Big? Look for Froggy!", "Earn 40% more on lanes. Find Big fishing each Act. Playing as Big? Look for Froggy!"]},
 "omochao": {"name": "Omochao", "requires": "switch", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["switch"], "source": "switch", "values": [0.15, 0.30]}], "descriptions": ["Floor and wall switches earn 15% more points.", "Floor and wall switches earn 30% more points."]},
 "lock_on_cartridge": {"name": "Lock-On Cartridge", "max_level": 1, "persistent": true, "effects": [{"id": "copy"}], "descriptions": ["Copy a Buddy’s fixed score bonus at its current level. You can’t copy a bonus that costs a Ball."]},
 "dreamcast": {"name": "Dreamcast", "max_level": 1, "persistent": true, "effects": [{"id": "amplify", "values": [0.25]}], "descriptions": ["Make fixed score bonuses 25% stronger. A 20% bonus becomes 25%."]},
 "shahra": {"name": "Shahra", "max_level": 1, "persistent": false, "effects": [{"id": "special_refund", "values": [50]}], "descriptions": ["Next Act, get 50 charge back the first time you use your Special."]},
 "caliburn": {"name": "Caliburn", "requires": "impact", "max_level": 1, "persistent": true, "effects": [{"id": "first_impact", "values": [150]}], "descriptions": ["Your first Special hit each Act earns 150 extra points."]},
 "master_king_koco": {"name": "Master King Koco", "requires": "bumper", "max_level": 1, "persistent": true, "effects": [{"id": "act_growth", "start": 0.10, "values": [0.05], "cap": 0.35}], "descriptions": ["Bumpers start at +10%. Each Act you clear with this Buddy adds 5 percentage points, up to 35%."]},
 "mini_mother_wisp": {"name": "Mini Mother Wisp", "requires": "link", "max_level": 1, "persistent": true, "effects": [{"id": "link_charge", "values": [10]}], "descriptions": ["Your first Ring Link each Act gives you 10 charge. Keep any overflow for your next Special this Act."]},
 "dooms_eye": {"name": "Doom's Eye", "requires": "challenge", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["*"], "values": [0.10, 0.20]}, {"id": "starting_balls", "values": [-1, -1]}], "descriptions": ["Get a 10% score bonus. In Challenge, start each Act with one fewer Ball.", "Get a 20% score bonus. You still start each Act with just one fewer Ball in Challenge."]},
 "orbot": {"name": "Orbot", "requires": "spinner_tick", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["spinner_tick"], "values": [0.25, 0.50]}], "descriptions": ["Earn 25% more points for each half-turn of a spinner.", "Earn 50% more points for each half-turn of a spinner."]},
 "cubot": {"name": "Cubot", "requires": "four_switches", "max_level": 1, "persistent": true, "effects": [{"id": "distinct_switches", "every": 4, "values": [80]}], "descriptions": ["Hit 4 different floor or wall switches in one Act for 80 points. Each new group of 4 pays again."]},
 "orca": {"name": "Orca", "requires": "last_ball_bumper", "max_level": 1, "persistent": true, "effects": [{"id": "last_ball_bumper", "values": [0.25]}], "descriptions": ["On your last Ball, each new bumper in your combo earns 25% more points."]},
 "chao": {"name": "Chao", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["*"], "values": [0.03, 0.06]}], "descriptions": ["Get a 3% score bonus on everything.", "Get a 6% score bonus on everything."]},
 "cheese": {"name": "Cheese", "requires": "ring_rack", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["ring_rack"], "values": [0.20, 0.40]}], "descriptions": ["Earn 20% more points when you clear a Bonus Rack.", "Earn 40% more points when you clear a Bonus Rack."]},
 "hero_chao": {"name": "Hero Chao", "requires": "later_challenge", "max_level": 1, "persistent": true, "effects": [{"id": "clean_act", "values": [1]}], "descriptions": ["Clear an Act without losing a Ball and start the next one with an extra Ball. Once per run."]},
 "yellow_wisp": {"name": "Yellow Wisp", "requires": "loop", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["loop"], "values": [0.25, 0.50]}], "descriptions": ["Ride a loop all the way around for 25% more points.", "Ride a loop all the way around for 50% more points."]},
 "pink_wisp": {"name": "Pink Wisp", "requires": "rail", "max_level": 1, "persistent": true, "effects": [{"id": "rail_time", "values": [1.0]}], "descriptions": ["Your first rail finish with a combo each Act gives you 1 extra second to keep it going."]},
 "blue_wisp": {"name": "Blue Wisp", "requires": "drop_bank", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["switch_bank"], "source": "drop_bank", "values": [0.25, 0.50]}], "descriptions": ["Finish a Drop Target Bank for 25% more points.", "Finish a Drop Target Bank for 50% more points."]},
 "orange_wisp": {"name": "Orange Wisp", "requires": "spring", "max_level": 1, "persistent": true, "effects": [{"id": "spring_charge", "values": [12]}], "descriptions": ["The first spring you hit each Act gives you 12 charge. Keep any overflow for your next Special this Act."]},
 "jade_wisp": {"name": "Jade Wisp", "requires": "challenge", "max_level": 1, "persistent": true, "effects": [{"id": "refund"}], "descriptions": ["Lose a Ball before you reach the Act target? You get it back once per run."]},
 "flicky": {"name": "Flicky", "requires": "ring", "max_level": 2, "persistent": true, "effects": [{"id": "physical_ring_cadence", "every": 5, "values": [1, 2], "points": [25, 50]}], "descriptions": ["Every 5 physical Rings give you 1 virtual Ring and 25 points.", "Every 5 physical Rings give you 2 virtual Rings and 50 points."]},
 "clucky": {"name": "Clucky", "requires": "three_bumpers", "max_level": 1, "persistent": true, "effects": [{"id": "distinct_bumpers", "every": 3, "values": [50]}], "descriptions": ["Hit 3 different bumpers in one Act for 50 points. Each new group of 3 pays again."]},
 "pecky": {"name": "Pecky", "requires": "spinner_goal", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["spinner_goal"], "values": [0.20, 0.40]}], "descriptions": ["Reach a Spinner Goal for 20% more points.", "Reach a Spinner Goal for 40% more points."]},
 "picky": {"name": "Picky", "requires": "three_racks", "max_level": 1, "persistent": true, "effects": [{"id": "rack_growth", "every": 3, "values": [0.02]}], "descriptions": ["Clear 3 different Bonus Racks to earn a 2% score bonus for the rest of the run."]},
 "ricky": {"name": "Ricky", "requires": "link", "max_level": 1, "persistent": true, "effects": [{"id": "first_link", "values": [90]}], "descriptions": ["Your first Ring Link each Act earns 90 extra points."]},
 "koco": {"name": "Koco", "requires": "lane_set", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["lane_set"], "values": [0.25, 0.50]}], "descriptions": ["Finish a Lane Set for 25% more points.", "Finish a Lane Set for 50% more points."]},
 "hero_koco": {"name": "Hero Koco", "requires": "ring", "max_level": 1, "persistent": true, "effects": [{"id": "special_growth", "every": 2, "values": [0.05], "cap": 0.20}], "descriptions": ["Every 2 Specials make physical Rings worth 5% more, up to a 20% bonus."]},
 "tornado": {"name": "Tornado", "requires": "rail", "max_level": 1, "persistent": true, "effects": [{"id": "rail_builder", "values": [100]}], "descriptions": ["Finish a rail, then hit a combo builder for 100 extra points. Once per Act."]},
 "tornado_2": {"name": "Tornado 2", "requires": "tier_four", "max_level": 1, "persistent": true, "effects": [{"id": "tier_charge", "values": [15]}], "descriptions": ["Reach a ×4 combo for the first time each Act to get 15 charge. Keep any overflow for your next Special this Act."]},
 "egg_golem": {"name": "Egg Golem", "requires": "switch_bank", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["switch_bank"], "values": [0.25, 0.50]}], "descriptions": ["Finish a Switch Bank for 25% more points. Drop Target Banks count too.", "Finish a Switch Bank for 50% more points. Drop Target Banks count too."]},
 "mini_ark": {"name": "Mini ARK", "requires": "max_enemy", "max_level": 1, "persistent": true, "effects": [{"id": "first_max_enemy", "values": [300]}], "descriptions": ["Each Act, defeat an enemy at ×4 for 300 extra points. Only the first one counts."]},
 "egg_carrier": {"name": "Egg Carrier", "requires": "score_chute", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["score_chute"], "values": [0.20, 0.40]}], "descriptions": ["Each bar you cross in a Score Chute earns 20% more points.", "Each bar you cross in a Score Chute earns 40% more points."]},
 "death_egg": {"name": "Death Egg", "max_level": 1, "persistent": true, "effects": [{"id": "category", "values": [0.35], "penalty": -0.10}], "descriptions": ["Pick a category. Earn 35% more points in it and 10% less in the other three."]},
 "chocola": {"name": "Chocola", "requires": "ring_bumper", "max_level": 2, "persistent": true, "effects": [{"id": "ring_bumper", "values": [30, 60]}], "descriptions": ["Pick up a physical Ring for 30 extra points on your next bumper. Hold one bonus at a time.", "Pick up a physical Ring for 60 extra points on your next bumper. Hold one bonus at a time."]},
 "red_wisp": {"name": "Red Wisp", "requires": "enemy", "max_level": 2, "persistent": true, "effects": [{"id": "enemy_charge", "values": [6, 12]}], "descriptions": ["Each enemy you defeat gives you 6 Special charge.", "Each enemy you defeat gives you 12 Special charge."]},
 "cyan_wisp": {"name": "Cyan Wisp", "requires": "link", "max_level": 1, "persistent": true, "effects": [{"id": "link_time", "values": [1.0]}], "descriptions": ["Each Ring Link gives you 1 extra second to keep your combo going."]},
 "pixel_chao": {"name": "Pixel Chao", "requires": "tier_two", "max_level": 1, "persistent": true, "effects": [{"id": "tier_points", "values": [20]}], "descriptions": ["Earn 40, 60 and 80 points on your first combo builder at ×2, ×3 and ×4 each Act."]},
 "game_gear": {"name": "Game Gear", "requires": "ring", "max_level": 1, "persistent": true, "effects": [{"id": "special_rings", "rings": 3, "values": [50]}], "descriptions": ["Each Special powers up 3 physical Rings this Act. Collect them for 50 extra points each."]},
 "light_chaos_chao": {"name": "Light Chaos Chao", "requires": "ring_bumper_enemy", "max_level": 1, "persistent": true, "effects": [{"id": "trio", "values": [200]}], "descriptions": ["Collect a physical Ring, hit a bumper and defeat an enemy in any order. Each set earns 200 points this Act."]},
 "magic_lamp": {"name": "Magic Lamp", "requires": "future_pick", "max_level": 1, "persistent": false, "effects": [{"id": "extra_slots", "values": [1]}], "descriptions": ["Wish for 1 extra Buddy slot for the rest of this run. The lamp takes no slot."]},
 "merlina": {"name": "Merlina", "requires": "future_pick", "max_level": 1, "persistent": false, "effects": [{"id": "extra_slots", "values": [2]}], "descriptions": ["Merlina summons 2 extra Buddy slots for the rest of this run. She takes no slot."]}
}

const Pilot = preload("res://scripts/prototype/buddy_pilot.gd")
static var pilot_enabled := Pilot.enabled()
static var exclusions := {}
static var ENTRIES: Dictionary = _build_entries()
static var _sources := {}

static func _build_entries() -> Dictionary:
 for id: String in ALTERNATIVES: exclusions[id] = [ALTERNATIVES[id]]
 return Pilot.expand(BASE_ENTRIES, exclusions) if pilot_enabled else BASE_ENTRIES

static func portrait_path(id: String) -> String:
 if pilot_enabled and ENTRIES[id].get("pilot", false): return Pilot.PORTRAITS + id + ".png"
 return PORTRAITS + id + ".png"

static func gameplay_rarity(id: String) -> String:
 if pilot_enabled and ENTRIES[id].get("pilot", false): return ENTRIES[id].rarity
 return GAMEPLAY_OVERRIDES.get(id, SOURCE_RARITIES[id])

static func extra_slots(id: String) -> int:
 var effect: Dictionary = ENTRIES[id].effects[0]
 return int(effect.values[0]) if effect.id == "extra_slots" else 0

static func definition(id: String) -> Dictionary:
 if not ENTRIES.has(id): return {}
 if _sources.is_empty() and FileAccess.file_exists(PORTRAITS + "sources.json"):
  _sources = JSON.parse_string(FileAccess.get_file_as_string(PORTRAITS + "sources.json"))
 var item: Dictionary = ENTRIES[id].duplicate(true)
 item.merge({"id": id, "display_name": item.name, "source_game": SOURCE_GAME,
  "art_path": portrait_path(id), "source_art_url": _sources.get(id, {}).get("asset_url", ""),
  "source_rarity": SOURCE_RARITIES.get(id, ""), "rarity": gameplay_rarity(id),
  "extra_slots": extra_slots(id), "consumable": not item.persistent and extra_slots(id) == 0})
 return item
