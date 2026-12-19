extends RefCounted
## Only the unplayed course can justify offering a specialist. Endless eventually
## revisits the entire selected pool, even when only one Zone is queued.
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const Enemies = preload("res://scripts/enemies/enemy_runtime.gd")

static func targets(documents: Array, practice: bool, runner_type: String, endless: bool, rings_per_link: int, upcoming: Resource = null, scheduled: Array = []) -> Dictionary:
 var available := _scan(documents, practice, runner_type, endless, rings_per_link)
 # A finite course is in play order. The Endless library is an unordered pool.
 if upcoming == null and not endless and not documents.is_empty(): upcoming = documents.front()
 if upcoming != null:
  available.next_act = _scan([upcoming], practice, runner_type, false, rings_per_link)
  # Never read the Endless library as a schedule or consume the planner's RNG.
  var ordered := scheduled if endless else documents
  var later: Array[Dictionary] = []
  for index in range(1, ordered.size()):
   later.append(_scan([ordered[index]], practice, runner_type, false, rings_per_link))
  available.later_acts = later
 return available

static func _scan(documents: Array, practice: bool, runner_type: String, endless: bool, rings_per_link: int) -> Dictionary:
 var later := endless or documents.size() > 1
 var available := {"challenge": not practice, "later_challenge": not practice and later,
  "acts": -1 if endless else documents.size(), "future_pick": later}
 var racks := 0
 for index in documents.size():
  var document: Resource = documents[index]
  var switches := 0
  var bumpers := 0
  var builders := 0
  var rings := 0
  var enemies := false
  var rail := false
  for item: Dictionary in document.gameplay_objects:
   var props := Objects.properties(item)
   if Enemies.is_enemy(item.type):
    enemies = true
    builders += 1
    available.enemy = true
   match item.type:
    "round_bumper", "triangle_bumper", "moving_bumper":
     bumpers += 1
     builders += 1
    "switch_target", "wall_switch":
     if int(props.score_reward) > 0: switches += 1
    "spinner":
     if int(props.tick_score) > 0: available.spinner_tick = true
     if props.completion_enabled:
      builders += 1
      if int(props.completion_bonus) > 0: available.spinner_goal = true
    "lane_barrier":
     if props.reward_type == "score" and int(props.lane_reward) > 0: available.lane = true
     if props.completion_mode == "light_all":
      builders += 1
      if int(props.completion_bonus) > 0: available.lane_set = true
    "drop_target_bank":
     builders += 1
     if int(props.completion_bonus) > 0:
      available.switch_bank = true
      available.drop_bank = true
    "sonic_loop":
     if int(props.completion_score) > 0: available.loop = true
    "score_chute": available.score_chute = true
    "spring": available.spring = true
    "elevated_rail":
     rail = true
     rings += preload("res://scripts/authored_act/rail_rings.gd").samples(item, props).size()
  for bank: Dictionary in document.switch_banks:
   builders += 1
   if int(bank.get("completion_bonus", 0)) > 0: available.switch_bank = true
  for trail: Dictionary in document.ring_trails:
   var points := ActGeometry.RINGS.positions(trail)
   rings += points.size()
   var settings := ActGeometry.RINGS.scoring_settings(trail)
   if settings.bonus_rack and not points.is_empty():
    racks += 1
    if int(settings.completion_bonus) > 0: available.ring_rack = true
  if switches > 0: available.switch = true
  if switches >= 4: available.four_switches = true
  if bumpers >= 3: available.three_bumpers = true
  if bumpers > 0:
   available.bumper = true
   available.last_ball_bumper = not practice
   if endless or index > 0: available.later_bumper = true
  if (bumpers > 0 or enemies) and runner_type in ["speed", "power"]: available.impact = true
  if rings > 0: available.ring = true
  # A single Act must contain the entire sequence, even in an Endless pool.
  if rings > 0 and bumpers > 0:
   available.ring_bumper = true
   if enemies: available.ring_bumper_enemy = true
  if rail and builders > 0: available.rail = true
  if builders > 0 and rings >= rings_per_link: available.link = true
  var possible_tier := builders + mini(builders, floori(float(rings) / maxi(1, rings_per_link)))
  if possible_tier >= 2: available.tier_two = true
  if possible_tier >= 4:
   available.tier_four = true
   if enemies: available.max_enemy = true
 available.three_racks = racks >= 3 or (endless and racks > 0)
 available.completion = available.has("ring_rack") or available.has("switch_bank") or available.has("spinner_goal") or available.has("lane_set")
 for kind: String in Scorecraft.SCORE_CATEGORIES:
  if Scorecraft.SCORE_CATEGORIES[kind] == "gimmick" and available.get(kind, false):
   available.gimmick = true
   break
 return available
