extends SceneTree
const Editor = preload("res://scripts/act_editor/act_geometry_editor.gd")
const Goal = preload("res://scripts/prototype/goal_ring.gd")
var checks := 0
var failures := 0
func _initialize() -> void: call_deferred("run")
func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else: failures += 1; push_error("FAIL | " + label)
func run() -> void:
 root.size = Vector2i(1600, 900)
 var editor := Editor.new()
 root.add_child(editor)
 editor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for frame in 3: await process_frame
 check(editor.load_from("res://data/endless/second_simple.tres"), "Legacy authored Act loads in editor")
 check(editor.document.format_version == ActGeometry.FORMAT_VERSION and editor.document.goal_center() == editor.document.spawn_position and editor.document.goal_diameter_cells == 1.0, "Every legacy Act gets a cell-sized goal at its spawn")
 check(editor.canvas._marker_position_value("goal", Vector2(103, 127), false) == Vector2(103, 127), "Goal placement starts in free mode")
 # Edges and intersections are half-cell steps on the absolute grid.
 editor.canvas.snap_mode = editor.canvas.Snap.Mode.ABSOLUTE
 editor.canvas.terrain_snap_step = 0.5
 check(editor.canvas._marker_position_value("goal", Vector2(103, 127), false) == Vector2(100, 125), "Goal placement snaps to the shared vertical edge of two cells")
 check(editor.canvas._marker_position_value("goal", Vector2(127, 103), false) == Vector2(125, 100), "Goal placement snaps to the shared horizontal edge of two cells")
 check(editor.canvas._marker_position_value("goal", Vector2(127, 103), true) == Vector2(127, 103), "Alt preserves precise free goal placement")
 check(editor.canvas._marker_position_value("goal", Vector2(103, 102), false) == Vector2(100, 100), "Goal snaps to the intersection of four cells")
 editor.canvas._begin_marker_drag("goal", editor.canvas.local_pixels_to_screen(editor.document.goal_center()))
 editor.canvas._update_marker_drag(editor.canvas.local_pixels_to_screen(Vector2(127, 103)), false, true)
 check(editor.canvas._marker_drag_value == Vector2(125, 100), "Dragging uses the same shared-edge snap as placement")
 editor.canvas.cancel_gesture()
 editor.canvas.snap_mode = editor.canvas.Snap.Mode.FREE
 editor.canvas.terrain_snap_step = 1.0
 var at: Vector2 = editor.document.spawn_position + Vector2(20, -30)
 editor.set_lifecycle_marker("goal", at)
 editor.goal_size_field.value = 1.35
 check(editor.document.goal_center() == at and is_equal_approx(editor.document.goal_diameter_cells, 1.35), "Editor moves and resizes the mandatory goal")
 editor.undo()
 check(editor.document.goal_diameter_cells == 1.0, "Goal resize is undoable")
 editor.redo()
 var path := "user://goal-roundtrip.tres"
 check(editor.document.save_document(path) == OK, "Goal settings save successfully")
 var loaded := ActGeometry.load_document(path)
 check(loaded.document != null and loaded.document.fingerprint() == editor.document.fingerprint(), "Goal position and size round-trip exactly")
 editor.set_lifecycle_marker("goal", null)
 check(editor.document.goal_center() == editor.document.spawn_position, "Deleting the goal restores its default instead of removing it")
 var goal := Goal.new()
 root.add_child(goal)
 goal.configure(editor.document, Vector2(200, -600))
 check(goal.get_child(0).rotation == Vector3.ZERO and goal.position.y < goal.radius * TablePresentation.SCALE, "Goal hoop lies parallel to and close above the table")
 var presenter := TablePresentation.new()
 var ring := MeshInstance3D.new()
 presenter.ring_visuals.append(ring)
 presenter._spin_rings(0.25)
 var angle := ring.rotation.y
 check(is_equal_approx(ring.rotation.x, PI * 0.5) and angle > 0 and ring.position == Vector3.ZERO, "Normal rings stand upright and spin without moving pickup positions")
 presenter._spin_rings(0.0)
 check(is_equal_approx(ring.rotation.y, angle), "Zero animation delta preserves ring orientation while paused")
 ring.free()
 presenter.free()
 var start: Vector2 = goal.center - Vector2(500, 0)
 var finish: Vector2 = goal.center + Vector2(500, 0)
 check(not goal.crossed(start, finish, 7.5), "Locked gray goal rejects fast crossings")
 var gray := goal.material.albedo_color
 var locked_scale := goal.catches.scale.x
 var hoop: TorusMesh = goal.get_child(0).mesh
 check(hoop.inner_radius >= hoop.outer_radius * .75 and goal.get_child_count() == 2, "Goal retains a clear center and one set of clasps")
 goal.set_unlocked(true)
 check(goal.catches.scale.x > locked_scale, "Goal catches retract on unlock")
 check(goal.material.albedo_color != gray and goal.crossed(start, finish, 7.5), "Unlocked colored goal detects a swept crossing without tunneling")
 check(not goal.crossed(start + Vector2(0, 200), finish + Vector2(0, 200), 7.5), "Passing outside the goal does not advance")
 var score := Scorecraft.new()
 score.config = ScorecraftConfig.new()
 score.config.multiplier_cap = 4
 score.config.tiered_decay = true
 root.add_child(score)
 score.set_physics_process(false)
 var bodies: Array[Node] = []
 for i in 3:
  var body := Node.new()
  root.add_child(body)
  bodies.append(body)
 score.award_bumper(bodies[0])
 for i in 3: score.award_ring()
 score.award_bumper(bodies[1])
 score.award_bumper(bodies[2])
 check(score.multiplier == 4, "A ring link plus distinct hits earns x4")
 for tier in [3, 2, 1]:
  score._physics_process(score.config.combo_window)
  check(score.multiplier == tier, "Combo timer drains to x%d" % tier)
 check(score.remaining == 0.0 and score.chain == 0, "Expired combo returns to the permanent white base")
 for body in bodies: body.free()
 score.free()
 goal.free()
 editor.free()
 print("RESULT | Goal and meter | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
