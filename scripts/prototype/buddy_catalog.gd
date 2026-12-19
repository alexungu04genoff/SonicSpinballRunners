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
 "master_king_koco": "Legendary", "mini_ark": "Legendary"
}
const DRAW_WEIGHTS := {"Common": 50, "Rare": 30, "Epic": 16, "Legendary": 4}
const GAMEPLAY_OVERRIDES := {
 "rc_tornado": "Rare",
 "chao": "Common", "yacker": "Common", "flicky": "Common", "clucky": "Common", "ricky": "Common",
 "omochao": "Common", "orange_wisp": "Common", "pecky": "Common", "yellow_wisp": "Common", "koco": "Common",
}
const CATEGORIES := {"physical_ring": "Rings", "bumper": "Bumpers", "enemy": "Enemies", "gimmick": "Gimmicks"}
const ALTERNATIVES := {
 "hero_chaos": "chao", "chao": "hero_chaos", "dark_chaos": "dooms_eye", "dooms_eye": "dark_chaos",
}
const ENTRIES := {
 "chip": {"name": "Chip", "requires": "challenge", "max_level": 1, "persistent": true, "effects": [{"id": "rescue", "values": [1]}], "descriptions": ["Once per run: rescue your final lost Ball.\nGrants 1 emergency Ball in the current Act."]},
 "dark_chao": {"name": "Dark Chao", "requires": "enemy", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["enemy"], "values": [0.25, 0.50]}, {"id": "enemy_rings", "values": [1, 2]}], "descriptions": ["+25% enemy score; +1 virtual Ring per enemy.", "+50% enemy score; +2 virtual Rings per enemy."]},
 "dark_chaos": {"name": "Dark Chaos Chao", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["*"], "values": [0.08, 0.16]}, {"id": "starting_balls", "values": [-1, -1]}], "descriptions": ["+8% all score. −1 starting Ball per Act.\nMinimum 1; Practice ignores the penalty.", "+16% all score. Still only −1 Ball per Act.\nMinimum 1; Practice ignores the penalty."]},
 "hero_chaos": {"name": "Hero Chaos Chao", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["*"], "values": [0.02, 0.04], "clean": [0.04, 0.08]}], "descriptions": ["+6% all score until the first Ball loss each Act, then +2%.", "+12% all score until the first Ball loss each Act, then +4%."]},
 "knuckles_omochao": {"name": "Knuckles Omochao", "requires": "bumper", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["bumper"], "values": [0.25, 0.50]}], "descriptions": ["+25% Bumper score, after combo and Special.", "+50% Bumper score, after combo and Special."]},
 "rc_tornado": {"name": "RC Fighter Jet", "requires": "challenge", "max_level": 1, "persistent": false, "effects": [{"id": "next_act_balls", "values": [1]}], "descriptions": ["+1 starting Ball for the next Act only.\nOne-shot reward; uses no persistent slot."]},
 "rc_ufo": {"name": "RC Spaceship", "requires": "ring", "max_level": 2, "persistent": true, "effects": [{"id": "physical_ring_cadence", "every": 4, "values": [1, 2], "charge": [4, 8]}], "descriptions": ["Every 4 physical Rings grant 1 virtual Ring and 4 base Special charge.", "Every 4 physical Rings grant 2 virtual Rings and 8 base Special charge."]},
 "sonic_omochao": {"name": "Sonic Omochao", "max_level": 2, "persistent": true, "effects": [{"id": "physics", "values": [{"rolling_acceleration": 1.10, "max_rolling_speed": 1.08, "max_downward_speed": 1.02}, {"rolling_acceleration": 1.20, "max_rolling_speed": 1.16, "max_downward_speed": 1.04}]}], "descriptions": ["Speed+: rolling acceleration +10%, rolling cap +8%.\nDownward cap +2%.", "Speed+: rolling acceleration +20%, rolling cap +16%.\nDownward cap +4%."]},
 "tails_omochao": {"name": "Tails Omochao", "max_level": 2, "persistent": true, "effects": [{"id": "physics", "values": [{"gravity_scale": 0.92, "max_downward_speed": 0.94}, {"gravity_scale": 0.84, "max_downward_speed": 0.88}]}], "descriptions": ["Float+: gravity −8%, downward cap −6%.\nBall mass stays unchanged.", "Float+: gravity −16%, downward cap −12%.\nBall mass stays unchanged."]},
 "wizard_chao": {"name": "Magician Chao", "requires": "completion", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["ring_rack", "switch_bank", "spinner_goal", "lane_set"], "values": [0.25, 0.50]}], "descriptions": ["+25% completion score: Bonus Racks, Switch Banks,\nSpinner Goals and Lane Sets.", "+50% completion score: Bonus Racks, Switch Banks,\nSpinner Goals and Lane Sets."]},
 "yacker": {"name": "Yacker", "requires": "ring", "max_level": 2, "persistent": true, "effects": [{"id": "physics", "values": [{"ring_magnet_radius": 1.25}, {"ring_magnet_radius": 1.50}]}], "descriptions": ["Magnet+: +25% Ring magnet radius.", "Magnet+: +50% Ring magnet radius."]},
 # The Rumble Party shortlist uses the proposed pinball effects. Keep event rewards at one level.
 "froggy": {"name": "Froggy", "requires": "lane", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["lane"], "values": [0.20, 0.40]}], "descriptions": ["+20% on individual lanes.", "+40% on individual lanes."]},
 "omochao": {"name": "Omochao", "requires": "switch", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["switch"], "source": "switch", "values": [0.15, 0.30]}], "descriptions": ["+15% on floor and wall switches.", "+30% on floor and wall switches."]},
 "lock_on_cartridge": {"name": "Lock-On Cartridge", "max_level": 1, "persistent": true, "effects": [{"id": "copy"}], "descriptions": ["Copy a fixed score bonus at its current level.\nBonuses that cost a Ball cannot be copied."]},
 "dreamcast": {"name": "Dreamcast", "max_level": 1, "persistent": true, "effects": [{"id": "amplify", "values": [0.25]}], "descriptions": ["Boost fixed Buddy score rates by 25% before rounding."]},
 "shahra": {"name": "Shahra", "max_level": 1, "persistent": false, "effects": [{"id": "special_refund", "values": [50]}], "descriptions": ["Next Act only. Your first Special refunds 50 charge."]},
 "caliburn": {"name": "Caliburn", "requires": "impact", "max_level": 1, "persistent": true, "effects": [{"id": "first_impact", "values": [150]}], "descriptions": ["+150 on the first Special impact each Act."]},
 "master_king_koco": {"name": "Master King Koco", "requires": "bumper", "max_level": 1, "persistent": true, "effects": [{"id": "act_growth", "start": 0.10, "values": [0.05], "cap": 0.35}], "descriptions": ["Start at +10% Bumper score. Gain 5 percentage points per equipped clear, up to +35%."]},
 "mini_mother_wisp": {"name": "Mini Mother Wisp", "requires": "link", "max_level": 1, "persistent": true, "effects": [{"id": "link_charge", "values": [10]}], "descriptions": ["First Ring Link each Act grants 10 charge. Excess returns after your next Special this Act."]},
 "dooms_eye": {"name": "Doom's Eye", "requires": "challenge", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["*"], "values": [0.10, 0.20]}, {"id": "starting_balls", "values": [-1, -1]}], "descriptions": ["+10% all score. Start each Act with one fewer Ball.", "+20% all score. Still only one fewer Ball per Act."]},
 "orbot": {"name": "Orbot", "requires": "spinner_tick", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["spinner_tick"], "values": [0.25, 0.50]}], "descriptions": ["+25% on each spinner half-turn.", "+50% on each spinner half-turn."]},
 "cubot": {"name": "Cubot", "requires": "four_switches", "max_level": 1, "persistent": true, "effects": [{"id": "distinct_switches", "every": 4, "values": [80]}], "descriptions": ["+80 every four distinct floor or wall switches per Act."]},
 "orca": {"name": "Orca", "requires": "last_ball_bumper", "max_level": 1, "persistent": true, "effects": [{"id": "last_ball_bumper", "values": [0.25]}], "descriptions": ["On your last Ball, +25% per new Bumper in a combo."]},
 "chao": {"name": "Chao", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["*"], "values": [0.03, 0.06]}], "descriptions": ["+3% all score.", "+6% all score."]},
 "cheese": {"name": "Cheese", "requires": "ring_rack", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["ring_rack"], "values": [0.20, 0.40]}], "descriptions": ["+20% on completed Bonus Racks.", "+40% on completed Bonus Racks."]},
 "hero_chao": {"name": "Hero Chao", "requires": "later_challenge", "max_level": 1, "persistent": true, "effects": [{"id": "clean_act", "values": [1]}], "descriptions": ["Clear an Act without losing a Ball for +1 Ball next Act, once per run."]},
 "yellow_wisp": {"name": "Yellow Wisp", "requires": "loop", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["loop"], "values": [0.25, 0.50]}], "descriptions": ["+25% on completed Loops.", "+50% on completed Loops."]},
 "pink_wisp": {"name": "Pink Wisp", "requires": "rail", "max_level": 1, "persistent": true, "effects": [{"id": "rail_time", "values": [1.0]}], "descriptions": ["First rail finish each Act adds 1 second to an active combo."]},
 "blue_wisp": {"name": "Blue Wisp", "requires": "drop_bank", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["switch_bank"], "source": "drop_bank", "values": [0.25, 0.50]}], "descriptions": ["+25% on completed Drop Target Banks.", "+50% on completed Drop Target Banks."]},
 "orange_wisp": {"name": "Orange Wisp", "requires": "spring", "max_level": 1, "persistent": true, "effects": [{"id": "spring_charge", "values": [12]}], "descriptions": ["First Spring each Act grants 12 charge. Excess returns after your next Special this Act."]},
 "jade_wisp": {"name": "Jade Wisp", "requires": "challenge", "max_level": 1, "persistent": true, "effects": [{"id": "refund"}], "descriptions": ["Refund the first Ball lost before reaching the Act target, once per run."]},
 "flicky": {"name": "Flicky", "requires": "ring", "max_level": 2, "persistent": true, "effects": [{"id": "physical_ring_cadence", "every": 5, "values": [1, 2], "points": [25, 50]}], "descriptions": ["Every 5 physical Rings grant 1 virtual Ring and 25 points.", "Every 5 physical Rings grant 2 virtual Rings and 50 points."]},
 "clucky": {"name": "Clucky", "requires": "three_bumpers", "max_level": 1, "persistent": true, "effects": [{"id": "distinct_bumpers", "every": 3, "values": [50]}], "descriptions": ["+50 every three distinct Bumpers per Act."]},
 "pecky": {"name": "Pecky", "requires": "spinner_goal", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["spinner_goal"], "values": [0.20, 0.40]}], "descriptions": ["+20% on completed Spinner Goals.", "+40% on completed Spinner Goals."]},
 "picky": {"name": "Picky", "requires": "three_racks", "max_level": 1, "persistent": true, "effects": [{"id": "rack_growth", "every": 3, "values": [0.02]}], "descriptions": ["Clear 3 distinct Bonus Racks to earn +2% all score for the rest of the run."]},
 "ricky": {"name": "Ricky", "requires": "link", "max_level": 1, "persistent": true, "effects": [{"id": "first_link", "values": [90]}], "descriptions": ["+90 on the first Ring Link each Act."]},
 "koco": {"name": "Koco", "requires": "lane_set", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["lane_set"], "values": [0.25, 0.50]}], "descriptions": ["+25% on completed Lane Sets.", "+50% on completed Lane Sets."]},
 "hero_koco": {"name": "Hero Koco", "requires": "ring", "max_level": 1, "persistent": true, "effects": [{"id": "special_growth", "every": 2, "values": [0.05], "cap": 0.20}], "descriptions": ["Every 2 Specials add 5% to physical Ring score, up to 20%."]},
 "tornado": {"name": "Tornado", "requires": "rail", "max_level": 1, "persistent": true, "effects": [{"id": "rail_builder", "values": [100]}], "descriptions": ["Once per Act, +100 on the next combo builder after a rail finish."]},
 "tornado_2": {"name": "Tornado 2", "requires": "tier_four", "max_level": 1, "persistent": true, "effects": [{"id": "tier_charge", "values": [15]}], "descriptions": ["First ×4 combo each Act grants 15 charge. Excess returns after your next Special this Act."]},
 "egg_golem": {"name": "Egg Golem", "requires": "switch_bank", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["switch_bank"], "values": [0.25, 0.50]}], "descriptions": ["+25% on completed Switch Banks, including Drop Target Banks.", "+50% on completed Switch Banks, including Drop Target Banks."]},
 "mini_ark": {"name": "Mini ARK", "requires": "max_enemy", "max_level": 1, "persistent": true, "effects": [{"id": "first_max_enemy", "values": [300]}], "descriptions": ["+300 for the first enemy defeated at ×4 each Act."]},
 "egg_carrier": {"name": "Egg Carrier", "requires": "score_chute", "max_level": 2, "persistent": true, "effects": [{"id": "score_percent", "kinds": ["score_chute"], "values": [0.20, 0.40]}], "descriptions": ["+20% on Score Chute awards.", "+40% on Score Chute awards."]},
 "death_egg": {"name": "Death Egg", "max_level": 1, "persistent": true, "effects": [{"id": "category", "values": [0.35], "penalty": -0.10}], "descriptions": ["+35% in the chosen category. −10% in the other three."]}
}

static var _sources := {}

static func gameplay_rarity(id: String) -> String:
 return GAMEPLAY_OVERRIDES.get(id, SOURCE_RARITIES[id])

static func definition(id: String) -> Dictionary:
 if not ENTRIES.has(id): return {}
 if _sources.is_empty() and FileAccess.file_exists(PORTRAITS + "sources.json"):
  _sources = JSON.parse_string(FileAccess.get_file_as_string(PORTRAITS + "sources.json"))
 var item: Dictionary = ENTRIES[id].duplicate(true)
 item.merge({"id": id, "display_name": item.name, "source_game": SOURCE_GAME,
  "art_path": PORTRAITS + id + ".png", "source_art_url": _sources.get(id, {}).get("asset_url", ""),
  "source_rarity": SOURCE_RARITIES[id], "rarity": gameplay_rarity(id), "consumable": not item.persistent})
 return item
