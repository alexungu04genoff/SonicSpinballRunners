extends "res://tests/pinball_editor_regression.gd"
const Enemies = preload("res://scripts/enemies/enemy_runtime.gd")
const Buddies = preload("res://scripts/prototype/buddies.gd")
const FIXTURE := "res://data/acts/buzz_bomber_test.tres"
# Only pointer-to-Act coordinates need tolerance. Saved values must round-trip exactly.
const POINTER_TOLERANCE_PX := 0.001
var viewport_input := "--viewport-input" in OS.get_cmdline_user_args()
var game: Node

func _check_burst_clearance() -> void:
 var model = preload("res://scripts/enemies/buzz_bomber_model.gd")
 var table := TablePresentation.new()
 # A walker pivots at ground level. Check the lowest point of every frame at
 # both play-camera elevations and in overview, including the late fragments.
 var camera := Camera3D.new()
 root.add_child(camera)
 table.camera = camera
 var saved_mode: String = model.death_effect
 model.death_effect = "opaque"
 var item := {"object_id": "impact", "alive": false, "position": Vector2.ZERO, "anchor": Vector2.ZERO, "direction": 1.0, "properties": {"scale": 1.0}}
 var hit: Dictionary = model.build(table, table, item)
 check(hit.flash.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "The impact casts no flat shadow")
 var shared := {}
 for skin: String in ["eggpawn", "ganigani", "beeton"]:
  item.skin = skin
  for elevation: float in [50.0, 60.0, 90.0]:
   camera.rotation_degrees.x = -elevation
   var visible_frames := {}
   var clear_of_floor := true
   for frame in model.Burst.COUNT:
    item.death_remaining = 0.28 - frame / 60.0
    model.update(hit, frame / 60.0, table)
    var bounds: AABB = (hit.pose.transform * hit.flash.transform) * hit.flash.mesh.get_aabb()
    clear_of_floor = clear_of_floor and hit.flash.visible and not hit.body.visible and bounds.position.y > 0
    visible_frames[hit.flash.mesh] = true
    shared[hit.flash.mesh] = true
   check(clear_of_floor and visible_frames.size() == 17, "%s burst clears the floor at %d degrees" % [skin, elevation])
 check(shared.size() == 17, "All skins and camera views share one set of impact meshes")
 model.death_effect = saved_mode
 camera.free()
 table.free()

func pointer(point: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT, shift := false) -> void:
 var event := InputEventMouseButton.new()
 event.position = editor.canvas.local_pixels_to_screen(point)
 event.button_index = button
 event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed and button == MOUSE_BUTTON_LEFT else 0
 event.pressed = pressed
 event.alt_pressed = true
 event.shift_pressed = shift
 # Patrol drawing moved to Ctrl+Shift; Shift-wheel remains proportional sizing.
 event.ctrl_pressed = shift and button == MOUSE_BUTTON_LEFT
 send_pointer(event)

func capture(label: String) -> void:
 if "--capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless": return
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://test-results/buzz-" + label + ".png")

func drag_to(point: Vector2, shift := false) -> void:
 var event := InputEventMouseMotion.new()
 event.position = editor.canvas.local_pixels_to_screen(point)
 event.button_mask = MOUSE_BUTTON_MASK_LEFT
 event.alt_pressed = true
 event.shift_pressed = shift
 event.ctrl_pressed = shift
 send_pointer(event)

func send_pointer(event: InputEventMouse) -> void:
 if viewport_input:
  event.position = editor.canvas.get_global_transform_with_canvas() * event.position
  event.global_position = event.position
  root.push_input(event, true)
 else:
  editor.canvas._gui_input(event)

func patrol_matches(position: Vector2, left: float, right: float) -> bool:
 if editor.document.gameplay_objects.size() != 1: return false
 var item: Dictionary = editor.document.gameplay_objects[0]
 return (item.position.distance_to(position) < POINTER_TOLERANCE_PX
  and absf(item.properties.patrol_left - left) < POINTER_TOLERANCE_PX
  and absf(item.properties.patrol_right - right) < POINTER_TOLERANCE_PX)

func shoot(at: Vector2, velocity: Vector2, id: String) -> void:
 game.ball.teleport_to(at, velocity, false)
 for frame in 60:
  await physics_frame
  await process_frame
  if not game.authored_runtime.mechanics.enemies.by_id[id].alive: return

func check_patrol_facing(entry: Dictionary) -> void:
 var model = preload("res://scripts/enemies/buzz_bomber_model.gd")
 var sample := entry.duplicate()
 sample.item = entry.item.duplicate()
 sample.item.direction = 1.0
 var skin: String = sample.item.skin
 var camera: Basis = game.presentation.camera.global_basis.orthonormalized()
 var right := Vector2(camera.x.x, camera.x.z).normalized()
 var nose := Vector3.RIGHT if skin == "beeton" and not sample.has("player") else Vector3.BACK
 for direction: float in [1.0, -1.0]:
  var path := right * direction
  sample.item.rotation_degrees = rad_to_deg(path.angle())
  sample.item.pause_remaining = 0.5
  sample.erase("last_turn_time")
  model.update(sample, 0.0, game.presentation)
  var forward: Vector3 = sample.body.global_basis.orthonormalized() * nose
  check(forward.dot(camera.z) > 0.6 and sample.pose.basis.y.dot(camera.y) > 0.8, skin + " idles upright toward the camera regardless of patrol rotation")
  sample.item.pause_remaining = 0.0
  sample.item.previous_position = sample.item.position - path
  model.update(sample, 1.0, game.presentation)
  forward = sample.body.global_basis.orthonormalized() * nose
  check(forward.dot(camera.x) * direction > 0.1, skin + " turns toward its on-screen patrol direction")
 model.update(entry, float(entry.get("last_turn_time", 0.0)), game.presentation)

func check_enemy_presentations() -> void:
 var tested := {}
 for visual: Node in game.presentation.find_children("AuthoredPinballVisuals*", "Node3D", true, false):
  for entry: Dictionary in visual.enemies:
   var skin: String = entry.item.skin
   if tested.has(skin): continue
   tested[skin] = true
   check_patrol_facing(entry)
   check(entry.has("player"), skin + " binds its shipped animation rig")
   if not entry.has("player"): continue
   var rig: Node3D = entry.body.get_node("Runners" + skin.capitalize())
   var triangles := 0
   for part: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
    var mesh := part.mesh as ArrayMesh
    for surface in mesh.get_surface_count():
     triangles += mesh.surface_get_array_index_len(surface) / 3
   check(triangles == {"beeton": 850, "ganigani": 896, "eggpawn": 896}[skin], skin + " binds its original Runners geometry")
   var sample := entry.duplicate()
   sample.item = entry.item.duplicate()
   var clips := {}
   var skeleton: Skeleton3D = entry.body.find_children("*", "Skeleton3D", true, false)[0]
   var model = preload("res://scripts/enemies/runners_badnik.gd")
   for right: bool in [false, true]:
    sample.item.direction = 1.0 if right else -1.0
    for moving: bool in [false, true]:
     model.advance(sample, moving, 0.24)
     var transforms := []
     for i in skeleton.get_bone_count(): transforms.append(skeleton.get_bone_pose(i))
     model.advance(sample, moving, 0.11)
     var animates := false
     for i in skeleton.get_bone_count():
      if not skeleton.get_bone_pose(i).is_equal_approx(transforms[i]): animates = true
     check(animates, sample.player.current_animation + " visibly changes the rig pose")
     clips[sample.player.current_animation] = true
   check(clips.size() == 4, skin + " uses a distinct idle and movement clip for both directions")
 check(tested.has_all(Enemies.SKINS), "All three Badnik presentations are bound through the gameplay scene")

func run() -> void:
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-results"))
 root.size = Vector2i(1440, 1000)
 print("EDITOR_INPUT | display=", DisplayServer.get_name(), " | route=", "viewport" if viewport_input else "canvas", " | screen=", root.current_screen)
 editor = EditorScene.instantiate()
 root.add_child(editor)
 # The editor may have reopened a previous Act from workspace preferences.
 editor.new_document()
 await process_frame
 # Wait for layout before picking endpoints whose hit area is in screen pixels.
 await process_frame
 editor.canvas.fit_view()
 editor.choose_gameplay("buzz_bomber")
 var patrol_anchor := Vector2(200, 300)
 pointer(patrol_anchor, true)
 pointer(patrol_anchor, false)
 check(patrol_matches(patrol_anchor, -60.0, 60.0), "Plain click places one Buzz with the brush's default patrol")
 editor.undo()
 check(editor.document.gameplay_objects.is_empty(), "Undo removes the plain placement")
 editor.choose_gameplay("buzz_bomber")
 pointer(Vector2(200, 300), true, MOUSE_BUTTON_LEFT, true)
 drag_to(Vector2(335.25, 480))
 pointer(Vector2(335.25, 480), false)
 check(editor.document.gameplay_objects.size() == 1, "Ctrl+Shift-drag creates one enemy through the real editor")
 var item: Dictionary = editor.document.gameplay_objects[0]
 var id: String = item.object_id
 var original := item.duplicate(true)
 check(patrol_matches(patrol_anchor, 0.0, 135.25), "Patrol line stays horizontal with unsnapped local endpoints")
 editor.canvas.set_gameplay_brush({})
 editor.canvas.select_gameplay(0)
 pointer(Vector2(335.25, 300), true)
 drag_to(Vector2(390.5, 260))
 pointer(Vector2(390.5, 260), false)
 check(patrol_matches(patrol_anchor, 0.0, 190.5), "Selected endpoint handle resizes the line without Shift")
 var resized: Dictionary = editor.document.gameplay_objects[0].duplicate(true)
 editor.undo()
 check(editor.document.gameplay_objects == [original], "One patrol drag is one Undo step, restoring the exact saved object")
 editor.redo()
 check(editor.document.gameplay_objects == [resized], "Redo restores the exact committed patrol geometry and identity")
 editor.choose_gameplay("buzz_bomber")
 pointer(Vector2(200, 300), true, MOUSE_BUTTON_LEFT, true)
 drag_to(Vector2(450, 300), true)
 pointer(Vector2(450, 300), false)
 check(patrol_matches(patrol_anchor, 0.0, 250.0) and editor.document.gameplay_objects[0].object_id == id, "Ctrl+Shift edits an existing Buzz while its placement brush is active, without stamping another")
 editor.undo()
 editor.canvas.select_gameplay(0)
 pointer(Vector2(200, 300), true)
 drag_to(Vector2(100, 300), true)
 pointer(Vector2(100, 300), false)
 check(patrol_matches(patrol_anchor, -100.0, 190.5), "Pressing Ctrl+Shift after mouse-down extends the left patrol without moving the anchor or right endpoint")
 editor.undo()
 editor.canvas.select_gameplay(0)
 pointer(Vector2(300, 300), true, MOUSE_BUTTON_LEFT, true)
 drag_to(Vector2(500, 300), true)
 pointer(Vector2(500, 300), false)
 check(patrol_matches(patrol_anchor, 0.0, 300.0), "Ctrl+Shift-drag anywhere on the selected patrol line extends its endpoint")
 editor.undo()
 check(editor.document.gameplay_objects == [resized], "Each patrol edit undoes in one step without moving or replacing the enemy")
 editor.canvas.select_gameplay(0)
 await capture("editor")
 editor.duplicate_selected()
 check(editor.document.gameplay_objects.size() == 2 and editor.document.gameplay_objects[0] == resized
  and editor.document.gameplay_objects[1].object_id != id
  and editor.document.gameplay_objects[1].properties == resized.properties, "Duplication copies exact patrol properties, preserves the source and assigns a fresh object ID")
 var path := "res://test-results/buzz-authoring.tres"
 editor.auto_place_big()
 check(editor.save_to(path), "Enemy and exact patrol data save through Act Editor")
 var fingerprint: String = editor.document.fingerprint()
 check(editor.load_from(path) and editor.document.fingerprint() == fingerprint, "Enemy Save/Load preserves identity, properties and geometry")
 editor.set_enemy_patrol(0, Vector2.ZERO)
 check(editor.document.gameplay_objects[0].properties.patrol_right == 0, "Zero-length patrol authors a stationary enemy")
 editor.canvas.select_gameplay(0)
 var zoom_before: float = editor.canvas._cell_pixels
 pointer(Vector2(200, 300), true, MOUSE_BUTTON_WHEEL_UP, true)
 var wheel_props: Dictionary = editor.document.gameplay_objects[0].properties
 check(wheel_props.patrol_left == 0 and wheel_props.patrol_right == 0 and is_equal_approx(wheel_props.scale, 1.1) and editor.canvas._cell_pixels == zoom_before, "Shift-wheel sizes the selected enemy without changing its patrol or zoom")
 editor.undo()
 check(editor.document.gameplay_objects[0].properties.scale == 1.0 and editor.document.gameplay_objects[0].properties.patrol_right == 0, "One wheel notch is one Undo step")
 editor.redo()
 check(is_equal_approx(editor.document.gameplay_objects[0].properties.scale, 1.1), "Redo restores the wheel size edit")
 for i in 2: pointer(Vector2(200, 300), true, MOUSE_BUTTON_WHEEL_DOWN, true)
 check(is_equal_approx(editor.document.gameplay_objects[0].properties.scale, 1.0 / 1.1) and editor.document.gameplay_objects[0].properties.patrol_right == 0, "Proportional wheel sizing leaves a stationary patrol unchanged")
 editor.choose_gameplay("buzz_bomber")
 var object_count: int = editor.document.gameplay_objects.size()
 pointer(Vector2(400, 300), true, MOUSE_BUTTON_WHEEL_UP, true)
 check(is_equal_approx(editor.canvas.gameplay_brush.properties.patrol_left, -66.0) and is_equal_approx(editor.canvas.gameplay_brush.properties.patrol_right, 66.0) and is_equal_approx(editor.canvas.gameplay_brush.properties.scale, 1.1) and editor.document.gameplay_objects.size() == object_count, "Uniform brush sizing scales the physical patrol span without placing an enemy")
 editor.free()

 game = load("res://scenes/playground.tscn").instantiate()
 game.authored_act_path = FIXTURE
 root.add_child(game)
 for i in 5: await process_frame
 game.set_physics_process(false)
 game.ring_field.set_physics_process(false)
 game.scorecraft.set_physics_process(false)
 var runtime: Node = game.authored_runtime.mechanics
 var enemies: RefCounted = runtime.enemies
 check(enemies.items.size() == 4 and game.enemy_targets().is_empty(), "Authored fixture compiles four sensors and cannot target them at serve")
 check(game.presentation.find_children("BuzzBomber_*", "Node3D", true, false).size() == 4, "Each enemy has its own collisionless presentation")
 var skins := {}
 for i in 3: skins[enemies.items[i].skin] = true
 check(skins.has_all(Enemies.SKINS), "Three generic placements draw three different Badniks")
 check_enemy_presentations()
 var first_skin: String = enemies.items[0].skin
 var model: Node = game.presentation.find_children("BuzzBomber_*", "Node3D", true, false)[0]
 check(model.find_children("*", "CollisionObject3D", true, false).is_empty(), "Enemy meshes have no 3D collision authority")
 var build := Buddies.new()
 build.choose("dark_chao")
 build.choose("rc_ufo")
 game.scorecraft.award_bonuses = build.modifiers()
 build.virtual_rings_awarded.connect(func(amount, _buddy): game.award_virtual_rings(amount))
 runtime.enemy_destroyed.connect(func(type, object_id, _points, source): build.enemy_destroyed(type, object_id, source))
 game.ball.freeze = true
 game.ball.serve_pending = false
 game.ball._teleport_pending = false
 var top: Dictionary = enemies.by_id.easy_top
 var hit := Enemies.swept_contact(top, Vector2(180, 100), Vector2(180, 800), game.ball.radius)
 check(not hit.is_empty() and hit.normal.y < -0.9, "High-speed sweep crosses the complete enemy without tunneling")
 check(Enemies.contact_velocity(Vector2(37, 600), Vector2(180, 100), Vector2(180, 800), top.position, hit) == Vector2(37, -510), "Descending top response preserves X and rebounds upward")
 hit = Enemies.swept_contact(top, Vector2(180, 700), Vector2(180, 100), game.ball.radius)
 check(Enemies.contact_velocity(Vector2(37, -600), Vector2(180, 700), Vector2(180, 100), top.position, hit) == Vector2(37, -480), "Bottom response keeps upward motion with modest damping")
 hit = Enemies.swept_contact(top, Vector2(0, 400), Vector2(600, 400), game.ball.radius)
 check(Enemies.contact_velocity(Vector2(6000, 0), Vector2(0, 400), Vector2(600, 400), top.position, hit) == Vector2(6000, 0), "Side response preserves trajectory")
 hit = Enemies.swept_contact(top, Vector2(0, 395), Vector2(600, 405), game.ball.radius)
 check(Enemies.contact_velocity(Vector2(6000, 100), Vector2(0, 395), Vector2(600, 405), top.position, hit).y == 100, "A grazing side hit ending above/below the center cannot become a false top bounce")
 var patrol: Dictionary = enemies.by_id.patrol_target
 var anchor: Vector2 = patrol.position
 enemies.tick(maxf(0.0, float(patrol.pause_remaining) - 0.05))
 check(patrol.position == anchor, "Enemy pauses at its spawn before patrolling")
 enemies.tick(0.25)
 check(patrol.position.x > anchor.x, "Patrol departs after the initial hover")
 enemies.tick(3)
 check(patrol.position.x == anchor.x + 90 and patrol.direction == -1 and patrol.pause_remaining > 0, "Patrol pauses and reverses at its authored endpoint")
 runtime.scoring_active = false
 var before_position: Vector2 = patrol.position
 runtime.tick(2)
 check(not enemies.destroy("patrol_target") and patrol.alive and patrol.position == before_position and game.score == 0, "Inactive Act cannot destroy, score or advance enemy state")
 runtime.scoring_active = true
 await capture("playing")
 game.ball.freeze = false
 await shoot(Vector2(180, 330), Vector2(40, 700), "easy_top")
 check(not top.alive and game.ball.linear_velocity.y < -400 and absf(game.ball.linear_velocity.x - 40) < 1, "Real authoritative Ball top contact destroys and bounces")
 check(game.score == 260 and game.rings_collected == 1 and game.special_meter == 0 and game.scorecraft.chain == 1, "Generic enemy event builds x1, pays 200 + 10 Team Sonic + 50 Dark Chao and one virtual Ring without Special")
 check(not enemies.destroy("easy_top") and game.score == 260, "Destruction is atomic and cannot award twice")
 game.reset_ball(false)
 for i in 3: await physics_frame
 check(not top.alive and game.score == 260, "Checkpoint reset retains defeated enemies and legitimate score")
 await shoot(Vector2(300, 780), Vector2(0, -650), "bottom_target")
 check(not enemies.by_id.bottom_target.alive and game.ball.linear_velocity.y < -450, "Real rising underside hit remains upward")
 # Remove terrain from this extreme-speed isolation shot so the nearby wall
 # cannot legitimately reverse it on the same frame as the sensor contact.
 game.ball.collision_mask = 0
 await shoot(Vector2(100, 550), Vector2(12000, 0), "side_target")
 check(not enemies.by_id.side_target.alive and game.ball.linear_velocity.x > 11990, "Real 12000 px/s side shot cannot tunnel or ricochet")
 check(game.score == 1040 and game.rings_collected == 3 and not build.cadence.has("rc_ufo"), "Enemy combo, Team and Buddy score reconcile; virtual Rings never enter the RC UFO physical counter")
 game.ball.freeze = true
 game.ball.serve_pending = false
 game.ball._teleport_pending = false
 game.specials.select_character("knuckles")
 game.specials._release_area("table_smash", patrol.position)
 check(not patrol.alive and game.score >= 1250, "Table Smash uses the same enemy destruction path")
 var fresh := ActData.load_document(FIXTURE)
 var compiled := preload("res://scripts/authored_act/act_runtime_compiler.gd").compile(fresh.document, game.tuning, game.controls, game.ball)
 check(compiled.mechanics.enemies.items.all(func(enemy): return enemy.alive), "A fresh Act instance restores all enemy targets")
 compiled.mechanics.enemies.roll_skins(FIXTURE)
 check(compiled.mechanics.enemies.items[0].skin != first_skin and enemies.items[0].skin == first_skin, "Replaying the Act changes its first Badnik while retries preserve the current lineup")
 compiled.root.free()
 var turn_portrait := Node3D.new()
 var turn_body := Node3D.new()
 var turn_pose := Node3D.new()
 var turn_flash := Node3D.new()
 turn_portrait.add_child(turn_pose)
 turn_pose.add_child(turn_body)
 turn_portrait.add_child(turn_flash)
 var turn_item := {"alive": true, "death_remaining": 0.0, "position": Vector2.ZERO, "anchor": Vector2.ZERO, "direction": 1.0}
 var turn_entry := {"root": turn_portrait, "body": turn_body, "pose": turn_pose, "flash": turn_flash, "item": turn_item, "base": Vector3.ZERO, "wings": []}
 var turn_model = preload("res://scripts/enemies/buzz_bomber_model.gd")
 var turn_presenter := TablePresentation.new()
 turn_model.update(turn_entry, 0.0, turn_presenter)
 var turn_initial_angle := turn_body.rotation.y
 turn_item.direction = -1.0
 turn_item.previous_position = Vector2.RIGHT
 # Sample the authored left heading, then exercise the timed turn from idle.
 turn_entry.erase("last_turn_time")
 turn_model.update(turn_entry, 0.0, turn_presenter)
 var turn_target_angle := turn_body.rotation.y
 check((turn_body.basis * Vector3.RIGHT).x < -0.8, "Procedural Buzz Bomber points its nose along the left patrol")
 turn_body.rotation.y = turn_initial_angle
 turn_model.update(turn_entry, 0.1, turn_presenter)
 var turn_partial_angle := turn_body.rotation.y
 check(not is_equal_approx(turn_initial_angle, turn_partial_angle) and absf(angle_difference(turn_partial_angle, turn_target_angle)) > 0.15, "Badnik reversal rotates through intermediate angles instead of snapping")
 turn_model.update(turn_entry, 0.1, turn_presenter)
 check(is_equal_approx(turn_body.rotation.y, turn_partial_angle), "Paused presentation time freezes the turn")
 turn_model.update(turn_entry, 0.4, turn_presenter)
 check(absf(angle_difference(turn_body.rotation.y, turn_target_angle)) < 0.015 and turn_item.direction == -1.0, "Turn reaches its target without changing patrol direction")
 turn_item.previous_position = turn_item.position
 turn_model.update(turn_entry, 1.2, turn_presenter)
 check(absf(angle_difference(turn_body.rotation.y, turn_initial_angle)) < 0.002, "The opposite patrol stop settles into the same camera-facing idle")
 var death_flash := MeshInstance3D.new()
 var death_item := {"alive": false, "death_remaining": 0.14}
 var death_entry := {"item": death_item, "flash": death_flash}
 turn_model.update_death_flash(death_entry, "legacy")
 check(death_flash.visible and is_equal_approx(death_flash.transparency, 0.5), "Legacy diagnostic preserves the original transparent death fade")
 turn_model.update_death_flash(death_entry, "opaque")
 var halfway_scale := death_flash.scale
 var halfway_mesh := death_flash.mesh
 check(halfway_mesh is ArrayMesh and halfway_mesh.get_surface_count() == 1 and halfway_mesh.surface_get_material(0).vertex_color_use_as_albedo, "The impact uses one vertex-colored surface")
 turn_model.update_death_flash(death_entry, "opaque")
 check(death_flash.mesh == halfway_mesh, "A paused defeat reuses the same impact frame")
 check(death_flash.visible and death_flash.transparency == 0.0, "Default death flash never enters runtime transparency, including after legacy state")
 death_item.death_remaining = 0.02
 turn_model.update_death_flash(death_entry, "opaque")
 check(death_flash.scale.length() < halfway_scale.length() and death_flash.transparency == 0.0, "Opaque death flash shrinks away without an alpha fade")
 check(death_flash.mesh != halfway_mesh and death_flash.mesh.surface_get_material(0) == halfway_mesh.surface_get_material(0), "Late debris advances to a distinct frame with the same material")
 turn_model.update_death_flash(death_entry, "off")
 check(not death_flash.visible and death_item.death_remaining == 0.02 and not death_item.alive, "Disabled effect leaves the enemy lifecycle unchanged")
 death_item.death_remaining = 0.0
 turn_model.update_death_flash(death_entry, "opaque")
 check(not death_flash.visible, "Expired death effect hides completely")
 death_flash.free()
 _check_burst_clearance()
 turn_portrait.free()
 turn_presenter.free()
 game.free()
 # A fresh instance exercises real Sonic acquisition/contact and Knuckles' area
 # adapter without resurrecting or mutating the defeated fixture targets.
 game = load("res://scenes/playground.tscn").instantiate()
 game.authored_act_path = FIXTURE
 root.add_child(game)
 for i in 5: await process_frame
 game.set_physics_process(false)
 game.ring_field.set_physics_process(false)
 game.scorecraft.set_physics_process(false)
 game.ball.teleport_to(Vector2(180, 330), Vector2.ZERO, false)
 for i in 3: await physics_frame
 game.special_meter = 100
 var target: Node2D = game.specials.find_target()
 check(target != null and target.get_meta("enemy_id", "") == "easy_top", "Sonic acquires the nearest unobstructed active enemy sensor")
 check(game.specials.activate(), "Sonic launches Homing Attack at an enemy through existing targeting")
 var timeout: float = game.specials.action.dash_windup + game.specials.action.dash_max_duration
 for i in ceili(timeout * Engine.physics_ticks_per_second):
  await physics_frame
  await process_frame
  if not game.authored_runtime.mechanics.enemies.by_id.easy_top.alive: break
 check(not game.authored_runtime.mechanics.enemies.by_id.easy_top.alive and game.score == 630 and game.scorecraft.last_award.normal_total == 600 and game.specials.homing_remaining == 0 and game.scorecraft.chain == 1 and game.scorecraft.ring_link_available, "Real Target Boost defeats one enemy for 200 + 400 plus Team Sonic and starts a combo with Ring Link")
 game.ball.freeze = true
 game.ball.serve_pending = false
 game.ball._teleport_pending = false
 game.specials.select_character("knuckles")
 var ability_enemies: RefCounted = game.authored_runtime.mechanics.enemies
 var alive_before: int = ability_enemies.items.filter(func(enemy): return enemy.alive).size()
 var enemy_points_before: int = game.act_score_breakdown.get("enemy", 0)
 var hits: Array[int] = []
 game.scorecraft.builder_hit_resolved.connect(func(count: int, _points: int): hits.append(count))
 game.specials._release_area("table_smash", Vector2(300, 780))
 var destroyed: int = alive_before - ability_enemies.items.filter(func(enemy): return enemy.alive).size()
 var team_enemy_score := 210 * destroyed
 check(destroyed == 2 and not ability_enemies.by_id.bottom_target.alive and game.act_score_breakdown.get("enemy", 0) - enemy_points_before == team_enemy_score, "Table Smash pays fixed base plus Team Sonic once per defeated enemy")
 check(hits == [1, 2] and game.scorecraft.chain == 2 and game.special_meter == 0, "Two enemies in one Smash produce two combo hits and no Special charge")
 game.specials._release_area("table_smash", Vector2(300, 780))
 check(hits == [1, 2] and game.act_score_breakdown.get("enemy", 0) - enemy_points_before == team_enemy_score, "A second Smash over defeated enemies adds neither combo nor enemy points")
 game.free()
 await process_frame
 print("RESULT | Enemy integration | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
