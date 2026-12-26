extends SceneTree
## Drive the real draft controls without waiting for a whole Zone to load.
const Buddies = preload("res://scripts/prototype/buddies.gd")
const Cards = preload("res://scripts/prototype/buddy_cards.gd")
const Terms = preload("res://scripts/prototype/mechanic_terms.gd")

class Draft extends "res://scripts/prototype/session.gd":
 func _ready() -> void:
  overlay = CanvasLayer.new()
  add_child(overlay)
  set_process(false)

class TestRun extends Node:
 var buddies := Buddies.new()
 var specials := {"definition": preload("res://data/characters/sonic.tres")}
 var pending_act := {"plan": {"theme": "green_hill", "act": 1, "sequence": 4}}
 var library := {"themes": {"green_hill": {"display_name": "Green Hill"}}}
 var results := [{"normal_score": 1500, "score": 1700, "team_contributions": {"score": 75}, "buddy_contributions": {"chao": 125}}]
 var started := false
 func remove_buddy(id: String) -> bool: return buddies.remove(id)
 func reroll_buddies() -> bool: return buddies.reroll()
 func choose_buddy(id: String, selection: String) -> bool: return buddies.choose(id, selection)

var ui := Draft.new()
var game := TestRun.new()
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error("FAIL | " + label)

func find_control(id: String) -> Control:
 return ui.overlay_root.find_child(id, true, false)

func settle() -> void:
 for i in 6: await process_frame

func press(code: int) -> void:
 for down in [true, false]:
  var event: InputEvent
  if code < JOY_BUTTON_MAX:
   event = InputEventJoypadButton.new()
   event.device = 2
   event.button_index = code
  else:
   event = InputEventKey.new()
   event.keycode = code
  event.pressed = down
  root.push_input(event, true)

func steer(value: float) -> void:
 var event := InputEventJoypadMotion.new()
 event.axis = JOY_AXIS_LEFT_X
 event.axis_value = value
 event.device = 2
 Input.parse_input_event(event)
 Input.flush_buffered_events()
 await process_frame

func click(button: Button) -> void:
 var motion := InputEventMouseMotion.new()
 motion.position = button.get_global_rect().get_center()
 root.push_input(motion, true)
 await process_frame
 check(root.gui_get_hovered_control() == button, "Can point at " + button.name)
 for down in [true, false]:
  var event := InputEventMouseButton.new()
  event.position = motion.position
  event.button_index = MOUSE_BUTTON_LEFT
  event.pressed = down
  root.push_input(event, true)
 await settle()

func run() -> void:
 if "--narrow" in OS.get_cmdline_user_args():
  root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
  root.size = Vector2i(480, 720)
 root.add_child(ui)
 ui.game = game
 ui.add_child(game)
 for id in ["chip", "caliburn", "cubot", "chao", "chao", "orca", "shahra", "rc_tornado"]:
  check(game.buddies.choose(id), "Equip " + id)
 var hand := game.buddies.draft_cards({"acts":1, "challenge":true, "ring":true, "bumper":true})
 ui._on_draft_started(game.results.back(), hand)
 await settle()
 var slots: Control = find_control("EquippedBuddies")
 check(slots.get_child_count() == 5 and slots.visible, "All five slots visible without opening an inspector")
 check(ui.panel_scroll.scroll_vertical == 0 and slots.get_global_rect().end.y <= root.get_visible_rect().size.y, "Initial focus keeps the equipped row in view")
 check(slots.find_children("Remove_*", "Button", true, false).size() == 5 and not find_control("Remove_shahra"), "Only persistent Buddies have a minus button")
 var minus: Button = find_control("Remove_cubot")
 minus.grab_focus()
 press(JOY_BUTTON_DPAD_RIGHT)
 check(find_control("Remove_chao").has_focus(), "D-pad moves between occupied slots at capacity")
 press(KEY_LEFT)
 check(minus.has_focus(), "Left returns to the previous minus without jumping to a card")
 var bar := minus.get_child(0) as ColorRect
 check(bar != null and bar.get_global_rect().get_center() == minus.get_global_rect().get_center(), "The minus stays centered independently of font metrics")
 var mat := minus.get_parent_control().get_parent_control().get_global_rect()
 var target := minus.get_global_rect()
 check(target.size == Vector2(32, 32) and target.position.y - mat.position.y == mat.end.x - target.end.x, "The pointer target has equal top and right insets")
 for id: String in game.buddies.levels:
  var card := Buddies.Catalog.definition(id)
  if not card.persistent: continue
  var frame := find_control("Equipped_" + id).get_theme_stylebox("panel")
  check(frame.border_color == Cards.COLORS[card.rarity], "Equipped rarity for " + id)
 var grid := find_control("BuddyOffers")
 check(grid.get_child_count() == 3 and grid.position.y > slots.position.y, "Three choices below the current build")
 for card in hand:
  var offer: Button = find_control("Buddy_" + card.id)
  check(offer.disabled and offer.get_theme_stylebox("disabled").border_color == Cards.COLORS[card.rarity], "Locked cards preserve rarity")
  var text := offer.find_children("*", "Label", true, false).map(func(label): return label.text)
  check(text.has("Use − above to free a slot") and offer.accessibility_name.contains("free a slot"), "A full roster points to the minus controls")
  var effect: RichTextLabel = offer.find_child("BuddyEffect", true, false)
  check(text.any(func(value): return value.begins_with(card.rarity.to_upper())) and effect.get_parsed_text() == card.description.replace("\n", " "), "Offer shows rarity and description")
 await click(find_control("Remove_cubot"))
 check(ui.state == "draft" and game.buddies.persistent_slots() == 4 and not find_control("Remove_cubot"), "Remove one Buddy without leaving the draft")
 for card in hand:
  var unlocked: Button = find_control("Buddy_" + card.id)
  check(unlocked != null and not unlocked.disabled and unlocked.get_theme_stylebox("normal").border_color == Cards.COLORS[card.rarity], "Unlock the same card with the same outline")
 var offers := find_control("BuddyOffers")
 if root.size.x < 768:
  offers.get_child(0).grab_focus()
 check(offers.get_child(0).has_focus(), "The first available offer has focus")
 press(JOY_BUTTON_DPAD_RIGHT)
 check(offers.get_child(1).has_focus(), "D-pad Right reaches the second offer instead of Return to menu")
 press(KEY_RIGHT)
 press(JOY_BUTTON_DPAD_RIGHT)
 check(offers.get_child(2).has_focus(), "Right reaches the last offer and stops")
 press(KEY_LEFT)
 press(JOY_BUTTON_DPAD_LEFT)
 check(offers.get_child(0).has_focus(), "Keyboard and D-pad can return through the offers")
 await steer(0.85)
 await steer(0.95)
 check(offers.get_child(1).has_focus(), "One stick deflection moves one card")
 await steer(0.0)
 await steer(-0.9)
 await steer(0.0)
 check(offers.get_child(0).has_focus(), "Returning the stick to neutral allows another step")
 press(KEY_ENTER)
 check(ui.state == "playing" and game.buddies.persistent_slots() == 5 and game.buddies.levels.has(hand[0].id), "New pick fills exactly one slot")
 await check_selectors()
 await check_bank()
 await check_extra_slots()
 await check_rarity()
 await check_keywords()
 print("RESULT | Buddy roster | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func check_selectors() -> void:
 game.buddies = Buddies.new()
 for id in ["knuckles_omochao", "orbot", "master_king_koco", "mini_mother_wisp"]:
  game.buddies.choose(id)
 # Exercise both selectors and an upgrade together independently of the draw weights.
 game.buddies._draft_targets = {"bumper":true, "spinner_tick":true, "enemy":true, "next_act":{"bumper":true}, "later_acts":[{"spinner_tick":true, "enemy":true}]}
 for id in ["lock_on_cartridge", "death_egg", "knuckles_omochao"]:
  game.buddies._append_offer(id)
 game.buddies._draft_open = true
 ui._on_draft_started(game.results.back(), game.buddies.draft_cards())
 await settle()
 var copy: OptionButton = find_control("Buddy_lock_on_cartridge").find_child("BuddyChoice", true, false)
 var category: OptionButton = find_control("Buddy_death_egg").find_child("BuddyChoice", true, false)
 var timing: Label = find_control("Buddy_lock_on_cartridge").find_child("BuddyTiming", true, false)
 find_control("Buddy_lock_on_cartridge").grab_focus()
 press(JOY_BUTTON_DPAD_DOWN)
 check(copy.has_focus(), "Down reaches the focused offer's selector")
 press(KEY_RIGHT)
 check(find_control("Buddy_death_egg").has_focus(), "Right exits the selector onto the next card")
 press(KEY_DOWN)
 check(category.has_focus(), "Keyboard reaches the bonus category")
 press(JOY_BUTTON_DPAD_UP)
 check(find_control("Buddy_death_egg").has_focus(), "Up returns from the selector to its offer")
 if find_control("BuddyOffers").columns < 3:
  press(KEY_DOWN)
  press(KEY_DOWN)
  check(find_control("Buddy_knuckles_omochao").has_focus(), "Down from a selector reaches the next row before the footer")
 # Scroll back to the roster before switching to the mouse on stacked layouts.
 await settle()
 find_control("BuddySlots").grab_focus()
 await settle()
 check(timing.text == "Next Act" and ui._card_option(category) == "bumper", "Both selectors begin with a reachable bonus")
 copy.select(1)
 copy.item_selected.emit(1)
 category.select(2)
 category.item_selected.emit(2)
 check(timing.text == "In 2 Acts" and find_control("Buddy_death_egg").accessibility_name.contains("In 2 Acts"), "Both the visible label and accessibility hint follow the selected source")
 await click(find_control("Remove_knuckles_omochao"))
 copy = find_control("Buddy_lock_on_cartridge").find_child("BuddyChoice", true, false)
 category = find_control("Buddy_death_egg").find_child("BuddyChoice", true, false)
 check(copy.item_count == 1 and ui._card_option(copy) == "orbot", "Only the surviving copy target remains")
 check(ui._card_option(category) == "enemy", "The chosen Death Egg category survives a removal")
 var offered := game.buddies.draft_cards()
 var upgrade := offered.filter(func(card): return card.id == "knuckles_omochao")
 check(upgrade.size() == 1 and upgrade[0].level == 1 and not upgrade[0].acquired, "A removed upgrade becomes a level-one pick")
 await click(find_control("Remove_orbot"))
 check(not find_control("Buddy_lock_on_cartridge") and not game.buddies.choose("lock_on_cartridge", "orbot"), "Removing the last target invalidates a copy offer")
 check(find_control("BuddyOffers").get_child_count() == 2, "No extra roll replaces the invalid card")

func check_bank() -> void:
 game.buddies = Buddies.new()
 var build := game.buddies
 for id in ["yacker", "flicky", "cubot", "chao", "knuckles_omochao"]: build.choose(id)
 build.begin_act(3, false, 0)
 for i in 24: build.physical_ring_collected("trail:ring_%d" % i)
 build.cleared_act(true, true, true)
 var hand := build.draft_cards()
 var ids := func(card): return card.id
 ui._on_draft_started(game.results.back(), hand)
 await settle()
 var button: Button = find_control("RerollBuddies")
 check(not button.disabled and button.text.contains("20") and find_control("BankBalance").text == "24", "A full roster can spend its deposit")
 check(button.get_global_rect().end.x <= root.get_visible_rect().end.x, "Reroll stays inside the viewport")
 await click(button)
 var next := build.draft_cards().map(ids)
 check(next.size() == 3 and next.all(func(id): return id not in hand.map(ids)), "Paid draw replaces all three cards at capacity")
 check(ui.state == "draft" and build.ring_bank == 4 and find_control("RerollBuddies").disabled and find_control("RerollHint").text == "Need 26 more", "The next price explains the shortfall")
 await click(find_control("Remove_cubot"))
 check(build.draft_cards().map(ids) == next and build.reroll_cost() == 30 and build.ring_bank == 4, "A minus neither redeposits nor rerolls")
 check(build.offers().size() == 3, "Freeing one slot unlocks the paid offers")
 var draft: Dictionary = build.draft_history.front()
 check(draft.outcome == "open" and draft.hands.size() == 2 and draft.hands[0].removed.is_empty() and draft.hands[1].removed == [{"id":"cubot", "level":1}], "Removal is recorded against the paid hand exactly once")
 check(build.choose(next[0]) and draft.pick.id == next[0] and ui._draft_result(draft).contains("20 Rings spent") and ui._draft_result(draft).contains("Removed Cubot"), "Run details reconcile the pick, removal and spending")

func check_extra_slots() -> void:
 game.buddies = Buddies.new()
 var build := game.buddies
 for id in ["chocola", "red_wisp", "cyan_wisp", "game_gear", "pixel_chao"]:
  build.choose(id)
 for id in ["magic_lamp", "cubot", "merlina"]: build._append_offer(id)
 build._draft_open = true
 ui._on_draft_started(game.results.back(), build.draft_cards())
 await settle()
 for id in ["magic_lamp", "merlina"]:
  var offer: Button = find_control("Buddy_" + id)
  var caption := "+1 SLOT" if id == "magic_lamp" else "+2 SLOTS"
  check(not offer.disabled and offer.accessibility_name.contains("No slot needed"), "Capacity unlocks fit a full roster")
  check(offer.find_children("*", "Label", true, false).any(func(label): return label.text.ends_with(caption)), "Capacity appears instead of a level")
 find_control("Buddy_magic_lamp").grab_focus()
 press(JOY_BUTTON_DPAD_RIGHT)
 check(find_control("Buddy_cubot").disabled and find_control("Buddy_merlina").has_focus(), "Right skips the locked offer at capacity")
 press(KEY_ENTER)
 check(build.slot_capacity() == 7 and build.persistent_slots() == 5, "Choosing Merlina opens two slots")
 for id in ["magic_lamp", "light_chaos_chao", "master_king_koco", "knuckles_omochao"]: build.choose(id)
 ui._on_draft_started(game.results.back(), build.draft_cards())
 await settle()
 var slots := find_control("EquippedBuddies")
 check(slots.get_child_count() == 8 and slots.find_children("Remove_*", "Button", true, false).size() == 8, "Run bonuses have no remove buttons or slot cost")
 check(slots.get_global_rect().end.x <= root.get_visible_rect().end.x, "All eight slots fit the screen width")
 check(build.draft_cards().any(func(card): return card.acquired and not card.needs_slot), "Expanded full loadout still offers an upgrade")
 (find_control("Remove_knuckles_omochao") as Button).pressed.emit()
 await settle()
 check(build.persistent_slots() == 7 and find_control("EquippedBuddies").get_child_count() == 8, "Removing Buddy eight leaves a free slot")

func check_rarity() -> void:
 game.buddies = Buddies.new()
 for id in ["flicky", "dark_chao", "chip", "master_king_koco"]:
  game.buddies.choose(id)
 game.buddies._draft_targets = {"ring":true, "future_pick":true, "acts":4, "next_act":{"ring":true}}
 for id in ["flicky", "rc_ufo", "merlina"]:
  game.buddies._append_offer(id)
 game.buddies._draft_open = true
 ui._on_draft_started(game.results.back(), game.buddies.draft_cards())
 await settle()
 var tiers := ["Common", "Rare", "Epic", "Legendary"]
 var slots := find_control("EquippedBuddies")
 for i in tiers.size():
  var slot := slots.get_child(i) as PanelContainer
  var labels := slot.find_children("*", "Label", true, false)
  check(slot.get_theme_stylebox("panel").border_color == Cards.COLORS[tiers[i]] and labels.back().text.begins_with(tiers[i]), "Matching roster label and frame for " + tiers[i])
 for card in game.buddies.draft_cards():
  var offer: Button = find_control("Buddy_" + card.id)
  var labels := offer.find_children("*", "Label", true, false)
  check(labels.any(func(label): return label.text.begins_with(card.rarity.to_upper()) and label.get_theme_color("font_color") == Cards.COLORS[card.rarity]), "Tier label has the matching color for " + card.name)
  check(offer.accessibility_name.contains(card.rarity) and offer.tooltip_text.contains(card.rarity), "Offer exposes its rarity in text")
  labels.append_array(offer.find_children("*", "RichTextLabel", true, false))
  check(labels.all(func(label): return offer.get_global_rect().grow(1).encloses(label.get_global_rect())), "Offer text stays inside the card for " + card.name)
 var gold := find_control("Buddy_merlina").get_child(0).get_child(0) as PanelContainer
 check(gold.get_theme_stylebox("panel").shadow_size > 0, "A newly revealed Legendary has a gold glow")
 await click(find_control("Remove_chip"))
 gold = find_control("Buddy_merlina").get_child(0).get_child(0) as PanelContainer
 check(gold.get_theme_stylebox("panel").shadow_size == 0, "Freeing a slot does not replay the reveal")

func check_keywords() -> void:
 var rich := Terms.description(16)
 root.add_child(rich)
 for id: String in Buddies.CATALOG:
  for effect: String in Buddies.CATALOG[id].descriptions:
   var words := Terms.highlight(rich, effect)
   check(not words.is_empty() and rich.get_parsed_text() == effect, "Keywords preserve the effect text for " + id)
 rich.free()
 var phrases := Terms.highlight(null, "Ring Link, Ring Links, RING LINK, Drop Target Banks, Special charge, together.")
 check(phrases == ["Ring Link", "Drop Target Bank", "Charge"], "Matching respects phrases, word boundaries and repeated mentions")
 for group: Dictionary in Terms.GROUPS.values():
  for term: String in group:
   var tree := Terms.related([term])
   var valid := true
   for child in tree:
    if tree.count(child) != 1 or Terms.highlight(null, Terms.definition(child)).any(func(word): return word not in tree):
     valid = false
   check(valid, "Nested definitions are complete and unique for " + term)
 var ship: Button = find_control("Buddy_rc_ufo")
 var hints := find_control("KeywordHelp")
 ship.grab_focus()
 await settle()
 var text: String = hints.copy.get_parsed_text()
 check(hints.visible and hints.topics == ["Physical Ring", "Virtual Ring", "Charge", "Ring Link", "Combo"]
  and text.contains(Terms.definition("Ring Link")) and text.contains(Terms.definition("Combo")), "RC Spaceship explains Ring Link and its combo requirement")
 check(ui.overlay_root.get_global_rect().encloses(hints.get_global_rect()) and not hints.get_global_rect().intersects(ship.get_global_rect()), "Help stays on screen and clear of the inspected card")
 var before: Dictionary = game.buddies.levels.duplicate()
 var lookup: Button = find_control("OpenKeywords")
 lookup.pressed.emit()
 await settle()
 check(ui.page_back.has_focus() and not hints.visible and find_control("KeywordIndex").is_visible_in_tree(), "Opening the reference hides draft help")
 ui.page_back.pressed.emit()
 check(lookup.has_focus() and game.buddies.levels == before and ui.state == "draft", "Reading help never spends a pick")
