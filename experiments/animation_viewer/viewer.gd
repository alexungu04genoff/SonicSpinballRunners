extends Control
## Compare the same action across the roster or all the actions for one runner.
const Card = preload("card.gd")
const Runner = Card.Runner
const Visitors = Card.Visitors
const Art = Card.Art
const SPEEDS := [0.1, 0.25, 0.5, 1.0, 1.5, 2.0]
const MAX_ZOOM := 16.0
enum View { ROSTER, ACTIONS, SOLO }
enum Group { RUNNERS, BADNIKS, VISITORS }
var view := View.ROSTER
var previous := View.ROSTER
var group := Group.RUNNERS
var names := {}
var actions := {}
var subject := "sonic"
var action := "run"
var roster := {}
var sheet := {}
var cards: Array[Card] = []
var pending: Array[Card] = []
var grid := Control.new()
var modes: Array[Button] = []
var group_menu := OptionButton.new()
var subject_menu := OptionButton.new()
var action_menu := OptionButton.new()
var speed := OptionButton.new()
var timeline := HSlider.new()
var play: Button
var fullscreen: Button
var reference := Card.PlayView.new()
var cameras := OptionButton.new()
var readout := Label.new()
var zoom_text := Label.new()
var status := Label.new()
var hints := Label.new()
var guides := true
var playing := true
var seconds := 0.0
var interval_start := 0.0
var angles := Vector2.ZERO
var zoom := 1.0
var pan := Vector2.ZERO
var drag: Card
var local := false
var direction := 1.0

func _ready() -> void:
 if DisplayServer.get_name() != "headless":
  get_window().title = "Animation Viewer  |  Spinball Runners"
  var screen := get_window().current_screen
  print("VIEWER_DISPLAY ", screen, " ", DisplayServer.screen_get_position(screen))
 add_child(reference)
 _build_controls()
 _camera(0)
 _group(Group.RUNNERS)
 if "--menu-idle" in OS.get_cmdline_user_args(): _action(actions.keys().find("menu_idle"))
 get_window().size_changed.connect(_update_window_label)
 get_window().size_changed.connect(_resize_camera)
 _update_window_label()

func _row(parent: Control) -> HBoxContainer:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 7)
 parent.add_child(row)
 return row

func _expand(parent: Control, child: Control) -> void:
 child.size_flags_horizontal = SIZE_EXPAND_FILL
 parent.add_child(child)

func _button(row: Control, title: String, callback: Callable, key := "") -> Button:
 var button := Button.new()
 button.text = title
 button.tooltip_text = key
 button.pressed.connect(callback)
 button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
 button.add_theme_font_size_override("font_size", 16)
 row.add_child(button)
 return button

func _menu(row: Control, menu: OptionButton, width: float, changed := Callable()) -> void:
 menu.custom_minimum_size.x = width
 menu.fit_to_longest_item = false
 menu.add_theme_font_size_override("font_size", 17)
 menu.mouse_default_cursor_shape = CURSOR_POINTING_HAND
 if changed.is_valid(): menu.item_selected.connect(changed)
 row.add_child(menu)

func _build_controls() -> void:
 var backdrop := ColorRect.new()
 backdrop.color = Color("09152a")
 add_child(backdrop)
 backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 var body := VBoxContainer.new()
 add_child(body)
 body.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
 body.add_theme_constant_override("separation", 9)
 var bar := _row(body)
 var title := Label.new()
 title.theme_type_variation = &"RaceTitle"
 title.add_theme_font_size_override("font_size", 26)
 title.text = "ANIMATION VIEWER"
 title.modulate = Art.GOLD
 bar.add_child(title)
 _expand(bar, Control.new())
 for caption in ["Runners", "Badniks", "Visitors"]: group_menu.add_item(caption)
 _menu(bar, group_menu, 134, _group)
 for caption in ["All models", "All actions", "Single"]:
  var mode := _button(bar, caption, _mode.bind(modes.size()))
  mode.toggle_mode = true
  mode.theme_type_variation = &"SetupChoice"
  mode.custom_minimum_size.x = 110 if modes.size() < 2 else 78
  modes.append(mode)
 _expand(bar, Control.new())
 fullscreen = _button(bar, "Fullscreen", _toggle_fullscreen)
 _button(bar, "Close", get_tree().quit)
 var tools := _row(body)
 _menu(tools, subject_menu, 181, _subject)
 _menu(tools, action_menu, 177, _action)
 for index: int in reference.Run.PLAY_CAMERAS: cameras.add_item(TablePresentation.CAMERA_NAMES[index], index)
 _menu(tools, cameras, 185, _camera)
 _expand(tools, Control.new())
 for preset: String in ["Front", "Side", "Back", "Top"]:
  var angle: Vector2 = {"Front": Vector2.ZERO, "Side": Vector2(PI/2, 0),
   "Back": Vector2(PI, 0), "Top": Vector2(0, PI/2)}[preset]
  _button(tools, preset, _preset.bind(angle))
 _button(tools, "Game size", _reset_view, "Restore the gameplay camera at 1:1  [R]")
 _expand(tools, Control.new())
 var grid_button := _button(tools, "Grid · 1 Ball", _toggle_grid, "One square equals one gameplay Ball diameter.")
 grid_button.toggle_mode = true
 grid_button.set_pressed_no_signal(guides)
 _button(tools, "−", _zoom.bind(1.0 / 1.15), "Zoom out")
 zoom_text.custom_minimum_size.x = 57
 zoom_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 tools.add_child(zoom_text)
 _button(tools, "+", _zoom.bind(1.15), "Zoom in")
 grid.size_flags_vertical = SIZE_EXPAND_FILL
 body.add_child(grid)
 grid.resized.connect(_layout)
 var info := _row(body)
 status.add_theme_font_size_override("font_size", 16)
 status.modulate = Art.CYAN
 status.clip_text = true
 _expand(info, status)
 hints.add_theme_font_size_override("font_size", 15)
 hints.modulate = Color("b1c8e4")
 hints.text = "Drag to orbit   ·   Right drag to pan   ·   Wheel to zoom   ·   Shift for one   ·   Double-click to isolate"
 info.add_child(hints)
 var controls := _row(body)
 play = _button(controls, "Pause", _toggle_play, "Space")
 play.custom_minimum_size.x = 105
 play.theme_type_variation = &"PrimaryButton"
 _button(controls, "−1 f", _step.bind(-1), "Previous frame  [,]")
 _button(controls, "+1 f", _step.bind(1), "Next frame  [.]")
 _button(controls, "Restart", _restart, "Home")
 timeline.step = 0.0001
 timeline.value_changed.connect(_scrub)
 timeline.custom_minimum_size.y = 36
 timeline.scrollable = false
 _expand(controls, timeline)
 readout.custom_minimum_size.x = 127
 readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 controls.add_child(readout)
 for rate: float in SPEEDS: speed.add_item(str(rate).trim_suffix(".0") + "×")
 speed.select(SPEEDS.find(1.0))
 _menu(controls, speed, 93)
 _button(controls, "Turn flight", _steer, "Switch Flight steering  [F]")

func _group(index: int) -> void:
 interval_start = 0.0
 seconds = 0.0
 group = index as Group
 names = {}
 match group:
  Group.RUNNERS:
   for id: String in CharacterSpecials.CHARACTERS:
    names[id] = CharacterSpecials.CHARACTERS[id].display_name
  Group.BADNIKS: names = Visitors.ENEMIES
  Group.VISITORS: names = Visitors.visitors()
 subject_menu.clear()
 for id: String in names:
  subject_menu.add_item(names[id])
 subject = names.keys()[0]
 action = "run" if group == Group.RUNNERS else "idle"
 _mode(View.ROSTER)

func _mode(index: int) -> void:
 if index == View.SOLO and view != View.SOLO: previous = view
 view = index as View
 _show_cards()

func _subject(index: int) -> void:
 subject = names.keys()[index]
 _show_cards()

func _action(index: int) -> void:
 action = actions.keys()[index]
 if action == "pose4": subject = "eggman"
 interval_start = 0.0
 seconds = 0.0
 _show_cards()

func _options() -> void:
 match group:
  Group.RUNNERS: actions = Runner.actions_for("eggman" if view == View.ROSTER else subject)
  Group.BADNIKS: actions = Visitors.PATROL
  Group.VISITORS: actions = {"idle": "Idle"}
 if not actions.has(action): action = actions.keys()[0]
 subject_menu.select(names.keys().find(subject))
 action_menu.clear()
 for key: String in actions: action_menu.add_item(actions[key])
 action_menu.select(actions.keys().find(action))
 for i in modes.size(): modes[i].set_pressed_no_signal(i == view)
 modes[View.ACTIONS].disabled = group == Group.VISITORS

func _show_cards() -> void:
 drag = null
 _options()
 for card in cards: card.hide()
 cards.clear()
 pending.clear()
 # Keep one loaded actor per model, plus only the current character's action sheet.
 if not sheet.is_empty() and sheet.values()[0].id != subject:
  for card: Card in sheet.values(): card.free()
  sheet.clear()
 match view:
  View.ROSTER:
   for id: String in names: _show_card(roster, id, id, action)
  View.ACTIONS:
   for key: String in actions: _show_card(sheet, key, subject, key)
  View.SOLO: _show_card(roster, subject, subject, action)
 _layout()
 _highlight()
 _sync_time()
 _apply_camera()

func _show_card(pool: Dictionary, key: String, id: String, move: String) -> void:
 if not pool.has(key):
  var entry := Card.new()
  entry.reference = reference
  entry.id = id
  entry.gui_input.connect(_card_input.bind(entry))
  grid.add_child(entry)
  pool[key] = entry
 var card: Card = pool[key]
 card.show()
 card.solo = view == View.SOLO
 card.title = actions[move] if view == View.ACTIONS else names[id]
 card.detail = _description(id, move)
 if card.action != move or card.unavailable: card.choose(move)
 if not card.actor: pending.append(card)
 cards.append(card)

func _description(id: String, move: String) -> String:
 if group != Group.RUNNERS:
  return actions[move] if group == Group.BADNIKS else ("Fishing spot" if id in ["froggy", "fishing"] else "Bank idle")
 if move == "menu_idle": return "Run Setup" if view == View.ACTIONS else "Menu idle"
 if move == "special": return CharacterSpecials.CHARACTERS[id].type_action.action_name
 if move in ["next", "respawn"]: return "Checkpoint hop" if move == "next" else "Drain recovery"
 if move.begins_with("pose"): return "Victory turn" if view == View.ACTIONS else actions[move]
 if id == "eggman":
  return {"idle": "Cockpit idle", "launch": "Eggmobile", "ball": "Cruise", "run": "Fast cruise",
   "loop": "Fast cruise", "spring": "Fast cruise"}[move]
 if move in ["launch", "idle"]:
  return {"sage": "Launch stance", "marine": "Idle", "emerl": "Battle idle", "chaos": "Idle"}.get(id, "Charging curl" if move == "launch" else "Held curl")
 if move == "ball": return {"sage": "Cyber Ball", "chaos": "Water sphere"}.get(id, "Spin ball")
 if id == "chaos": return "Tidal glide"
 if move == "spring": return "Ring Dash"
 if id == "sage": return "Boost hover"
 return "Boost run" if move == "run" else "Loop run"

func _layout() -> void:
 if cards.is_empty(): return
 var columns := 1
 if view == View.ROSTER: columns = [7, 3, 5][group]
 if view == View.ACTIONS: columns = 3 if group == Group.BADNIKS else (5 if cards.size() > 12 else 4)
 var rows := ceili(float(cards.size()) / columns)
 var gap := Vector2(8, 8)
 var step := (grid.size + gap) / Vector2(columns, rows)
 for i in cards.size():
  cards[i].position = (Vector2(i % columns, floorf(float(i) / columns)) * step).round()
  cards[i].size = (step - gap).floor()
  cards[i].frame()

func _highlight() -> void:
 subject_menu.select(names.keys().find(subject))
 action_menu.select(actions.keys().find(action))
 for card in cards:
  card.selected = card.id == subject and card.action == action
  card.queue_redraw()

func _sync_time() -> void:
 if not pending.is_empty(): return
 var length := 0.0
 for card in cards:
  if card.actor and not card.unavailable: length = maxf(length, card.actor.duration)
 # Shortening the range can emit value_changed and pause playback mid-switch.
 timeline.set_value_no_signal(0.0)
 timeline.max_value = maxf(0.001, length)
 _advance(0.0)

func _seek(time: float) -> void:
 seconds = clampf(time, 0.0, timeline.max_value)
 timeline.set_value_no_signal(seconds)
 readout.text = "%.2f / %.2f s" % [seconds, timeline.max_value]
 var at := interval_start + minf(seconds, timeline.max_value - 0.00001)
 for card in cards: card.sample(at)
 _status()

# Only the slider wraps. Each actor samples the same elapsed time in every layout.
func _advance(by: float) -> void:
 var elapsed := maxf(0.0, interval_start + seconds + by)
 var offset := fposmod(elapsed, timeline.max_value)
 interval_start = elapsed - offset
 _seek(offset)

func _restart() -> void:
 interval_start = 0.0
 _seek(0.0)

func _status() -> void:
 if not pending.is_empty():
  status.text = "Loading models   %d / %d" % [cards.size() - pending.size(), cards.size()]
  return
 for card in cards:
  if card.selected:
   var clip: String = card.detail if card.unavailable else card.actor.source
   if not card.unavailable and card.action == "special" and card.actor.pose.motion == &"target_boost":
    var phase := "Wind-up" if card.actor.specials.windup_remaining > 0.0 else "Dash"
    clip += "    /    %s · %.0f× stride rate" % [phase, card.actor.pose.boost_stride_scale()]
   status.text = "%s    /    %s    /    %s" % [names[subject], actions[action], clip]
   status.tooltip_text = status.text

func _process(delta: float) -> void:
 if not pending.is_empty():
  var card: Card = pending.pop_front()
  card.mount()
  if card.actor is Runner: card.actor.direction = direction
  card.sample(interval_start + seconds)
  _status()
  if pending.is_empty(): _sync_time()
 elif playing:
  _advance(minf(delta, 0.1) * float(SPEEDS[speed.selected]))

func _toggle_play() -> void:
 playing = not playing
 play.text = "Pause" if playing else "Play"

func _scrub(time: float) -> void:
 if playing: _toggle_play()
 _seek(time)

func _step(by: int) -> void:
 if playing: _toggle_play()
 _advance(by / 60.0)

func _steer() -> void:
 direction *= -1
 for card in roster.values() + sheet.values():
  if card.actor is Runner: card.actor.direction = direction
 _seek(seconds)

func _apply_camera() -> void:
 zoom_text.text = "%d%%" % roundi(zoom * 100)
 for card in cards:
  card.guides = guides
  card.angles = angles
  card.pan = pan
  card.zoom = zoom
  card.individual_zoom = false
  card.aim()
  card.queue_redraw()

func _zoom(factor: float) -> void:
 zoom = clampf(zoom * factor, 0.25, MAX_ZOOM)
 _apply_camera()

func _preset(value: Vector2) -> void:
 angles = value
 _apply_camera()

func _resize_camera() -> void:
 reference.configure(get_viewport_rect().size, cameras.get_selected_id())
 _layout()
 _apply_camera()

func _camera(index: int) -> void:
 cameras.select(index)
 _resize_camera()
 _reset_view()
 _seek(seconds)

func _reset_view() -> void:
 zoom = 1.0
 pan = Vector2.ZERO
 _preset(Vector2(0, asin(clampf(reference.camera.basis.z.y, -1.0, 1.0))))

func _toggle_grid() -> void:
 guides = not guides
 _apply_camera()

func _card_input(event: InputEvent, card: Card) -> void:
 if event is InputEventMouseButton:
  if not event.pressed:
   drag = null
   return
  if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
   var factor := 1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15
   if event.shift_pressed:
    card.zoom = clampf(card.zoom * factor, 0.25, MAX_ZOOM)
    card.individual_zoom = not is_equal_approx(card.zoom, zoom)
    card.aim()
    card.queue_redraw()
   else: _zoom(factor)
   return
  if event.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: return
  subject = card.id
  action = card.action
  _highlight()
  _status()
  if event.double_click and not card.unavailable:
   _mode(previous if view == View.SOLO else View.SOLO)
   return
  drag = card
  local = event.shift_pressed
 elif event is InputEventMouseMotion and drag == card:
  if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
   var next := card.angles + Vector2(-event.relative.x, event.relative.y) * 0.009
   next.y = clampf(next.y, -PI/2, PI/2)
   if local: card.angles = next
   else: angles = next
  elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
   var shift: Vector2 = event.relative / maxf(1, card.pixels_per_ball)
   if local: card.pan += shift
   else: pan += shift
  if local:
   card.aim()
   card.queue_redraw()
  else: _apply_camera()

func _update_window_label() -> void:
 fullscreen.text = "Window  F11" if get_window().mode == Window.MODE_FULLSCREEN else "Fullscreen  F11"

func _toggle_fullscreen() -> void:
 var window := get_window()
 window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
 _update_window_label()

func _input(event: InputEvent) -> void:
 if not event is InputEventKey or not event.pressed: return
 if event.echo and event.keycode not in [KEY_COMMA, KEY_PERIOD]: return
 match event.keycode:
  KEY_SPACE: _toggle_play()
  KEY_HOME: _restart()
  KEY_COMMA: _step(-1)
  KEY_PERIOD: _step(1)
  KEY_F: _steer()
  KEY_R: _reset_view()
  KEY_F11: _toggle_fullscreen()
  KEY_LEFT, KEY_RIGHT: _action(posmod(action_menu.selected + (1 if event.keycode == KEY_RIGHT else -1), actions.size()))
  KEY_UP, KEY_DOWN: _subject(posmod(subject_menu.selected + (1 if event.keycode == KEY_DOWN else -1), names.size()))
  KEY_ESCAPE:
   if view == View.SOLO: _mode(previous)
   else: get_tree().quit()
  _: return
 get_viewport().set_input_as_handled()
