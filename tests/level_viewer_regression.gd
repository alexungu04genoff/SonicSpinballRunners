extends SceneTree
## Exercise the same viewer and local review file without opening a player save.
const Viewer = preload("res://experiments/animation_viewer/viewer.gd")
const Book = Viewer.Review.Book
const Catalog = Viewer.Catalog
var viewer: Viewer
var failures := 0
var checks := 0
var path := "user://animation_viewer/test-%s.json" % Time.get_ticks_usec()

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(message)

func open() -> void:
 viewer = preload("res://experiments/animation_viewer/viewer.tscn").instantiate()
 viewer.review.book = Book.new(path)
 root.add_child(viewer)
 viewer._toggle_play()

func ready_cards() -> void:
 while not viewer.pending.is_empty(): await process_frame
 await process_frame
 for tile in viewer.cards:
  check(not tile.unavailable and tile.actor.bounds.size.length() > 0, "Renderable " + tile.title)
  check(tile.actor.focus.is_finite() and tile.pixels_per_ball > 0, "Framed " + tile.title)
  check(not tile.actor.ball.is_inside_tree() and not tile.actor.is_processing(), "No live gameplay")

func run() -> void:
 root.size = Vector2i(1280, 900)
 open()
 var ui := viewer.review
 var book := ui.book
 check(book.counts(0) == [96, 0, 0] and book.counts(1) == [96, 0, 0], "Two independent 16 × 6 passes")
 var source: ActGeometry = ActGeometry.load_document(Catalog.SHOWCASE).document
 var before := source.fingerprint()
 var tuning := PhysicsTuning.new()
 var controls := PlaygroundInput.new()
 var ball := PlaygroundBall.new()
 var runtime := AuthoredActRuntimeCompiler.compile(source, tuning, controls, ball)
 var unsupported := []
 for slot: Dictionary in source.decor_slots:
  if not Catalog.Slots.supported_by_terrain(slot.position, runtime.terrain, source.cell_size):
   unsupported.append(slot.slot_id)
 runtime.root.free()
 ball.free()
 controls.free()
 tuning.free()
 var total := 0
 for zone: String in Catalog.Registry.IDS:
  check(book.combinations[zone].size() == 6, "Run Setup appearances for " + zone)
  var skin: RefCounted = Catalog.Registry.create(zone).create_decor(null)
  var entries := Catalog.decor(skin)
  var document: ActGeometry = source.copy_document()
  Catalog.cover_decor(document, skin)
  var actual := {}
  for slot: Dictionary in document.decor_slots:
   if slot.slot_id in unsupported: continue
   actual[slot.slot_type + "/" + skin.resolve(document.decor_identity(), slot)] = true
  for key: String in entries:
   var slot: Dictionary = entries[key].slot
   check(key == slot.slot_type + "/" + skin.resolve("", slot) and actual.has(key), "Fixed model and showcase coverage " + zone + "/" + key)
  total += entries.size()
 check(before == source.fingerprint(), "Showcase checks leave the source Act unchanged")
 var hardware := Catalog.mechanics()
 for model: Dictionary in Catalog.Objects.definitions():
  check(hardware.values().any(func(item): return item.kind == model.id), "Object library " + model.id)
  check(source.gameplay_objects.any(func(item): return item.type == model.id), "Full Act " + model.id)
 check(Catalog.geometry().size() == Catalog.Shapes.definitions().size() + 1, "Every shape plus deck")
 viewer._group(Viewer.Group.DECOR)
 viewer._toggle_review()
 viewer._family(4)
 viewer._subject(viewer.names.keys().find("landmark/palm_island"))
 viewer._mode(Viewer.View.ACTIONS)
 await ready_cards()
 check(viewer.cards.size() == 6 and book.entries.is_empty(), "Opening the comparison records no decision")
 ui.show_overview()
 check(ui.matrix.get_child_count() == 112, "All 96 choices appear beside the 16 Zone labels")
 ui._jump("green_hill", "GH1")
 ui.notes.insert_text_at_caret("Check the curve.\nPalm Island — base")
 await process_frame
 check(book.counts(0) == [96, 0, 0], "Notes never approve a variant")
 ui.state.select(1)
 ui.state.item_selected.emit(1)
 ui.set_pass(1)
 check(ui.notes.text.is_empty() and ui.state.selected == 0, "Polish starts blank")
 ui.state.select(2)
 ui.state.item_selected.emit(2)
 check(ui.confirmation.visible and book.counts(1) == [96, 0, 0], "Approval needs explicit whole-appearance confirmation")
 ui._jump("green_hill", "GH2")
 check(not ui.confirmation.visible and ui.notes.text.is_empty(), "A pending approval cannot transfer")
 ui._jump("green_hill", "GH1")
 ui.state.select(2)
 ui.state.item_selected.emit(2)
 ui._approve()
 ui.notes.insert_text_at_caret("Optional rim tint")
 await process_frame
 check(book.counts(0) == [95, 1, 0] and book.counts(1) == [95, 0, 1], "Pass and appearance totals")
 ui._toggle_notes()
 viewer._mode(Viewer.View.SOLO)
 viewer._camera(1)
 viewer._preset(Vector2(0.39, 0.62))
 viewer.pan = Vector2(0.06, -0.02)
 viewer._zoom(1.3)
 viewer._seek(0.73)
 var actor = viewer.cards[0].actor
 var camera := viewer.cards[0].stage.camera
 await ready_cards()
 var transform := camera.transform
 var size := camera.size
 var original: Color = actor._key_light.light_color
 viewer._action(2)
 check(viewer.cards[0].actor == actor and viewer.subject == "landmark/palm_island", "Variant switch keeps the object")
 check(camera.transform.is_equal_approx(transform) and camera.size == size and viewer.seconds == 0.73, "Camera, zoom, pan and playhead remain fixed")
 viewer._action(1)
 check(actor._key_light.light_color == original, "Restoring the original light")
 viewer.free()
 await process_frame
 open()
 await ready_cards()
 ui = viewer.review
 check(ui.visible and not ui.notes.visible and ui.notes.text == "Optional rim tint", "Restore collapsed notes on reopen")
 check(viewer.view == Viewer.View.SOLO and viewer.subject == "landmark/palm_island" and viewer.action == "GH1", "Restore exact selection")
 check(viewer.cards[0].stage.camera.transform.is_equal_approx(transform) and viewer.cameras.selected == 1, "Camera survives reopen")
 ui.set_pass(0)
 check(ui.state.selected == 1 and ui.notes.text == "Check the curve.\nPalm Island — base", "Major notes survive process-independent reload")
 ui._jump("casino_night", "default")
 check(ui.notes.text.is_empty() and ui.state.selected == 0, "Zone decisions are independent")
 viewer._group(Viewer.Group.GEOMETRY)
 viewer._page(1)
 await ready_cards()
 check(viewer.subject_menu.selected == Viewer.PAGE_SIZE and viewer.pieces.size() <= Viewer.PAGE_SIZE, "Only current page is retained")
 viewer._group(Viewer.Group.MECHANICS)
 viewer._subject(viewer.names.keys().find("spring/red"))
 viewer._mode(Viewer.View.SOLO)
 await ready_cards()
 viewer._seek(0.70)
 var pad: Node3D = viewer.cards[0].actor.visuals.gimmicks[0].pad
 var compressed := pad.position
 viewer._seek(0.0)
 check(not compressed.is_equal_approx(pad.position), "The spring rewinds")
 viewer._group(Viewer.Group.EFFECTS)
 await ready_cards()
 for time in [0.24, 0.52, 0.01]: viewer._seek(time)
 viewer._group(Viewer.Group.SCENERY)
 await ready_cards()
 check(viewer.cards.size() == 4, "Scenery and sky layers")
 viewer._group(Viewer.Group.COURTS)
 await ready_cards()
 check(viewer.cards.size() == 4, "Four separate courts")
 viewer._group(Viewer.Group.FULL)
 await ready_cards()
 var full = viewer.cards[0].actor
 check(full.decor_root.get_child_count() == source.decor_slots.size() - unsupported.size()
  and Array(full.skipped_decor_slots) == unsupported, "Only slots cut away by the launch lanes are omitted")
 check(full.ring_visuals.size() == RingField.document_records(source, "review").size(), "All rings are rendered")
 viewer._action(1)
 check(viewer.cards[0].actor == full, "A new lighting recipe reuses the full level")
 viewer._group(Viewer.Group.RUNNERS)
 check(viewer.names.has("sonic") and viewer.pieces.is_empty(), "Return to the existing runner grid")
 viewer._mode(Viewer.View.SOLO)
 while not viewer.pending.is_empty(): await process_frame
 var runner := viewer.cards[0]
 var world: WorldEnvironment = runner.stage.find_children("*", "WorldEnvironment", false, false)[0]
 var previous_light := world.environment
 var key := InputEventKey.new()
 key.pressed = true
 key.keycode = KEY_BRACKETRIGHT
 viewer._input(key)
 check(world.environment != previous_light and runner.action == "run" and viewer.subject == "sonic", "Cycle actor lighting without changing action")
 viewer._toggle_review()
 check(world.environment == runner.studio_environment, "Closing review restores portrait lighting")
 viewer.free()
 await process_frame
 var invalid := FileAccess.open(path, FileAccess.WRITE)
 invalid.store_string('{"version":2}')
 invalid.close()
 var future := Book.new(path)
 check(not future.save() and FileAccess.get_file_as_string(path) == '{"version":2}', "Preserve unrecognized review formats")
 for suffix in ["", ".bak"]:
  if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
 print("LEVEL_VIEWER | ", total, " props | ", checks, " checks | ", failures, " failures")
 quit(1 if failures else 0)
