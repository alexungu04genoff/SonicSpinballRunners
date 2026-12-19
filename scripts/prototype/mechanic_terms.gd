extends RefCounted
## One vocabulary for the roster, Buddy cards and the in-game reference.
## Match whole phrases before shorter terms. A Ring Link is one concept.
const GROUPS := {
 "Scoring": {
  "Combo": "Chain hits before time runs out to multiply your points, up to ×4.",
  "Combo builder": "A hit that starts or raises your combo. Try a new bumper or knock out a foe.",
  "Ring Link": "Grab 3 physical Rings during a combo to raise it one step. If you’re at ×1, you’ll go to ×2.",
  "Base points": "What a hit is worth before multipliers and bonuses.",
  "Score bonus": "Extra points on top of what you earned. Your Team and Buddies each use the same original score.",
  "Category": "Choose what pays more. Your four choices are Rings, Bumpers, Enemies and Gimmicks.",
  "Gimmick": "A table feature that pays points. Look for targets to light up, gates to spin and paths to complete.",
  "Enemy": "Defeat one to score and build your combo. If it comes back, you can do it again."
 },
 "Rings": {
  "Physical Ring": "One you pick up on the board. It scores points and can count toward a Ring Link.",
  "Virtual Ring": "Only your Ring count goes up. You can’t spend it.",
  "Ring Bank": "Clear the board to bank one Ring for each different spot you collected from. Retries keep your progress.",
  "Reroll": "Spend banked Rings to draw new cards. Pay 20 for the first reroll, then 10 more each time. The price resets on the next board.",
  "Bonus Rack": "Grab every Ring in a marked group before time runs out. The last one pays a bonus.",
  "Ring magnet": "Pulls nearby Rings toward you. More range lets you pick them up from farther away."
 },
 "Table": {
  "Bumper": "Bounce off a new one to build your combo. Repeat hits still earn points.",
  "Switch": "Hit one on the floor or wall to turn it on. Look for others in the same group.",
  "Switch Bank": "Turn on every linked target in the group. The last one pays an extra bonus.",
  "Drop Target Bank": "A row of standing targets. Knock them all down to earn the bonus.",
  "Spinner": "Shoot through the rotating gate. You score every time it turns halfway around.",
  "Spinner Goal": "Spin the gate enough times to earn a bonus on top of the points for each turn.",
  "Lane": "A marked gap you can roll through. Look for the light that turns on when you cross.",
  "Lane Set": "Roll through every marked gap in a group. Light them all to earn a bonus.",
  "Score Chute": "Drop through the three bars from above. Each bar pays as you pass it.",
  "Loop": "Ride the full circle to the exit. If you roll back out, you miss the bonus.",
  "Rail finish": "Ride a raised rail all the way to the far end. Rolling back off the entrance doesn’t count.",
  "Spring": "Launches you in a fixed direction and can buy you more time on your combo."
 },
 "Specials": {
  "Special": "Your runner’s move. Depending on your Type, you can dash, glide or slam down.",
  "Charge": "Fills your meter. Use your move when it says READY.",
  "Target Boost": "Rev for half a second, then dash to a nearby foe or bumper for 400 extra points. If nothing is in reach, you keep your meter.",
  "Flight": "Turn faster and fall more slowly for 1.6 seconds. Start while falling for a lift.",
  "Lift": "One quick push upward. Save it for a bad fall to give yourself time to steer.",
  "Table Smash": "Rise for one second, then dive for one. You hit every foe, Ring and bumper within 300 pixels.",
  "Special hit": "Land a dash or a slam on a foe or bumper. Picking up a Ring alone doesn’t count.",
  "Overflow": "If your meter is full, this Buddy saves the extra until you use your move. Use it before you leave the board."
 },
 "Buddies": {
  "Act": "One pinball board. Reach the score target, then hit the Goal Ring. Three boards make one Zone.",
  "Starting Ball": "Each Ball gives you one try. Challenge starts you with 3 per board. Practice gives you unlimited tries.",
  "Ball loss": "Letting the ball drain or choosing Retry breaks a perfect run on that board, even if you get the Ball back.",
  "Rescue": "Get another try on the same board after you lose your last Ball. You keep your points.",
  "One-shot": "A temporary reward. You can take it even when your team is full.",
  "Buddy slot": "Space for one Buddy. You start with 5 slots. Upgrading a Buddy uses the same slot.",
  "Fixed score bonus": "A Buddy’s set percentage, like 20% more for a certain hit. Flat points and bonuses that grow as you play don’t qualify.",
  "Percentage points": "Add the numbers together. A 10% bonus that grows by 5 percentage points becomes 15%.",
  "Top rolling speed": "How fast you can roll along a surface. Acceleration changes how quickly you get there.",
  "Fall speed limit": "How fast you can fall. A lower limit gives you more time to steer toward a flipper."
 }
}

## Keep hover help short. Put worked examples and shared rules in the reference.
const NOTES := {
 "Combo": "You usually have 3 seconds between hits. If time runs out, ×4 drops to ×3, then ×2. The next timeout ends the streak.",
 "Combo builder": "Finishing a Switch Bank, Spinner Goal or Lane Set also works. At ×4, a builder resets the timer.",
 "Ring Link": "Watch for the 0/3 counter. After a Link, hit another combo builder to bring it back. The limit is ×4.",
 "Score bonus": "If your Team adds 5% and a Buddy adds 10%, a 100-point hit earns 115 points.",
 "Gimmick": "This includes switches, spinners, lanes, loops, completed racks and score chutes.",
 "Physical Ring": "You can score again when it comes back, but each spot pays into the bank only once per board.",
 "Virtual Ring": "You get no points, meter or Ring Link progress from it.",
 "Special": "Every runner spends a full meter to use their move.",
 "Charge": "The meter holds 100. A normal Ring gives 5 and a bumper hit gives 2 before bonuses.",
 "Target Boost": "At ×2, a 100-point hit earns 600. Hitting a foe builds your combo. Hitting a bumper ends it.",
 "Table Smash": "You earn base points for each hit. Each foe you defeat builds your combo.",
 "Buddy slot": "Press the minus button during a draft to free a slot. You keep the points you’ve earned."
}
const ALIASES := {
 "combos": "Combo", "×2": "Combo", "×3": "Combo", "×4": "Combo", "gimmicks": "Gimmick", "enemies": "Enemy",
 "physical Rings": "Physical Ring", "virtual Rings": "Virtual Ring", "Bonus Racks": "Bonus Rack",
 "bumpers": "Bumper", "switches": "Switch", "Switch Banks": "Switch Bank",
 "Drop Target Banks": "Drop Target Bank", "Spinner Goals": "Spinner Goal", "lanes": "Lane",
 "Lane Sets": "Lane Set", "loops": "Loop", "Specials": "Special", "Special charge": "Charge",
 "spinners": "Spinner", "score chutes": "Score Chute", "completed racks": "Bonus Rack",
 "Act target": "Act", "lose a Ball": "Ball loss", "losing a Ball": "Ball loss",
 "one fewer Ball": "Starting Ball", "extra Ball": "Starting Ball", "finish a rail": "Rail finish",
 "fixed score bonuses": "Fixed score bonus", "Buddy slots": "Buddy slot"
}
static var _pattern: RegEx
static var _names := {}
static var _definitions := {}

static func _prepare() -> void:
 for group: Dictionary in GROUPS.values():
  _definitions.merge(group)
  for term: String in group: _names[term.to_lower()] = term
 for alias: String in ALIASES: _names[alias.to_lower()] = ALIASES[alias]
 var phrases := _names.keys()
 phrases.sort_custom(func(a: String, b: String): return a.length() > b.length())
 _pattern = RegEx.new()
 _pattern.compile("(?i)(?<!\\w)(?:" + "|".join(phrases) + ")(?!\\w)")

static func definition(term: String) -> String:
 if not _pattern: _prepare()
 return _definitions[term]

static func related(terms: Array[String]) -> Array[String]:
 # Follow the same words players see. Two mentions, or a cycle, still get one entry.
 var result: Array[String] = terms.duplicate()
 var next := 0
 while next < result.size():
  for term in highlight(null, definition(result[next])):
   if term not in result: result.append(term)
  next += 1
 return result

## A null label lets hover-only controls use the same matching as visible descriptions.
static func highlight(label: RichTextLabel, text: String, omit: Array = [], append := false) -> Array[String]:
 if not _pattern: _prepare()
 var terms: Array[String] = []
 if label and not append:
  label.clear()
  label.accessibility_name = text
 var start := 0
 for hit: RegExMatch in _pattern.search_all(text):
  var term: String = _names[hit.get_string().to_lower()]
  # "Each Act" is ordinary timing copy. Save highlighting for specific mechanics.
  if term in omit or term in terms or hit.get_string().to_lower() == "act": continue
  terms.append(term)
  if label:
   label.add_text(text.substr(start, hit.get_start() - start))
   label.push_bold()
   label.push_color(Color("81eaff"))
   label.add_text(hit.get_string())
   label.pop()
   label.pop()
  start = hit.get_end()
 if label: label.add_text(text.substr(start))
 return terms

static func description(pixels: int, centered := false) -> RichTextLabel:
 var label := RichTextLabel.new()
 label.fit_content = true
 label.scroll_active = false
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
 label.add_theme_font_size_override("normal_font_size", pixels)
 label.add_theme_font_size_override("bold_font_size", pixels)
 label.add_theme_color_override("default_color", Color("e2ecfe"))
 label.add_theme_constant_override("line_separation", 2)
 return label
