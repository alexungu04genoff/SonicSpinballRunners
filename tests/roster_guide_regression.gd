extends SceneTree
## Exercise the same runner picker used by Run Setup and Act Test.
const Session = preload("res://scripts/prototype/session.gd")
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else: failures += 1; push_error("FAIL | " + label)

func press(index: JoyButton) -> void:
 for down: bool in [true, false]:
  var event := InputEventJoypadButton.new()
  event.button_index = index
  event.pressed = down
  root.push_input(event, true)

func hover(button: Button) -> void:
 var motion := InputEventMouseMotion.new()
 motion.position = button.get_global_rect().get_center()
 root.push_input(motion, true)

func click(button: Button) -> void:
 for down: bool in [true, false]:
  var event := InputEventMouseButton.new()
  event.button_index = MOUSE_BUTTON_LEFT
  event.position = button.get_global_rect().get_center()
  event.pressed = down
  root.push_input(event, true)

func run() -> void:
 var session := Session.new()
 session.settings_path = "user://roster-guide-test.cfg"
 session.configure_act_test("res://data/acts/Experiments/Lockbox.tres")
 root.add_child(session)
 for frame in 5: await process_frame
 var roster: GridContainer = session.overlay_root.find_child("RunnerRoster", true, false)
 var guide := roster.get_parent() as Session.RosterGuide
 var sonic: Button = roster.get_node("sonic")
 var team: Button = guide.teams[0]
 var speed: Button = guide.types[0]
 check(session.start_button.get_theme_font_size("font_size") >= 28 and guide.detail.get_theme_font_size("normal_font_size") >= 18,
  "Play and runner help use the larger player menu type sizes")
 check(guide.teams.size() == 7 and guide.types.size() == 3, "Seven team headings and three type headings")
 var colors: Array[Color] = []
 for i in guide.teams.size():
  var tile := roster.get_child(i) as Button
  var data: TeamDefinition = CharacterSpecials.CHARACTERS[tile.name].team
  var button := guide.teams[i]
  button.grab_focus()
  for frame in 2: await process_frame
  check(button.caption == data.display_name and button.get_global_rect().get_center().x == tile.get_global_rect().get_center().x,
   "Team name centered over column " + data.id)
  check(button.accent not in colors and guide.title.get_theme_color("font_color") == button.accent
   and guide.style.border_color == button.accent, "Distinct Team color carries through to the bonus panel for " + data.id)
  colors.append(button.accent)
  check(guide.panel.visible and guide.title.text.contains(data.passive_description()) and not guide.detail.get_parsed_text().is_empty()
   and session.overlay_root.get_global_rect().encloses(guide.panel.get_global_rect()), "Readable passive for " + data.id)
  check(guide.keywords.visible and guide.keywords.topics.size() > 0, "Team keyword help for " + data.id)
 for i in guide.types.size():
  var tile := roster.get_child(i * roster.columns) as Button
  var action: TypeAction = CharacterSpecials.CHARACTERS[tile.name].type_action
  var button := guide.types[i]
  button.grab_focus()
  for frame in 2: await process_frame
  check(button.caption == ["Speed", "Flight", "Power"][i] and button.type_id == action.type_id()
   and button.get_global_rect().get_center().y == tile.get_global_rect().get_center().y,
   "Type name centered beside row " + action.type_id())
  check(Session.Art.TypeIcon.ICONS.has(button.type_id) and button.accent == Session.Art.TypeIcon.COLORS[button.type_id]
   and guide.style.border_color == button.accent, "Type icon and popup match the action bar for " + action.type_id())
  check(guide.panel.visible and guide.title.text == action.label() and action.meter_cost == action.meter_capacity
   and guide.detail.get_parsed_text() == action.description and not tile.tooltip_text.contains("100 meter"), "Only the unique action and effect appear for " + action.type_id())
  check(guide.keywords.visible and not guide.keywords.topics.has("Charge"), "Shared meter rule stays out of the " + action.type_id() + " preview")
 sonic.grab_focus()
 press(JOY_BUTTON_DPAD_UP)
 check(root.gui_get_focus_owner() == team and guide.panel.visible, "D-pad up opens the team heading")
 press(JOY_BUTTON_A)
 hover(speed)
 check(guide.pinned and guide.active == team, "Confirm pins the passive while the pointer moves")
 press(JOY_BUTTON_B)
 check(not guide.panel.visible and not guide.keywords.visible, "Back closes the pinned panel and its definitions")
 press(JOY_BUTTON_DPAD_DOWN)
 check(root.gui_get_focus_owner() == sonic, "D-pad down returns to the runner")
 press(JOY_BUTTON_DPAD_LEFT)
 check(root.gui_get_focus_owner() == speed and guide.panel.visible, "D-pad left opens the type heading")
 press(JOY_BUTTON_DPAD_RIGHT)
 check(root.gui_get_focus_owner() == sonic and not guide.panel.visible, "D-pad right returns to the runner")
 hover(team)
 check(guide.active == team and guide.panel.visible, "Hover shows team details")
 hover(sonic)
 check(not guide.panel.visible, "Leaving closes the hover preview")
 hover(speed)
 click(speed)
 check(guide.pinned and guide.active == speed, "Click pins the type description")
 click(speed)
 check(not guide.panel.visible, "Second click closes the panel")
 click(speed)
 var escape := InputEventKey.new()
 escape.keycode = KEY_ESCAPE
 escape.pressed = true
 root.push_input(escape, true)
 check(not guide.panel.visible and session.selected_character == "sonic" and sonic.button_pressed,
  "Escape closes help without changing the runner")
 session.overlay_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
 for extent in [Vector2(1280, 900), Vector2(1280, 720), Vector2(960, 540), Vector2(800, 720), Vector2(540, 720)]:
  session.overlay_root.size = extent
  for frame in 4: await process_frame
  for button: Button in [guide.teams[3], guide.types[2]]:
   button.grab_focus()
   for frame in 3: await process_frame
   var popup := guide.panel.get_global_rect()
   check(guide.panel.visible and session.overlay_root.get_global_rect().encloses(popup)
    and not guide.get_global_rect().intersects(popup), "%s keeps the roster visible at %s" % [button.name, extent])
   check(guide.keywords.visible and session.overlay_root.get_global_rect().encloses(guide.keywords.get_global_rect())
    and not guide.keywords.get_global_rect().intersects(popup), "%s definitions fit beside the description at %s" % [button.name, extent])
 var previous = ProjectSettings.get_setting("playtest/characters")
 ProjectSettings.set_setting("playtest/characters", ["sonic", "tails"])
 session._show_menu()
 for frame in 3: await process_frame
 roster = session.overlay_root.find_child("RunnerRoster", true, false)
 guide = roster.get_parent()
 check(guide.teams.size() == 1 and guide.types.size() == 2 and roster.columns == 1 and roster.get_child_count() == 2,
  "Limited playtest shows only the enabled team and types")
 ProjectSettings.set_setting("playtest/characters", ["sonic", "cream", "amy"])
 session._show_menu()
 for frame in 3: await process_frame
 roster = session.overlay_root.find_child("RunnerRoster", true, false)
 check(roster.columns == 2 and roster.get_child(1).name == &"amy" and roster.get_child(3).name == &"cream"
  and not roster.get_child(2) is Button, "Partial teams keep each runner under the correct headings")
 ProjectSettings.set_setting("playtest/characters", previous)
 session.free()
 print("RESULT | ", checks, " checks | ", failures, " failures")
 quit(0 if failures == 0 else 1)
