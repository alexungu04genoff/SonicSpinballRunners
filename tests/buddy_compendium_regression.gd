extends SceneTree
## Exercise an isolated file and the actual collection grid without loading a run.
const Page = preload("res://scripts/prototype/buddy_compendium.gd")
const Book = Page.Collection
const Catalog = Page.Catalog
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if ok: return
 failures += 1
 push_error("FAIL | " + label)

func press_pad(button: JoyButton) -> void:
 for down in [true, false]:
  var event := InputEventJoypadButton.new()
  event.device = 2
  event.button_index = button
  event.pressed = down
  root.push_input(event, true)

func press_key(key: Key) -> void:
 for down in [true, false]:
  var event := InputEventKey.new()
  event.keycode = key
  event.pressed = down
  root.push_input(event, true)

func check_navigation(page: Page) -> void:
 var tiles := page.tiles.values().filter(func(tile): return tile.visible)
 var columns := page.grid.columns
 tiles[0].grab_focus()
 press_key(KEY_UP)
 check(root.gui_get_focus_owner() in page.filters.values(), "Up from the first row reaches the rarity filters")
 press_pad(JOY_BUTTON_DPAD_DOWN)
 check(tiles[0].has_focus(), "Down from the filters returns to the inspected portrait")
 press_pad(JOY_BUTTON_DPAD_RIGHT)
 check(tiles[1].has_focus() and page.tiles[page.selected] == tiles[1], "D-pad Right inspects the next visible portrait")
 press_key(KEY_DOWN)
 check(tiles[columns + 1].has_focus(), "Down follows the current column")
 press_pad(JOY_BUTTON_DPAD_UP)
 check(tiles[1].has_focus(), "D-pad Up returns to the previous row")
 tiles[columns - 1].grab_focus()
 press_key(KEY_RIGHT)
 check(tiles[columns].has_focus(), "Right crosses a row boundary without losing the grid")
 press_pad(JOY_BUTTON_DPAD_LEFT)
 check(tiles[columns - 1].has_focus(), "D-pad Left reverses the row change")
 tiles[-1].grab_focus()
 if page.spread.vertical: press_key(KEY_DOWN)
 else: press_pad(JOY_BUTTON_DPAD_RIGHT)
 check(page.detail.has_focus() and page.detail.get_theme_stylebox("panel").border_color == Color.WHITE, "Details show focus beyond the final portrait")
 if page.spread.vertical: press_pad(JOY_BUTTON_DPAD_UP)
 else: press_key(KEY_LEFT)
 check(tiles[-1].has_focus(), "Leaving details returns to the inspected portrait")

func run() -> void:
 var path := "user://buddy-test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
 var book := Book.new(path)
 check(book.count() == 0 and book.completion() == 0.0, "Empty collection")
 check(not book.record("", 1) and not book.record("fictional", 1) and not book.record("chao", 3), "Ignore skips, bad IDs and invalid levels")
 check(not FileAccess.file_exists(path), "No file before a successful pick")
 check(book.record("chao", 1) and book.record("chao", 2) and not book.record("chao", 1), "Best level survives a later level-one pick")
 check(book.count() == 1 and book.count("Common") == 1, "An upgrade counts once")
 var other := Book.new(path)
 check(book.record("shahra", 1) and other.record("merlina", 1), "A spent wish and a slot unlock both count")
 var reopened := Book.new(path)
 check(reopened.levels == {"chao": 2, "shahra": 1, "merlina": 1} and reopened.latest == "merlina", "Independent sessions preserve distinct discoveries")
 check(FileAccess.file_exists(path + ".bak") and reopened.error.is_empty(), "Previous collection backed up")

 root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
 root.size = Vector2i(1280, 900)
 var layout := VBoxContainer.new()
 root.add_child(layout)
 layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 layout.offset_right = -54
 var page := Page.new()
 preload("res://scripts/prototype/run_settings.gd").scroll_page(layout, page)
 page.open(reopened)
 for i in 4: await process_frame
 check(page.tiles.size() == Catalog.ENTRIES.size() and page.selected == "merlina", "Every Buddy has a slot and latest opens first")
 check(page.copy.get_child(1).text == "Merlina" and page.copy.get_child(2).text == "SLOT EXPANSION", "Collected slot reward shows its identity")
 check_navigation(page)
 page.tiles.cheese.grab_focus()
 check(page.selected == "cheese" and page.copy.get_child(1).text == "Undiscovered" and page.portrait.self_modulate == Color.BLACK, "Keyboard focus inspects a silhouette")
 check("Bonus Rack" in page.copy.get_child(-1).text and not page.tiles.cheese.tooltip_text.contains("Cheese"), "Show a clue without leaking the hidden name")
 page.tiles.chao.pressed.emit()
 check(page.portrait.self_modulate == Color.WHITE and page.copy.get_child(-1).text == Catalog.ENTRIES.chao.descriptions[1], "Select a collected portrait and read the actual upgrade")
 page.filters[""].grab_focus()
 press_pad(JOY_BUTTON_DPAD_RIGHT)
 press_key(KEY_RIGHT)
 check(page.filters.Rare.has_focus(), "Controller and keyboard move across rarity filters")
 press_key(KEY_ENTER)
 for i in 3: await process_frame
 var selected: Button = page.tiles[page.selected]
 press_pad(JOY_BUTTON_DPAD_DOWN)
 check(selected.has_focus() and Catalog.gameplay_rarity(page.selected) == "Rare", "Down from a rarity filter resumes its selected portrait")
 check_navigation(page)
 for tier: String in Catalog.DRAW_WEIGHTS:
  page.filters[tier].pressed.emit()
  var visible := page.tiles.keys().filter(func(id): return page.tiles[id].visible)
  check(page.tiles[page.selected].visible and visible.all(func(id): return Catalog.gameplay_rarity(id) == tier), "Rarity filter " + tier)
 page.filters[""].pressed.emit()
 root.size = Vector2i(480, 720)
 for i in 5: await process_frame
 check(page.spread.vertical and page.grid.columns >= 4 and page.detail.size.x <= 408 and page.detail.position.y > page.shelf.position.y, "Small windows stack the profile below the grid")
 check_navigation(page)
 check(Book.new(path).levels == reopened.levels and reopened.count() == 3, "Browsing cannot change progress")
 layout.free()

 for id: String in Catalog.ENTRIES:
  var entry: Dictionary = Catalog.ENTRIES[id]
  if entry.has("requires"): check(Page.HINTS.has(entry.requires), "Missing course hint for " + id)
  reopened.record(id, 1)
 var complete := Book.new(path)
 check(complete.completion() == 1.0 and complete.count() == Catalog.ENTRIES.size(), "Completion needs each distinct ID once")
 check(complete.levels.chao == 2 and complete.count("Legendary") == 2, "Completion preserves best levels and gameplay tiers")
 var file := FileAccess.open(path, FileAccess.WRITE)
 file.store_string('{"version":2}')
 file.close()
 var newer := Book.new(path)
 newer.record("chip", 1)
 check(not newer.error.is_empty() and FileAccess.get_file_as_string(path) == '{"version":2}', "Preserve an unrecognized save")
 for suffix in ["", ".bak"]: DirAccess.remove_absolute(path + suffix)
 print("RESULT | Buddy Compendium | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
