extends VBoxContainer
## Run Setup and Pause edit the same percentages without changing the Type resources.
signal changed
const Physics = preload("res://scripts/prototype/run_physics.gd")
const Art = preload("res://scripts/prototype/menu_style.gd")
var configuration: RefCounted
var sliders := {}
var readouts := {}
var combo := CheckButton.new()
var preview := Label.new()
var dragging := false

func configure(config: RefCounted) -> void:
 configuration = config
 add_theme_constant_override("separation", 10)
 var header := HBoxContainer.new()
 add_child(header)
 _heading(header, "BALL MOVEMENT").size_flags_horizontal = SIZE_EXPAND_FILL
 var reset := Button.new()
 reset.text = "Reset physics"
 reset.theme_type_variation = &"SetupSecondary"
 reset.custom_minimum_size = Vector2(158, 40)
 reset.pressed.connect(func():
  configuration.physics = Physics.preferences()
  _sync()
  changed.emit())
 header.add_child(reset)
 for key: String in Physics.SLIDERS:
  if key == "bumper_boost": _heading(self, "SPEED BOOSTS")
  if key == "combo_boost":
   combo.text = "Scale speed with combo"
   combo.custom_minimum_size.y = 44
   combo.toggled.connect(func(enabled: bool):
    configuration.physics.scale_with_combo = enabled
    _sync_combo()
    changed.emit())
   add_child(combo)
  _slider(key, Physics.SLIDERS[key])
 preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 preview.add_theme_font_size_override("font_size", 19)
 add_child(preview)
 var help := Label.new()
 help.text = "Combo speed affects the fall limit, rolling, bumpers, flippers and loops. Gravity stays fixed."
 help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 help.add_theme_color_override("font_color", Color("b8cce8"))
 help.add_theme_font_size_override("font_size", 18)
 add_child(help)
 # Reset run setup can replace the preferences while this tab is hidden.
 visibility_changed.connect(func():
  if is_visible_in_tree(): _sync())
 _sync()

func _heading(parent: Container, title: String) -> Label:
 var label := Label.new()
 label.theme_type_variation = &"RaceHeading"
 label.text = title
 label.add_theme_font_size_override("font_size", 20)
 label.add_theme_color_override("font_color", Art.GOLD)
 label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 parent.add_child(label)
 return label

func _slider(key: String, spec: Dictionary) -> void:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 16)
 add_child(row)
 var label := Label.new()
 label.text = spec.label
 label.custom_minimum_size.x = 218
 label.add_theme_font_size_override("font_size", 20)
 row.add_child(label)
 var slider := HSlider.new()
 slider.accessibility_name = spec.label
 slider.max_value = spec.max
 slider.min_value = spec.min
 slider.step = 1 if key == "combo_boost" else 5
 slider.scrollable = false
 slider.size_flags_horizontal = SIZE_EXPAND_FILL
 slider.custom_minimum_size = Vector2(90, 40)
 row.add_child(slider)
 sliders[key] = slider
 var value := Label.new()
 value.custom_minimum_size.x = 88
 value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 value.add_theme_font_size_override("font_size", 22)
 value.add_theme_color_override("font_color", Art.CYAN)
 row.add_child(value)
 readouts[key] = value
 slider.drag_started.connect(func(): dragging = true)
 slider.drag_ended.connect(func(moved: bool):
  dragging = false
  if moved: changed.emit())
 slider.value_changed.connect(func(amount: float):
  configuration.physics[key] = roundi(amount)
  _show_value(key)
  if key == "combo_boost": _sync_combo()
  if not dragging: changed.emit())

func _show_value(key: String) -> void:
 var prefix := "+" if key.ends_with("_boost") else ""
 readouts[key].text = prefix + "%d%%" % configuration.physics[key]

func _sync() -> void:
 for key: String in sliders:
  sliders[key].set_value_no_signal(configuration.physics[key])
  _show_value(key)
 combo.set_pressed_no_signal(configuration.physics.scale_with_combo)
 _sync_combo()

func _sync_combo() -> void:
 var enabled := combo.button_pressed
 var amount: int = configuration.physics.combo_boost
 sliders.combo_boost.editable = enabled
 sliders.combo_boost.focus_mode = FOCUS_ALL if enabled else FOCUS_NONE
 sliders.combo_boost.get_parent().modulate.a = 1.0 if enabled else 0.5
 preview.text = "×1   +0%%        ×2   +%d%%        ×3   +%d%%        ×4   +%d%%" % [amount, amount * 2, amount * 3]
 preview.add_theme_color_override("font_color", Art.GOLD if enabled else Color("8ba3c4"))
