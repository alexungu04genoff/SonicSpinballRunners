extends Control
## Compare model actions or inspect individual playfield visuals across Zones.
const Card = preload("card.gd")
const Runner = Card.Runner
const Visitors = Card.Visitors
const Art = Card.Art
const Catalog = Card.Piece.Catalog
const Review = preload("review_panel.gd")
var review := Review.new()
var review_button: Button
var save_timer := Timer.new()
var restoring := true
var lights: Card.Piece
var light_id := ""
const PAGE_SIZE := 12
const SPEEDS := [0.1, 0.25, 0.5, 1.0, 1.5, 2.0]
const MAX_ZOOM := 16.0
enum View { ROSTER, ACTIONS, SOLO }
enum Group { RUNNERS, BADNIKS, VISITORS, DECOR, GEOMETRY, MECHANICS, ACTS, EFFECTS, FULL, COURTS, SCENERY }
const GROUPS := ["Runners", "Badniks", "Visitors", "Decor", "Geometry", "Mechanics", "Act terrain", "Effects",
 "Full level", "Four courts", "Backgrounds"]
var level_tabs := {}
var zone: String = Catalog.Registry.IDS[0]
var definition: RefCounted
var models := {}
var variants := {}
var pieces := {}
var level_bar: HBoxContainer
var selectors: HBoxContainer
var tools: HBoxContainer
var zone_menu := OptionButton.new()
var family_menu := OptionButton.new()
var page_label := Label.new()
var page_left: Button
var page_right: Button
var fit_button: Button
var grid_button: Button
var flight_button: Button
var fit := false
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
 elif review.book.last.get("open", false): _resume()
 restoring = false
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
 title.add_theme_font_size_override("font_size", 24)
 title.text = "ANIMATION VIEWER"
 title.modulate = Art.GOLD
 bar.add_child(title)
 _expand(bar, Control.new())
 for caption in GROUPS: group_menu.add_item(caption)
 _menu(bar, group_menu, 152, _group)
 for caption in ["All models", "All actions", "Single"]:
  var mode := _button(bar, caption, _mode.bind(modes.size()))
  mode.toggle_mode = true
  mode.theme_type_variation = &"SetupChoice"
  mode.custom_minimum_size.x = 110 if modes.size() < 2 else 78
  modes.append(mode)
 _expand(bar, Control.new())
 review_button = _button(bar, "Review", _toggle_review, "Zone appearances reviewed in this pass  [V]")
 review_button.custom_minimum_size.x = 206
 review_button.toggle_mode = true
 review_button.theme_type_variation = &"SetupChoice"
 fullscreen = _button(bar, "Fullscreen", _toggle_fullscreen)
 _button(bar, "Close", get_tree().quit)
 level_bar = _row(body)
 for title_text: String in Catalog.Registry.NAMES: zone_menu.add_item(title_text)
 _menu(level_bar, zone_menu, 202, _zone)
 _menu(level_bar, family_menu, 197, _family)
 selectors = _row(level_bar)
 _menu(selectors, subject_menu, 181, _subject)
 _menu(selectors, action_menu, 177, _action)
 for selector: OptionButton in [subject_menu, action_menu]:
  selector.size_flags_horizontal = SIZE_EXPAND_FILL
  selector.clip_text = true
  selector.get_popup().max_size.y = 620
 family_menu.clip_text = true
 family_menu.get_popup().max_size.y = 620
 page_left = _button(level_bar, "‹", _page.bind(-1), "Previous page  [PgUp]")
 page_label.custom_minimum_size.x = 130
 page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 page_label.modulate = Art.CYAN
 level_bar.add_child(page_label)
 page_right = _button(level_bar, "›", _page.bind(1), "Next page  [PgDn]")
 tools = _row(body)
 for index: int in reference.Run.PLAY_CAMERAS: cameras.add_item(TablePresentation.CAMERA_NAMES[index], index)
 _menu(tools, cameras, 185, _camera)
 for index in [Group.FULL, Group.COURTS, Group.SCENERY]:
  var tab := _button(tools, GROUPS[index], _group.bind(index))
  tab.theme_type_variation = &"SetupChoice"
  tab.toggle_mode = true
  tab.custom_minimum_size.x = 117
  level_tabs[index] = tab
 _expand(tools, Control.new())
 for preset: String in ["Front", "Side", "Back", "Top"]:
  var angle: Vector2 = {"Front": Vector2.ZERO, "Side": Vector2(PI/2, 0),
   "Back": Vector2(PI, 0), "Top": Vector2(0, PI/2)}[preset]
  _button(tools, preset, _preset.bind(angle))
 fit_button = _button(tools, "Fit", _fit_view, "Frame the full model in each tile  [F]")
 fit_button.toggle_mode = true
 _button(tools, "Game size", _reset_view, "Restore the gameplay camera at 1:1  [R]")
 _expand(tools, Control.new())
 grid_button = _button(tools, "Grid · 1 Ball", _toggle_grid, "One square equals one gameplay Ball diameter.")
 grid_button.toggle_mode = true
 grid_button.set_pressed_no_signal(guides)
 _button(tools, "−", _zoom.bind(1.0 / 1.15), "Zoom out")
 zoom_text.custom_minimum_size.x = 57
 zoom_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 tools.add_child(zoom_text)
 _button(tools, "+", _zoom.bind(1.15), "Zoom in")
 var workspace := _row(body)
 workspace.size_flags_vertical = SIZE_EXPAND_FILL
 _expand(workspace, grid)
 grid.resized.connect(_layout)
 workspace.add_child(review)
 review.hide()
 add_child(review.overview)
 review.overview.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 12)
 save_timer.one_shot = true
 save_timer.wait_time = 0.4
 save_timer.timeout.connect(_save_review)
 add_child(save_timer)
 review.jump.connect(_jump)
 review.changed.connect(_review_changed)
 _review_changed()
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
 flight_button = _button(controls, "Turn flight", _steer, "Switch Flight steering  [F]")

func _level() -> bool:
 return group >= Group.DECOR

func _toggle_review() -> void:
 review._cancel()
 review.visible = not review.visible
 review_button.set_pressed_no_signal(review.visible)
 _light_actors()
 _review_changed()
 _save_review()

func _light_actors() -> void:
 if _level(): return
 if review.visible:
  if not lights or lights.theme_definition.theme_id != review.zone:
   if lights: lights.free()
   lights = Card.Piece.new()
   reference.add_child(lights)
   lights.prepare_lights(Catalog.Registry.create(review.zone), review.book.combinations[review.zone][review.variant])
   reference.camera.make_current()
  elif light_id != review.variant:
   lights.relight(review.book.combinations[review.zone][review.variant])
  light_id = review.variant
 for card in cards: card.light_actor(lights if review.visible else null)

func _jump(zone_id: String, variant_id: String) -> void:
 if not _level():
  zone = zone_id
  zone_menu.select(Catalog.Registry.IDS.find(zone_id))
  review.select(zone_id, variant_id)
  _light_actors()
  _review_changed()
 elif zone_id != zone:
  action = variant_id
  _zone(Catalog.Registry.IDS.find(zone_id))
 else:
  _action(variants.keys().find(variant_id))

func _review_changed() -> void:
 var count := review.book.counts(review.stage)
 var done := count[1] + count[2]
 review_button.text = "Review  %d/%d appearances" % [done, done + count[0]]
 if not restoring: save_timer.start()

func _save_review() -> void:
 if restoring: return
 save_timer.stop()
 review.book.last = {"open": review.visible, "collapsed": not review.notes.visible, "zone": review.zone, "variant": review.variant,
  "pass": review.stage, "group": GROUPS[group], "subject": subject, "action": action,
  "mode": view, "family": family_menu.text, "camera": cameras.selected, "fit": fit, "guides": guides,
  "zoom": zoom, "yaw": angles.x, "pitch": angles.y, "pan_x": pan.x, "pan_y": pan.y}
 review.book.save()
 review._saved()

func _resume() -> void:
 var last := review.book.last
 var index := Catalog.Registry.IDS.find(last.get("zone"))
 if index < 0: return
 zone_menu.select(index)
 review.set_pass(clampi(int(last.get("pass", 0)), 0, Review.Book.PASSES.size() - 1))
 review.show()
 review_button.set_pressed_no_signal(true)
 var previous_group := GROUPS.find(last.get("group"))
 _group(previous_group if previous_group >= 0 else Group.DECOR)
 if _level():
  for i in family_menu.item_count:
   if family_menu.get_item_text(i) == last.get("family"):
    _family(i)
    break
 else:
  zone = Catalog.Registry.IDS[index]
  var appearances: Dictionary = review.book.combinations[zone]
  review.select(zone, last.variant if appearances.has(last.get("variant")) else appearances.keys()[0])
 if names.has(last.get("subject")): subject = last.subject
 action = str(last.get("action", action))
 _mode(clampi(int(last.get("mode", 0)), 0, View.SOLO))
 _camera(clampi(int(last.get("camera", 0)), 0, cameras.item_count - 1))
 fit = _level() and last.get("fit", true)
 if guides != last.get("guides", true): _toggle_grid()
 zoom = clampf(float(last.get("zoom", 1.0)), 0.025, MAX_ZOOM)
 angles = Vector2(float(last.get("yaw", 0)), float(last.get("pitch", angles.y)))
 pan = Vector2(float(last.get("pan_x", 0)), float(last.get("pan_y", 0)))
 _apply_camera()

func _exit_tree() -> void:
 if not restoring and (review.visible or not save_timer.is_stopped()): _save_review()

func _zone(index: int) -> void:
 zone = Catalog.Registry.IDS[index]
 zone_menu.select(index)
 definition = Catalog.Registry.create(zone)
 variants = review.book.combinations[zone]
 if group == Group.DECOR: models = Catalog.decor(definition.create_decor(null))
 if not variants.has(action): action = variants.keys()[0]
 _family(maxi(0, family_menu.selected))

func _level_group() -> void:
 match group:
  Group.GEOMETRY: models = Catalog.geometry()
  Group.MECHANICS: models = Catalog.mechanics()
  Group.ACTS: models = Catalog.acts()
  Group.EFFECTS: models = Catalog.effects()
  Group.FULL:
   models = {"showcase": {"title": "Full mechanics review", "family": "All four courts", "path": Catalog.SHOWCASE}}
  Group.COURTS: models = Catalog.courts()
  Group.SCENERY: models = Catalog.backgrounds()
 family_menu.clear()
 family_menu.add_item({Group.DECOR: "All sizes", Group.GEOMETRY: "All shapes",
  Group.MECHANICS: "All types"}.get(group, "All"))
 if not definition:
  _zone(zone_menu.selected)
  return
 if group == Group.DECOR: models = Catalog.decor(definition.create_decor(null))
 _family(0)

func _family(index: int) -> void:
 if family_menu.item_count == 1:
  var families := []
  for model: Dictionary in models.values():
   if not model.family in families:
    families.append(model.family)
    family_menu.add_item(model.family)
  family_menu.visible = families.size() > 1 and group != Group.COURTS
 family_menu.select(index)
 names = {}
 for id: String in models:
  var model: Dictionary = models[id]
  if index > 0 and model.family != family_menu.text: continue
  var option: String = model.get("option", "")
  names[id] = model.title if option.is_empty() else model.title + " · " + option
 if not names.has(subject): subject = names.keys()[0] if not names.is_empty() else ""
 _subjects()
 _show_cards()

func _page_size() -> int:
 if group == Group.DECOR: return maxi(PAGE_SIZE, names.size())
 return 4 if group == Group.ACTS and view == View.ROSTER else PAGE_SIZE

func _page(by: int) -> void:
 if not _level() or view == View.SOLO: return
 var keys := actions.keys() if view == View.ACTIONS else names.keys()
 if keys.is_empty(): return
 var index := keys.find(action if view == View.ACTIONS else subject)
 var count := _page_size()
 var page := posmod(floori(float(index) / count) + by, ceili(float(keys.size()) / count))
 if view == View.ACTIONS: _action(page * count)
 else: _subject(page * count)

func _group(index: int) -> void:
 interval_start = 0.0
 seconds = 0.0
 var was_level := _level()
 group = index as Group
 group_menu.select(index)
 level_bar.visible = _level()
 for key: int in level_tabs:
  level_tabs[key].visible = _level()
  level_tabs[key].set_pressed_no_signal(key == group)
 flight_button.visible = group == Group.RUNNERS
 fit_button.visible = _level()
 modes[View.ACTIONS].text = "Variants" if _level() else "All actions"
 var parent := level_bar if _level() else tools
 if selectors.get_parent() != parent:
  selectors.reparent(parent, false)
  parent.move_child(selectors, 2 if _level() else 0)
 selectors.size_flags_horizontal = SIZE_EXPAND_FILL if _level() else SIZE_FILL
 if _level():
  if lights:
   lights.free()
   lights = null
  if not was_level: action = review.variant
  view = View.ROSTER
  _fit_view()
  _level_group()
  return
 if was_level:
  definition = null
  models.clear()
  variants = {}
  _reset_view()
 names = {}
 match group:
  Group.RUNNERS:
   for id: String in CharacterSpecials.CHARACTERS:
    names[id] = CharacterSpecials.CHARACTERS[id].display_name
  Group.BADNIKS: names = Visitors.ENEMIES
  Group.VISITORS: names = Visitors.visitors()
 _subjects()
 subject = names.keys()[0]
 action = "run" if group == Group.RUNNERS else "idle"
 _mode(View.ROSTER)

func _subjects() -> void:
 subject_menu.clear()
 for id: String in names: subject_menu.add_item(names[id])

func _mode(index: int) -> void:
 if index == View.SOLO and view != View.SOLO: previous = view
 view = index as View
 _show_cards()

func _subject(index: int) -> void:
 subject = names.keys()[index]
 _show_cards()

func _action(index: int) -> void:
 action = actions.keys()[index]
 if _level() and not cards.is_empty():
  # Changing the active variant in a comparison is only a selection.
  if view == View.ACTIONS:
   _highlight()
   _status()
   return
  pieces.clear()
  for card in cards:
   if card.action != action:
    card.variant = variants[action]
    card.action = action
    if card.actor and not card.unavailable:
     card.actor.relight(card.variant)
     card.sample(interval_start + seconds)
    if card.model.family == card.title and card.model.get("option", "").is_empty():
     card.detail = actions[action]
   pieces["|".join([zone, card.id, action])] = card
  _highlight()
  _status()
  return
 if action == "pose4": subject = "eggman"
 if not _level():
  interval_start = 0.0
  seconds = 0.0
 _show_cards()

func _options() -> void:
 match group:
  Group.RUNNERS: actions = Runner.actions_for("eggman" if view == View.ROSTER else subject)
  Group.BADNIKS: actions = Visitors.PATROL
  Group.VISITORS: actions = {"idle": "Idle"}
  _:
   actions = {}
   for key: String in variants: actions[key] = variants[key].name.trim_suffix(" · Authored")
 if not actions.has(action): action = actions.keys()[0]
 subject_menu.select(names.keys().find(subject))
 action_menu.clear()
 for key: String in actions: action_menu.add_item(actions[key])
 action_menu.select(actions.keys().find(action))
 action_menu.tooltip_text = action_menu.text
 for i in modes.size(): modes[i].set_pressed_no_signal(i == view)
 modes[View.ACTIONS].disabled = group == Group.VISITORS

func _show_cards() -> void:
 drag = null
 _options()
 for card in cards: card.hide()
 cards.clear()
 pending.clear()
 var keep := {}
 # Keep one loaded actor per model, plus only the current character's action sheet.
 if not sheet.is_empty() and sheet.values()[0].id != subject:
  for card: Card in sheet.values(): card.free()
  sheet.clear()
 if _level():
  var keys := actions.keys() if view == View.ACTIONS else names.keys()
  var chosen := action if view == View.ACTIONS else subject
  if view == View.SOLO and not names.is_empty(): keys = [chosen]
  if names.is_empty(): keys = []
  var count := _page_size()
  var start := floori(float(maxi(0, keys.find(chosen))) / count) * count
  var end := mini(start + count, keys.size())
  for i in range(start, end):
   var id: String = subject if view == View.ACTIONS else keys[i]
   var move: String = keys[i] if view == View.ACTIONS else action
   var key := "|".join([zone, id, move])
   keep[key] = true
   _show_card(pieces, key, id, move)
  page_label.text = "%d–%d of %d" % [start + 1, end, keys.size()] if view != View.SOLO else "Single"
  if view == View.ACTIONS: page_label.text = "%d appearances" % keys.size()
  elif group == Group.FULL: page_label.text = "Full level"
  if keys.is_empty(): status.text = "No saved Acts available"
  page_left.disabled = keys.size() <= count
  page_right.disabled = page_left.disabled
 else:
  match view:
   View.ROSTER:
    for id: String in names: _show_card(roster, id, id, action)
   View.ACTIONS:
    for key: String in actions: _show_card(sheet, key, subject, key)
   View.SOLO: _show_card(roster, subject, subject, action)
 for key: String in pieces.keys():
  if not keep.has(key):
   pieces[key].queue_free()
   pieces.erase(key)
 _light_actors()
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
 if _level():
  card.model = models[id]
  card.definition = definition
  card.variant = variants[move]
  card.action = move
  card.detail = names[id] if view == View.ACTIONS else card.model.family
  if view != View.ACTIONS and not card.model.get("option", "").is_empty():
   card.title = card.model.title
   card.detail = card.model.option
  elif view != View.ACTIONS and card.detail == card.title: card.detail = actions[move]
 else:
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
  return "Charging curl" if move == "launch" else "Held curl"
 if move == "ball": return {"sage": "Cyber Ball", "chaos": "Water sphere"}.get(id, "Spin ball")
 if move == "spring": return "Ring Dash"
 if id == "chaos": return "Tidal glide"
 if id == "sage": return "Boost hover"
 return "Boost run" if move == "run" else "Loop run"

func _layout() -> void:
 if cards.is_empty(): return
 var columns := 1
 if _level():
  columns = mini(cards.size(), 2 if cards.size() <= 4 else (3 if cards.size() <= 6 else 4))
  if cards.size() > PAGE_SIZE: columns = 5
 elif view == View.ROSTER: columns = [7, 3, 5][group]
 elif view == View.ACTIONS: columns = 3 if group == Group.BADNIKS else (5 if cards.size() > 12 else 4)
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
 subject_menu.tooltip_text = subject_menu.text
 action_menu.tooltip_text = action_menu.text
 if _level(): review.select(zone, action)
 review.selection = GROUPS[group] + " / " + names.get(subject, "")
 if not _level(): review.selection += " / " + actions[action]
 if review.visible: _review_changed()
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
   if group == Group.RUNNERS and not card.unavailable and card.action == "special" and card.actor.pose.motion == &"target_boost":
    var phase := "Wind-up" if card.actor.specials.windup_remaining > 0.0 else "Dash"
    clip += "    /    %s · %.0f× stride rate" % [phase, card.actor.pose.boost_stride_scale()]
   status.text = "%s    /    %s    /    %s" % [names[subject], actions[action], clip]
   status.tooltip_text = status.text

func _process(delta: float) -> void:
 if not pending.is_empty():
  var card: Card = pending.pop_front()
  card.mount()
  if review.visible and not _level(): card.light_actor(lights)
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
 fit_button.set_pressed_no_signal(fit)
 zoom_text.text = "%d%%" % roundi(zoom * 100)
 for card in cards:
  card.guides = guides
  card.fit = fit
  card.angles = angles
  card.pan = pan
  card.zoom = zoom
  card.individual_zoom = false
  card.aim()
  card.queue_redraw()

func _zoom(factor: float) -> void:
 zoom = clampf(zoom * factor, 0.025 if _level() else 0.25, MAX_ZOOM)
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
 if fit: _fit_view()
 else: _reset_view()
 _seek(seconds)

func _reset_view() -> void:
 fit = false
 _center_camera()

func _fit_view() -> void:
 fit = true
 _center_camera()

func _center_camera() -> void:
 zoom = 1.0
 pan = Vector2.ZERO
 _preset(Vector2(0, asin(clampf(reference.camera.basis.z.y, -1.0, 1.0))))

func _toggle_grid() -> void:
 guides = not guides
 grid_button.set_pressed_no_signal(guides)
 _apply_camera()

func _card_input(event: InputEvent, card: Card) -> void:
 if event is InputEventMouseButton:
  if not event.pressed:
   drag = null
   return
  if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
   var factor := 1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15
   if event.shift_pressed:
    card.zoom = clampf(card.zoom * factor, 0.025 if _level() else 0.25, MAX_ZOOM)
    card.individual_zoom = not is_equal_approx(card.zoom, zoom)
    card.aim()
    card.queue_redraw()
   else: _zoom(factor)
   return
  if event.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: return
  if review.notes.has_focus(): review.notes.release_focus()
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
 if review.overview.visible:
  if event.keycode == KEY_ESCAPE:
   review.overview.hide()
   get_viewport().set_input_as_handled()
  return
 if review.confirmation.visible and event.keycode == KEY_ESCAPE:
  review._cancel()
  get_viewport().set_input_as_handled()
  return
 if review.notes.has_focus():
  if event.keycode == KEY_ESCAPE:
   review.notes.release_focus()
   get_viewport().set_input_as_handled()
  return
 if event.echo and event.keycode not in [KEY_COMMA, KEY_PERIOD]: return
 match event.keycode:
  KEY_SPACE: _toggle_play()
  KEY_HOME: _restart()
  KEY_COMMA: _step(-1)
  KEY_PERIOD: _step(1)
  KEY_F:
   if _level(): _fit_view()
   else: _steer()
  KEY_PAGEUP, KEY_PAGEDOWN: _page(1 if event.keycode == KEY_PAGEDOWN else -1)
  KEY_R: _reset_view()
  KEY_V: _toggle_review()
  KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
   if not review.visible and not _level(): return
   var choices: Array = review.book.combinations[zone].keys()
   var selected := choices.find(review.variant)
   _jump(zone, choices[posmod(selected + (1 if event.keycode == KEY_BRACKETRIGHT else -1), choices.size())])
  KEY_F11: _toggle_fullscreen()
  KEY_LEFT, KEY_RIGHT: _action(posmod(action_menu.selected + (1 if event.keycode == KEY_RIGHT else -1), actions.size()))
  KEY_UP, KEY_DOWN:
   if not names.is_empty(): _subject(posmod(subject_menu.selected + (1 if event.keycode == KEY_DOWN else -1), names.size()))
  KEY_ESCAPE:
   if view == View.SOLO: _mode(previous)
   else: get_tree().quit()
  _: return
 get_viewport().set_input_as_handled()
