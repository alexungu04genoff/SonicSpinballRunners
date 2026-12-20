extends VBoxContainer
const Options = preload("res://scripts/rendering_options.gd")
const ProfilePicker = preload("res://scripts/rendering/graphics_profile_picker.gd")
const DETAILS := {
 "scale_percent": ["3D render scale", ["75%", "85%", "100%"]],
 "msaa": ["Multisample anti-aliasing", ["Off", "2×", "4×"]],
 "fxaa": ["Fast approximate anti-aliasing", ["Off", "On"]],
 "directional_shadow_resolution": ["Shadow resolution", ["1024", "2048", "4096", "8192"]],
 "directional_shadow_cascades": ["Shadow cascades", ["1", "2", "4"]],
}
var profile := ProfilePicker.new()
var crt_on_ui := CheckButton.new()
var pickers := {}
var status := Label.new()

func _ready() -> void:
 add_theme_constant_override("separation", 12)
 var heading := Label.new()
 heading.theme_type_variation = &"RaceHeading"
 heading.text = "VIDEO"
 heading.add_theme_font_size_override("font_size", 20)
 heading.add_theme_color_override("font_color", Color("ffda45"))
 heading.custom_minimum_size.y = 38
 heading.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
 add_child(heading)
 crt_on_ui.text = "Apply CRT to menus and HUD"
 crt_on_ui.tooltip_text = "Turn off to keep the CRT effect on the playfield only."
 crt_on_ui.custom_minimum_size.y = 42
 add_child(crt_on_ui)
 add_child(profile)
 profile.label.size_flags_horizontal = SIZE_EXPAND_FILL
 profile.picker.custom_minimum_size.y = 44
 profile.picker.accessibility_name = profile.label.text
 profile.applied.connect(func(_error: Error):
  status.hide()
  _sync())
 for key: String in DETAILS:
  if key == "fxaa" and not Options.smooth_filter_supported(): continue
  var row := HBoxContainer.new()
  row.add_theme_constant_override("separation", 12)
  add_child(row)
  var label := Label.new()
  label.text = DETAILS[key][0]
  label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  label.size_flags_horizontal = SIZE_EXPAND_FILL
  row.add_child(label)
  var picker := OptionButton.new()
  picker.custom_minimum_size = Vector2(130, 44)
  picker.size_flags_horizontal = SIZE_EXPAND_FILL
  picker.accessibility_name = label.text
  for choice: String in DETAILS[key][1]: picker.add_item(choice)
  row.add_child(picker)
  pickers[key] = picker
  picker.item_selected.connect(func(index: int):
   var error := Options.update_quality({key: Options.CHOICES[key][index]})
   status.visible = error != OK
   if error != OK: status.text = "Could not save graphics settings (%s)." % error_string(error)
   _sync())
 add_child(status)
 status.hide()
 var hint := Label.new()
 hint.text = "Changing a 3D quality setting updates the graphics profile."
 hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 hint.add_theme_color_override("font_color", Color("b8cce8"))
 add_child(hint)
 _sync()

func _sync() -> void:
 profile.sync()
 var quality := Options.quality()
 for key: String in pickers: pickers[key].select(Options.CHOICES[key].find(quality[key]))
