extends "res://tests/pinball_editor_regression.gd"
const Rings = preload("res://scripts/act_editor/ring_trails.gd")
const SCORING_PATH := "res://test-results/scoring-authoring.tres"
const LEGACY_PATH := "res://test-results/scoring-legacy-14.tres"

func run() -> void:
 if "--reopen-scoring" in OS.get_cmdline_user_args():
  var reopened := ActData.load_document(SCORING_PATH)
  quit(0 if reopened.document != null and reopened.document.fingerprint() == OS.get_cmdline_user_args()[-1] else 1)
  return
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-results"))
 root.size = Vector2i(1440, 1000)
 root.gui_embed_subwindows = true
 editor = EditorScene.instantiate()
 root.add_child(editor)
 await process_frame
 check(editor.document.score_target == 0 and not editor.score_target_enabled.button_pressed, "New Acts keep Free Play exits until a target is enabled")
 editor.score_target_enabled.button_pressed = true
 editor.score_target_field.value = 3456
 check(editor.document.score_target == 3456, "Act Markers checkbox and integer field author the target")
 editor.undo()
 check(editor.document.score_target == 3000, "Target tuning supports undo")
 editor.redo()
 check(editor.document.copy_document().score_target == 3456, "Redo and snapshots retain the Act target")
 editor.set_ring_trail(-1, {"start": Vector2(100, 300), "end": Vector2(200, 300), "spacing": 20.0})
 editor.canvas.select_ring(0)
 var id: String = editor.document.ring_trails[0].pattern_id
 check(not Rings.scoring_settings(editor.document.ring_trails[0]).bonus_rack, "Ordinary patterns start without rack bonuses")
 check(editor.document.ring_trails[0].timeout == 25.0 and editor.document.ring_trails[0].respawn_delay == 18.0, "New ordinary editor patterns use 25/18-second pacing")
 editor.ring_bonus_field.button_pressed = true
 check(editor.document.ring_trails[0].completion_bonus == 500 and editor.document.ring_trails[0].timeout == 12.0 and editor.document.ring_trails[0].respawn_delay == 11.0, "Switching to Bonus Rack uses clean 500/12/11 defaults")
 editor.ring_bonus_field.button_pressed = false
 check(editor.document.ring_trails[0].completion_bonus == 0 and editor.document.ring_trails[0].timeout == 25.0 and editor.document.ring_trails[0].respawn_delay == 18.0, "Untouched rack toggles back to clean ordinary 0/25/18 defaults")
 editor.ring_bonus_field.button_pressed = true
 editor._change_ring_scoring("completion_bonus", 750)
 editor._change_ring_scoring("timeout", 12.123456789012345)
 editor._change_ring_scoring("respawn_delay", 1.123456789012345)
 check(editor.document.ring_trails[0].bonus_rack and editor.document.ring_trails[0].completion_bonus == 750, "Selected pattern exposes optional rack rewards")
 editor.ring_bonus_field.button_pressed = false
 check(editor.document.ring_trails[0].completion_bonus == 750 and editor.document.ring_trails[0].timeout == 12.123456789012345 and editor.document.ring_trails[0].respawn_delay == 1.123456789012345, "Toggling preserves deliberate bonus and timer tuning")
 editor.ring_bonus_field.button_pressed = true
 editor.duplicate_selected()
 check(editor.document.ring_trails[1].pattern_id != id and editor.document.ring_trails[1].completion_bonus == 750, "Duplicate retains settings with an independent rack identity")
 editor.undo()
 editor.redo()
 var invalid: Resource = editor.document.copy_document()
 invalid.ring_trails[1].pattern_id = id
 check(not invalid.validation_errors().is_empty(), "Duplicate rack IDs cannot merge independent scoring objectives")
 for bad: Variant in [-1, 1.5, true, "3000", ActData.MAX_SCORE_TARGET + 1]:
  invalid = editor.document.copy_document()
  invalid.score_target = bad
  check(not invalid.validation_errors().is_empty(), "Malformed targets are rejected without numeric coercion")
 editor.choose_gameplay("spinner")
 pointer(Vector2(300, 250), true)
 pointer(Vector2(300, 250), false)
 editor.canvas.select_gameplay(0)
 editor.set_gameplay_property("target_ticks", 12.0)
 editor.set_gameplay_property("completion_bonus", 450.0)
 editor.set_gameplay_property("completion_enabled", false)
 var spinner: Dictionary = editor.document.gameplay_objects[0]
 check(spinner.properties.target_ticks == 12.0 and not spinner.properties.completion_enabled, "Spinner inspector accepts goal fields and disabling")
 editor.set_gameplay_property("target_ticks", 2.5)
 check(spinner.properties.target_ticks == 12.0, "Spinner target ticks must be integral")
 for type: String in ["switch_target", "wall_switch"]:
  editor.choose_gameplay(type)
  pointer(Vector2(150 + 100 * editor.document.gameplay_objects.size(), 400), true)
  pointer(Vector2(150 + 100 * (editor.document.gameplay_objects.size() - 1), 400), false)
 var members: Array[int] = [1, 2]
 editor.canvas.set_gameplay_selection(members)
 editor.create_switch_bank()
 check(editor.document.switch_banks[0].completion_bonus == 500.0 and editor.document.switch_banks[0].reset_delay == 0.0, "New banks award 500 once unless deliberately made repeatable")
 check(Objects.properties(editor.document.gameplay_objects[1]).score_reward == 25 and Objects.properties(editor.document.gameplay_objects[2]).score_reward == 25, "New floor and wall switches explicitly award 25 points")
 editor.document.grid_size = Vector2i(20, 20)
 editor._refresh()
 for type: String in ["lane_barrier", "spinner", "elevated_rail", "buzz_bomber"]:
  editor.choose_gameplay(type)
  var point := Vector2(250, 550 + 60 * (editor.document.gameplay_objects.size() - 3))
  pointer(point, true)
  pointer(point, false)
  if type in ["lane_barrier", "elevated_rail"]:
   pointer(point + Vector2(100, 0), true)
   pointer(point + Vector2(100, 0), false)
   var enter := InputEventKey.new()
   enter.pressed = true
   enter.keycode = KEY_ENTER
   editor.canvas._gui_input(enter)
 var modern: Array = editor.document.gameplay_objects
 check(modern[3].properties.lane_reward == 50 and modern[3].properties.completion_bonus == 500, "New Lane Set stores 50-point lanes and fixed 500 completion")
 check(modern[4].properties.tick_score == 5 and modern[4].properties.completion_enabled and modern[4].properties.target_ticks == 10 and modern[4].properties.completion_bonus == 300, "New Spinner explicitly stores 5/10/300 with its goal enabled")
 check(modern[5].properties.rings_enabled and modern[5].properties.ring_spacing == 35, "New Rail stores enabled Rings at 35 px")
 check(modern[6].properties.respawn_delay == 15, "New enemy explicitly stores the generic 15-second respawn property")
 editor.ring_scoring_defaults = {"bonus_rack": false, "completion_bonus": 0, "timeout": 25.0, "respawn_delay": 18.0}
 editor.set_ring_trail(-1, {"start": Vector2(500, 300), "end": Vector2(600, 300), "spacing": 20.0})
 check(editor.document.ring_trails.back().completion_bonus == 0 and not editor.document.ring_trails.back().bonus_rack, "New ordinary trail explicitly stores zero completion bonus")
 var fingerprint: String = editor.document.fingerprint()
 editor.auto_place_big()
 check(editor.save_to(SCORING_PATH), "Scoring settings save through the real Act Editor")
 check(editor.load_from(SCORING_PATH) and editor.document.fingerprint() == fingerprint, "Reload preserves exact target, rack timers, identities, spinner and bank settings")
 var clean_document: Resource = editor.document.copy_document()
 # Real Verify Act warnings must not become validation errors.
 editor.document.spawn_position = Vector2(100, 100)
 editor.document.gameplay_objects.append(Objects.make_placement("switch_target"))
 editor.document.gameplay_objects.back().position = Vector2(500, 400)
 editor.document.gameplay_objects.back().object_id = "zero_switch"
 editor.document.gameplay_objects.back().properties.score_reward = 0
 var duplicate: Dictionary = editor.document.switch_banks[0].duplicate(true)
 duplicate.bank_id = "duplicate_bank"
 duplicate.members.reverse()
 duplicate.completion_bonus = 0
 editor.document.switch_banks.append(duplicate)
 var report: Dictionary = editor.verification_report()
 var warnings := "\n".join(report.warnings)
 check(warnings.contains("zero_switch") and warnings.contains("no Bank") and warnings.contains("no completion score") and warnings.contains("Likely duplicate"), "Verify Act reports standalone zero switch, empty-purpose bank and reordered duplicate")
 check(editor.document.validation_errors().is_empty(), "Semantic warnings preserve unusual but legal designs")
 var gate: Dictionary = Objects.make_placement("one_way_gate")
 gate.object_id = "warning_gate"
 gate.position = Vector2(800, 100)
 editor.document.gameplay_objects.append(gate)
 editor.document.switch_banks[0].gates = ["warning_gate"]
 duplicate.actions = [{"object_id": "warning_gate", "action": "open"}]
 report = editor.verification_report()
 check("\n".join(report.warnings).contains("Likely duplicate"), "Equivalent legacy gate and explicit Open action still reveal duplicate banks")
 duplicate.members = [duplicate.members[0]]
 report = editor.verification_report()
 check(not "\n".join(report.warnings).contains("Likely duplicate"), "Merely sharing a subset of targets does not warn as a duplicate")
 editor.document = clean_document
 var output: Array = []
 var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/scoring_authoring_regression.gd", "--", "--reopen-scoring", fingerprint], output, true)
 check(code == 0, "Fresh Godot process preserves scoring settings and timer bits")
 var legacy := ActData.new()
 legacy.format_version = 14
 legacy.gameplay_objects = [
  {"type": "switch_target", "position": Vector2(100, 100), "rotation_degrees": 0.0, "object_id": "old_switch", "properties": {"score_reward": 25.0}},
  {"type": "spinner", "position": Vector2(200, 100), "rotation_degrees": 0.0, "object_id": "old_spinner", "properties": {"tick_score": 7.0}}
 ]
 legacy.switch_banks = [{"bank_id": "old_bank", "label": "Legacy", "members": ["old_switch"], "gates": [], "completion_bonus": 123.0, "reset_delay": 0.0}]
 legacy.ring_trails = [{"start": Vector2(100, 200), "end": Vector2(100, 200), "spacing": 20.0}]
 check(ResourceSaver.save(legacy, LEGACY_PATH) == OK, "Legacy format fixture saves")
 var original := FileAccess.get_file_as_bytes(LEGACY_PATH)
 var loaded := ActData.load_document(LEGACY_PATH)
 check(loaded.document != null, "Format 14 migrates in memory")
 if loaded.document != null:
  check(loaded.document.score_target == 0 and not Rings.scoring_settings(loaded.document.ring_trails[0]).bonus_rack, "Old Acts stay ungated and single rings do not gain rack bonuses")
  check(loaded.document.gameplay_objects[0].properties.score_reward == 25.0 and loaded.document.gameplay_objects[1].properties.tick_score == 7.0, "Migration preserves explicit legacy switch and spinner rewards")
  check(loaded.document.switch_banks[0].completion_bonus == 123.0 and loaded.document.switch_banks[0].reset_delay == 0.0, "Migration preserves explicit legacy bank rewards and one-shot reset settings")
 check(FileAccess.get_file_as_bytes(LEGACY_PATH) == original, "Migration does not rewrite authored source files")
 for version: int in [15, 16, 17]:
  var pacing := ActData.new()
  pacing.format_version = version
  pacing.ring_trails = []
  for bonus: bool in [false, true]:
   pacing.ring_trails.append({"start": Vector2(10, 10), "end": Vector2(10, 10), "spacing": 20.0, "bonus_rack": bonus, "completion_bonus": 500, "timeout": 12.0, "respawn_delay": 1.0})
  var bespoke: Dictionary = pacing.ring_trails[0].duplicate()
  bespoke.timeout = 9.5
  pacing.ring_trails.append(bespoke)
  pacing.ring_trails.append({"start": Vector2(30, 30), "end": Vector2(30, 30), "spacing": 20.0})
  ResourceSaver.save(pacing, LEGACY_PATH)
  var migrated := ActData.load_document(LEGACY_PATH)
  check(migrated.document != null, "Ring timing format %d loads" % version)
  if migrated.document == null: continue
  var trails: Array = migrated.document.ring_trails
  check(trails[0].respawn_delay == (18.0 if version < 17 else 1.0) and trails[1].respawn_delay == (11.0 if version < 17 else 1.0), "Only legacy generated one-second defaults migrate")
  check(trails[2].timeout == 9.5 and trails[2].respawn_delay == 1.0, "Evidence of bespoke author timing preserves explicit values")
  check(Rings.scoring_settings(trails[3]).timeout == 25.0 and Rings.scoring_settings(trails[3]).respawn_delay == 18.0, "Missing scoring fields inherit new ordinary defaults")
 var world := Node2D.new()
 root.add_child(world)
 var tuning := PhysicsTuning.new()
 world.add_child(tuning)
 var controls := PlaygroundInput.new()
 world.add_child(controls)
 var ball := PlaygroundBall.new()
 ball.tuning = tuning
 ball.controls = controls
 world.add_child(ball)
 for example: String in ["classic_pinball", "switch_spinner", "speedway_lane"]:
  var sample := ActData.load_document("res://data/acts/scoring/%s.tres" % example)
  check(sample.document != null, "Scoring example loads: " + example)
  if sample.document == null: continue
  var compiled := preload("res://scripts/authored_act/act_runtime_compiler.gd").compile(sample.document, tuning, controls, ball)
  check(compiled.root != null and compiled.error.is_empty(), "Real physics compiler accepts scoring example: " + example + " " + compiled.error)
  if compiled.root != null:
   world.add_child(compiled.root)
   compiled.root.free()
 world.free()
 if DisplayServer.get_name() != "headless":
  for tab: int in [2, 4]:
   editor.palette_tabs.current_tab = tab
   editor._change_palette_tab(tab)
   if tab == 4: editor.canvas.select_ring(0)
   editor._refresh()
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("res://test-results/scoring-authoring-%d.png" % tab)
 editor.free()
 print("RESULT | Scoring authoring | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
