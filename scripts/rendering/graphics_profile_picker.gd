extends HBoxContainer
## Shared machine-local quality selector for the game and authoring Lab.
const Options := preload("res://scripts/rendering_options.gd")
signal applied(error: Error)
var persist := true
var picker := OptionButton.new()
var status := Label.new()

func _ready() -> void:
 var label := Label.new()
 label.text = "Graphics profile"
 add_child(label)
 picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 for id: String in Options.PROFILE_LABELS:
  picker.add_item(Options.PROFILE_LABELS[id])
  picker.set_item_metadata(picker.item_count - 1, id)
 picker.add_item("Custom")
 picker.set_item_disabled(picker.item_count - 1, true)
 add_child(picker)
 status.hide()
 add_child(status)
 picker.item_selected.connect(_choose)
 sync()

func sync() -> void:
 var settings := Options.quality()
 for i in picker.item_count - 1:
  if settings == Options.preset(picker.get_item_metadata(i)):
   picker.select(i)
   return
 picker.select(picker.item_count - 1)

func _choose(index: int) -> void:
 if index < 0 or index >= picker.item_count - 1: return
 var error := Options.update_quality(Options.preset(picker.get_item_metadata(index)), persist)
 sync()
 status.visible = error != OK
 if error != OK: status.text = error_string(error)
 applied.emit(error)
