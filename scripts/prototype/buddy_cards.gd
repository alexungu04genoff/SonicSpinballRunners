extends RefCounted
## The rarity frame belongs to the card. Keyboard focus draws outside it.
const COLORS := {
 "Common": Color("89edb3"), "Rare": Color("57cfff"),
 "Epic": Color("cf96ff"), "Legendary": Color("ffda45")
}
static var _portraits := {}

## The supplied PNGs have different amounts of transparent padding.
## Fit the visible artwork once per texture, keeping the source files intact.
static func portrait_texture(path: String) -> Texture2D:
 if not _portraits.has(path):
  var texture: Texture2D
  if path.begins_with(preload("res://scripts/prototype/buddy_pilot.gd").PORTRAITS):
   # Pilot PNGs stay outside the import/export pipeline.
   var image := Image.load_from_file(path)
   image.generate_mipmaps()
   texture = ImageTexture.create_from_image(image)
  else:
   texture = load(path)
  var portrait := AtlasTexture.new()
  portrait.atlas = texture
  portrait.region = texture.get_image().get_used_rect()
  _portraits[path] = portrait
 return _portraits[path]

static func box(fill: Color, edge := Color.TRANSPARENT, thickness := 0, radius := 10) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color = fill
 style.set_corner_radius_all(radius)
 style.set_border_width_all(thickness)
 style.border_color = edge
 return style

static func focus_frame(button: Button) -> void:
 var focus := box(Color.TRANSPARENT, Color.WHITE, 2, 13)
 focus.draw_center = false
 focus.set_expand_margin_all(3)
 button.add_theme_stylebox_override("focus", focus)

static func style_offer(button: Button, rarity: String) -> void:
 var edge: Color = COLORS[rarity]
 button.add_theme_stylebox_override("normal", box(Color("192b48"), edge, 2))
 button.add_theme_stylebox_override("hover", box(Color("29456b"), edge, 2))
 button.add_theme_stylebox_override("pressed", box(Color("335782"), edge, 2))
 button.add_theme_stylebox_override("disabled", box(Color("101f39"), edge, 2))
 focus_frame(button)

static func mat(portrait: TextureRect, rarity := "") -> PanelContainer:
 var panel := PanelContainer.new()
 panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
 var style := box(Color("ffe9a8") if rarity == "Legendary" else Color("c7e8ff"), Color.TRANSPARENT, 0, 7)
 style.set_content_margin_all(5)
 panel.add_theme_stylebox_override("panel", style)
 panel.add_child(portrait)
 return panel

## Flash the portrait surround once, even when the draft has paused the level.
static func reveal_legendary(panel: PanelContainer) -> void:
 var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
 style.shadow_size = 10
 style.shadow_color = Color("ffda45", 0.0)
 var glow := panel.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
 glow.set_trans(Tween.TRANS_SINE)
 glow.tween_property(style, "shadow_color:a", 0.95, 0.22)
 glow.parallel().tween_property(style, "bg_color", Color("fffce0"), 0.22)
 glow.tween_property(style, "shadow_color:a", 0.0, 0.58)
 glow.parallel().tween_property(style, "bg_color", Color("ffe9a8"), 0.58)

static func _text(parent: Control, caption: String, font_size: int, color: Color) -> Label:
 var label := Label.new()
 label.text = caption
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 label.add_theme_font_size_override("font_size", font_size)
 label.add_theme_color_override("font_color", color)
 parent.add_child(label)
 return label

static func slot(card: Dictionary, level: int, portrait: TextureRect, remove := Callable()) -> PanelContainer:
 var panel := PanelContainer.new()
 panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 panel.custom_minimum_size = Vector2(124, 54)
 if card.is_empty():
  panel.add_theme_stylebox_override("panel", box(Color("0f213c"), Color("304967"), 1))
  _text(panel, "Empty", 17, Color("96b0cb"))
  return panel
 var edge: Color = COLORS[card.rarity]
 var frame := box(Color("192b48"), edge, 2)
 frame.set_content_margin_all(7 if remove.is_valid() else 5)
 panel.add_theme_stylebox_override("panel", frame)
 panel.name = "Equipped_" + card.id
 panel.tooltip_text = "%s · %s · Level %d\n%s" % [card.name, card.rarity, level, card.descriptions[level - 1]]
 var stack := VBoxContainer.new()
 stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
 stack.add_theme_constant_override("separation", 2)
 panel.add_child(stack)
 portrait.custom_minimum_size = Vector2(48, 48)
 if remove.is_valid():
  stack.add_child(mat(portrait, card.rarity))
  _add_remove_button(portrait, card, remove)
 else:
  panel.focus_mode = Control.FOCUS_ALL
  panel.accessibility_name = panel.tooltip_text
  panel.focus_entered.connect(func(): frame.border_color = Color.WHITE)
  panel.focus_exited.connect(func(): frame.border_color = edge)
  stack.add_child(portrait)
 var title := _text(stack, card.name, 18, Color.WHITE)
 title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 title.size_flags_vertical = Control.SIZE_EXPAND_FILL
 _text(stack, "%s  ·  Lv.%d" % [card.rarity, level], 15, edge)
 return panel

static func _add_remove_button(portrait: TextureRect, card: Dictionary, remove: Callable) -> void:
 var minus := Button.new()
 minus.name = "Remove_" + card.id
 minus.accessibility_name = "Remove " + card.name
 minus.tooltip_text = "Remove %s and free this slot" % card.name
 minus.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 # Keep the 22 px button face inside a forgiving 32 px pointer target.
 var colors := {"normal": "923446", "hover": "cd4259", "pressed": "742331"}
 for state: String in colors:
  var style := box(Color(colors[state]), Color.TRANSPARENT, 0, 6)
  style.set_expand_margin_all(-5)
  minus.add_theme_stylebox_override(state, style)
 var focus := box(Color.TRANSPARENT, Color.WHITE, 2, 9)
 focus.set_expand_margin_all(-2)
 minus.add_theme_stylebox_override("focus", focus)
 portrait.add_child(minus)
 minus.size = Vector2(32, 32)
 minus.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, -4)
 # A centered bar avoids the font's baseline offset.
 var bar := ColorRect.new()
 bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
 minus.add_child(bar)
 bar.size = Vector2(10, 2)
 bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
 minus.pressed.connect(remove.bind(card.id))
