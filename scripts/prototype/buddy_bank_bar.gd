extends PanelContainer
## Draft-only view. The run owns the balance, eligibility and purchase.
const Cards = preload("res://scripts/prototype/buddy_cards.gd")
const GOLD := Color("ffda45")

class BankRing extends Control:
 const RING = preload("res://assets/ui/hud/ring.png")
 var progress := 1.0

 func _draw() -> void:
  var center := size * 0.5
  var scale_up := 1.0 + 0.18 * sin(PI * progress)
  var extent := Vector2(maxf(0.13, absf(cos(TAU * progress))), 1.0) * 29.0 * scale_up
  draw_texture_rect(RING, Rect2(center - extent * 0.5, extent), false)
  if progress >= 1.0: return
  var glow := Color("fff3a7", sin(PI * progress))
  for i in 6:
   var at := center + Vector2.RIGHT.rotated(TAU * i / 6.0 + 0.45) * (12.0 + progress * 13.0)
   var ray := Vector2.UP * 4.0 * glow.a
   draw_line(at - ray, at + ray, glow, 2.0, true)
   draw_line(at - ray.orthogonal(), at + ray.orthogonal(), glow, 2.0, true)

func _text(parent: Control, caption: String, pixels: int, color: Color) -> Label:
 var label := Label.new()
 label.text = caption
 label.add_theme_font_size_override("font_size", pixels)
 label.add_theme_color_override("font_color", color)
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 parent.add_child(label)
 return label

func setup(buddies: RefCounted, change: int, reroll: Callable) -> Button:
 name = "RingBank"
 var panel := Cards.box(Color("152d51"), Color("315581"), 1, 10)
 panel.content_margin_left = 12
 panel.content_margin_right = 7
 panel.content_margin_top = 6
 panel.content_margin_bottom = 6
 add_theme_stylebox_override("panel", panel)
 var line := BoxContainer.new()
 line.add_theme_constant_override("separation", 8)
 add_child(line)
 var wallet := HBoxContainer.new()
 wallet.name = "BankSummary"
 wallet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 wallet.add_theme_constant_override("separation", 9)
 line.add_child(wallet)
 var icon := BankRing.new()
 icon.custom_minimum_size = Vector2(32, 34)
 icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
 wallet.add_child(icon)
 _text(wallet, "Ring Bank", 18, Color.WHITE)
 var balance := _text(wallet, str(buddies.ring_bank), 23, GOLD)
 balance.name = "BankBalance"
 var deposit: int = buddies.act_counters.get("rings_deposited", 0)
 var feedback := _text(wallet, "+%d this Act" % deposit, 15, Color("94eaca"))
 feedback.name = "BankDeposit"
 wallet.tooltip_text = "Each physical Ring banks once per Act. Retries keep your Rings. Spending never changes score."

 var actions := HBoxContainer.new()
 actions.add_theme_constant_override("separation", 12)
 actions.alignment = BoxContainer.ALIGNMENT_END
 line.add_child(actions)
 var price: int = buddies.reroll_cost()
 var missing: int = maxi(0, price - buddies.ring_bank)
 var available: bool = buddies.has_reroll()
 var reason := "No new offers" if not available else ("Need %d more" % missing if missing else "")
 var hint := _text(actions, reason, 15, Color("ffcead"))
 hint.name = "RerollHint"
 hint.visible = not reason.is_empty()
 var button := Button.new()
 button.name = "RerollBuddies"
 button.text = "Reroll  ·  %d Rings" % price
 button.accessibility_name = "Reroll Buddy offers for %d Rings. Bank balance %d. %s" % [price, buddies.ring_bank, reason]
 button.tooltip_text = reason if not reason.is_empty() else "Replace the offers. The price rises by %d Rings each time and resets next Act." % buddies.REROLL_INCREMENT
 button.disabled = not available or missing > 0
 button.custom_minimum_size = Vector2(166, 40)
 button.mouse_default_cursor_shape = Control.CURSOR_ARROW if button.disabled else Control.CURSOR_POINTING_HAND
 button.add_theme_font_size_override("font_size", 17)
 for state: String in ["normal", "hover", "pressed"]:
  var fill := GOLD if state == "normal" else Color("fff098" if state == "hover" else "efab31")
  button.add_theme_stylebox_override(state, Cards.box(fill, Color("ffe893"), 1, 8))
  button.add_theme_color_override("font_" + ("" if state == "normal" else state + "_") + "color", Color("102142"))
 button.add_theme_stylebox_override("disabled", Cards.box(Color("253e61"), Color("486282"), 1, 8))
 button.add_theme_color_override("font_disabled_color", Color("c2d1e8"))
 Cards.focus_frame(button)
 actions.add_child(button)
 button.pressed.connect(reroll)
 var fit := func():
  line.vertical = line.size.x < 575
  actions.alignment = BoxContainer.ALIGNMENT_CENTER if line.vertical else BoxContainer.ALIGNMENT_END
 line.resized.connect(fit)
 fit.call()
 if change != 0:
  if change < 0:
   feedback.text = "−%d spent" % -change
   feedback.add_theme_color_override("font_color", Color("ffe18a"))
  var pulse := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
  pulse.tween_method(func(t: float):
   icon.progress = t
   icon.queue_redraw()
   balance.pivot_offset = balance.size * 0.5
   balance.scale = Vector2.ONE * (1.0 + 0.16 * sin(PI * t)), 0.0, 1.0, 0.55)
 return button
