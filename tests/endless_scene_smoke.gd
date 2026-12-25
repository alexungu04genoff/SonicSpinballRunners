extends SceneTree
const Game = preload("res://scripts/endless/endless_game.gd")
var game: Node
var checks := 0
var failures := 0

func _initialize() -> void:
 call_deferred("run")

func check(value: bool, label: String) -> void:
 checks += 1
 if not value:
  failures += 1
  push_error("FAIL | " + label)

func run() -> void:
 game = Game.new()
 root.add_child(game)
 var started_at := Time.get_ticks_msec()
 while not game.started and Time.get_ticks_msec() - started_at < 240000:
  await process_frame
 var opening_seconds := (Time.get_ticks_msec() - started_at) / 1000.0
 check(game.started, "Opening buffer finishes without preparing every combination")
 if not game.started:
  quit(1)
  return
 var identities := [game.ball.get_instance_id(), game.tuning.get_instance_id(), game.controls.get_instance_id(), game.presentation.camera.get_instance_id()]
 check(game.library.visuals.size() == 2, "Only the opening two variants are cached at startup")
 check(game.resident.size() == 2, "Two Acts resident at startup")
 check(game.act_rotation == ("--act-rotation" in OS.get_cmdline_user_args()), "Endless uses the requested pool")
 if game.act_rotation:
  check(game.library.paths == Game.Plan.ROTATION_PATHS, "The rotation streams only the selected authored Acts")
  check(game.exit_unlocked and game.act_score_target == 0, "Prototype score targets leave Endless exits open")
  check(is_instance_valid(game.ball.launch_tube) and game.ball.launch_tube.contained, "Rotation starts in the launch tube")
 if DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "forward_plus":
  check(is_instance_valid(game.runner_cutaway), "The play camera owns a runner cutaway")
 if "--no-bakes" not in OS.get_cmdline_user_args():
  check(game.library.reused_visual_nodes == game.resident[0].nodes.size() + game.resident[1].nodes.size(), "Opening Acts reuse their warmed nodes instead of instantiating visuals twice")
  check(game.library.retirement.pending_count() <= game.library.retirement.MAX_PENDING, "Retiring resource graphs remain bounded")
 # The require-bakes branch below deliberately issues a manual theme request
 # before the rolling scheduler runs. Exercise automatic ordering separately.
 if "--require-bakes" not in OS.get_cmdline_user_args():
  var third_request_started := Time.get_ticks_msec()
  while game.library.requested_count < 3 and Time.get_ticks_msec() - third_request_started < 10000:
   await process_frame
  check(game.library.requested_count >= 3 and game.library.theme_attempts.is_empty(), "Current Zone's third Act is requested before optional next-theme preparation")
  if "--no-bakes" not in OS.get_cmdline_user_args():
   var hinted_theme: String = game.pending.back().theme
   check(game.library._primed_themes.size() == 1 and game.library._primed_themes.has(hinted_theme), "Only the next theme's disk reads and validation overlap Act preparation")
   check(not game.library.backgrounds.has(hinted_theme), "Early disk prefetch creates no next-theme scene or Act")
 check(game._authored_root == null and game.authored_timings.is_empty(), "Endless never builds and discards a standalone Act")
 check(game._opening_document == game.library.documents[game.resident[0].plan.id], "Startup shares the already loaded Act document with the streamer")
 check(game.debug_panel == null and game.find_children("DebugAndHUD", "", true, false).is_empty(), "Endless creates no hidden standalone Act tools")
 check(not game.has_method("_generate_layout") and not game.has_method("request_generation"), "Endless has no legacy random-table entry point")
 check(game.retro_filter.selected_effects == [2, 4, 3], "Endless starts with the gameplay N64/VHS/CRT shader stack")
 check(game._foreground_container.get_parent() == game._composite_view and game.retro_filter.world_view == game._composite_view, "World shaders filter the combined foreground and background")
 check(game.hud.get_parent() == game, "HUD stays outside the world shader stack")
 check(game.ball.mechanics == game.hub, "A single mechanics adapter owns the shared ball")
 check(game.resident[0].runtime.terrain[0].body.get_shape_owners().size() > 0, "Streamed terrain contains collision shapes")
 check(game.resident[0].nodes.all(func(node: Node): return node.process_mode != Node.PROCESS_MODE_DISABLED), "Ready Act visuals restore native processing for particles")
 if "--require-bakes" in OS.get_cmdline_user_args():
  check(game.library.visual_bake_hits == 2 and game.library.fallback_builds == 0, "Opening Acts load complete disk recipes without procedural rebuilding")
  check(game.library.runtimes.values().all(func(runtime: Dictionary): return runtime.validation_reused), "Opening physics templates reuse verified offline validation")
  game.set_process(false)
  var before: Array = [game.library.visuals.size(), game.library.runtimes.size(), game.library.shapes.size(), game.library.requested_count, game.resident.size()]
  var next_theme: String = game.pending.filter(func(entry: Dictionary): return entry.zone == 1)[0].theme
  check(game.library.request_theme(next_theme), "The next theme can be requested without an Act")
  var theme_started := Time.get_ticks_msec()
  while game.library.busy and Time.get_ticks_msec() - theme_started < 90000: await process_frame
  check(not game.library.busy and game.library.backgrounds.has(next_theme), "Theme-only disk preload completes")
  check(not game.library.theme_materials.get(next_theme, []).is_empty(), "Theme preload includes foreground shader materials")
  check(before == [game.library.visuals.size(), game.library.runtimes.size(), game.library.shapes.size(), game.library.requested_count, game.resident.size()], "Theme preload loads no Act recipes, physics templates or resident Acts")
  game.set_process(true)
 print("ENDLESS_STARTUP_SECONDS | ", opening_seconds)
 if "--foliage" in OS.get_cmdline_user_args(): _check_foliage()
 await capture("start")
 # An unavailable entrance must park physics until the prepared neighbor returns.
 if game.act_rotation: game._detach_launch_tube()
 var neighbor: RefCounted = game.resident[1]
 game.resident.remove_at(1)
 game.ball.position.y = game.active.bounds().position.y + 50.0
 game._physics_process(1.0 / 120.0)
 check(game.loading_boundary and paused, "Unready entrance pauses before crossing")
 var held: Vector2 = game.ball.position
 for i in 3: await process_frame
 check(game.ball.position == held, "Physics remains parked while waiting for readiness")
 game.resident.insert(1, neighbor)
 for i in 3: await process_frame
 check(not game.loading_boundary and not paused, "Readiness automatically resumes play")
 game.reset_ball(false)
 for i in 3: await process_frame
 if "--full-buffer" in OS.get_cmdline_user_args():
  var fill_started := Time.get_ticks_msec()
  var warmed_zones := {}
  while game.resident.size() < 6 and Time.get_ticks_msec() - fill_started < 90000:
   await process_frame
   for zone: int in game.backgrounds:
    var background: Dictionary = game.backgrounds[zone]
    if background.ready or background.warm_until < 0 or warmed_zones.has(zone): continue
    warmed_zones[zone] = true
    check(background.layer.view.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "An invisible upcoming background keeps rendering during warm-up")
    check(is_zero_approx(background.layer.modulate.a), "Background warm-up never shows an unfinished layer")
  check(warmed_zones.has(1), "The next Zone warms its background during gameplay")
  check(game.resident.size() == 6, "Idle lookahead fills the current and next Zone without loading the library")
 game.toggle_tour()
 var parked: Vector2 = game.ball.position
 var max_resident: int = game.resident.size()
 var seen_acts := {game.active.plan.id: true}
 var seen_themes := {game.active.plan.theme: true}
 var transitions := 27
 for argument: String in OS.get_cmdline_user_args():
  if argument.begins_with("--transitions="): transitions = int(argument.trim_prefix("--transitions="))
 for i in transitions:
  var wait_started := Time.get_ticks_msec()
  while not game._next_ready() and Time.get_ticks_msec() - wait_started < 90000:
   await process_frame
  check(game._next_ready(), "Lookahead finishes within the smoke-test timeout")
  if not game._next_ready():
   quit(1)
   return
  if i == 2:
   var following: Dictionary = game.backgrounds[1]
   var saved_focus: Vector2 = game.presentation.tour_focus
   game.presentation.tour_focus.y = following.entrance_y - 25.0
   game.presentation.camera_focus = game.presentation.tour_focus
   game._update_backgrounds()
   check(game.background_blend > 0.45 and game.background_blend < 0.55, "Background and lighting blend midway through the physical seam")
   check(game.ball.position == parked, "Scenery blending never moves the ball")
   await capture("transition-midpoint")
   game.presentation.tour_focus = saved_focus
  game.jump_tour_boundary()
  for j in 12: await process_frame
  if "--foliage" in OS.get_cmdline_user_args(): _check_foliage()
  max_resident = maxi(max_resident, game.resident.size())
  check(game.library.visuals.size() <= game.library.MAX_VARIANTS, "Visual cache stays bounded")
  check(game.library.themes.size() <= game.library.MAX_THEMES, "Theme resource cache stays bounded")
  check(game.library.retirement.pending_count() <= game.library.retirement.MAX_PENDING, "Resource retirement backpressure preserves its bound")
  check(game.ball.position == parked, "Camera tour never forces the physics ball through terrain")
  check(game.active_sequence == i + 1, "Checkpoint ownership advances exactly once")
  if game.runner_cutaway:
   var covers: Dictionary = game.runner_cutaway.covers
   check(covers.size() == game.resident.size() and covers.has_all(game.resident), "Cutaway masks follow resident Acts")
   check(not game.runner_cutaway.visible, "Camera tours hide the runner cutaway")
  if not seen_acts.has(game.active.plan.id): await capture("act-%02d" % game.active.plan.id)
  seen_acts[game.active.plan.id] = true
  seen_themes[game.active.plan.theme] = true
  if game.act_rotation:
   check(game.exit_unlocked and game.act_score_target == 0, "Every rotation checkpoint permits physical travel")
  check(game.ball.mechanics == game.hub, "Loading another Act never steals mechanics ownership")
  check(game.presentation.ring_visuals.size() == game.ring_field.rings.size(), "Ring visuals remain aligned with collection state")
  if i % 3 == 2: await capture("zone-%02d" % (i / 3 + 2))
 if game.act_rotation:
  if transitions >= Game.Plan.ROTATION_PATHS.size() - 1:
   check(seen_acts.size() == Game.Plan.ROTATION_PATHS.size(), "The tour visits the entire authored rotation")
  if transitions >= 3 * (Game.Plan.Registry.IDS.size() - 1):
   check(seen_themes.has_all(Game.Plan.Registry.IDS), "All registered themes stream in one cycle")
 elif transitions >= 27:
  check(seen_acts.size() == Game.Plan.PATHS.size(), "The seeded rendered tour visits every published Act")
 check(max_resident <= 8, "Resident Acts remain bounded over nine Zone transitions")
 check(identities == [game.ball.get_instance_id(), game.tuning.get_instance_id(), game.controls.get_instance_id(), game.presentation.camera.get_instance_id()], "Shared engine identities survive streaming")
 game.toggle_tour()
 for i in 6:
  await process_frame
  await physics_frame
 check(game.ball.position.distance_to(game.active.spawn()) < 1.0, "Leaving tour serves safely at the current checkpoint")
 check(not game.ball.mechanics.runtimes.is_empty(), "Resident mechanics remain installed")
 var ready_started := Time.get_ticks_msec()
 while not game._next_ready() and Time.get_ticks_msec() - ready_started < 90000: await process_frame
 check(game._next_ready(), "Next physical seam is ready")
 if game._next_ready():
  var next: RefCounted
  for act: RefCounted in game.resident:
   if act.plan.sequence == game.active_sequence + 1: next = act
  var before_sequence: int = game.active_sequence
  var before_position: Vector2 = game.ball.position
  var line: Vector2 = next.plan.offset + Vector2(next.document.terrain_bounds().size.x * 0.5, next.document.activation_y)
  game._observe_authored_motion(line + Vector2.DOWN * 10, line + Vector2.UP * 10)
  check(game.active_sequence == before_sequence + 1, "Physical activation crossing transfers checkpoint ownership")
  check(game.ball.position == before_position, "Checkpoint activation never teleports the ball")
  game._observe_authored_motion(line + Vector2.DOWN * 10, line + Vector2.UP * 10)
  check(game.active_sequence == before_sequence + 1, "The same crossing cannot advance a second Act")
 game.ball.position.y = game.active.document.red_gutter_bounds().end.y + game.active.plan.offset.y + 1.0
 check(game._at_playfield_drain(), "Drain follows the active checkpoint, not the first Act")
 game.reset_ball(false)
 for i in 3: await physics_frame
 if game.act_rotation:
  var tube: Node = game.ball.launch_tube
  check(is_instance_valid(tube) and tube.contained, "Checkpoint retry docks at the new Act")
  if not is_instance_valid(tube):
   quit(1)
   return
  game.controls.virtual_enabled = true
  game.controls.virtual_launch = true
  for i in ceili(tube.properties.charge_seconds * Engine.physics_ticks_per_second) + 2:
   await physics_frame
   if tube.charge == 1.0: break
  check(tube.charge == 1.0, "Held launch reaches peak power")
  game.controls.virtual_launch = false
  for i in 240:
   if not game.ball.serve_pending: break
   await physics_frame
  check(not tube.contained, "Releasing the plunger launches into the streamed Act")
 else:
  game.launch_ball()
 for i in 10: await physics_frame
 check(not game.ball.serve_pending, "Normal pinball launch still works")
 check(game.ball.position.is_finite(), "Streamed physics stays finite")
 if "--require-bakes" in OS.get_cmdline_user_args():
  check(game.library.fallback_builds == 0, "Every requested Act/theme has a valid full bake")
  check(game.library.theme_bake_hits >= mini(game.active.plan.zone + 1, game.library.Registry.IDS.size()), "Each distinct theme uses its shared background disk bake")
 print("ENDLESS_SCENE_SMOKE | checks=%d failures=%d max_resident=%d max_build_ms=%.2f max_frame_ms=%.2f" % [checks, failures, max_resident, game.max_build_ms, game.max_frame_ms])
 # Stop requesting more work, then let the in-flight asynchronous load release
 # its temporary resources before this test tears down the entire scene tree.
 game.set_process(false)
 game.set_physics_process(false)
 var cleanup_started := Time.get_ticks_msec()
 while game.library.busy and Time.get_ticks_msec() - cleanup_started < 90000: await process_frame
 game.free()
 quit(1 if failures else 0)

func _check_foliage() -> void:
 var plant_count := 0
 for background: Dictionary in game.backgrounds.values():
  var atmosphere = background.layer.atmosphere
  var values: Dictionary = atmosphere.values.duplicate(true)
  values.merge({"hue/foliage": 0.17, "brightness/foliage": 0.6}, true)
  var originals := {}
  for entry: Dictionary in atmosphere.bindings.hue_parameters:
   originals[entry.material] = entry.material.albedo_color if entry.material is BaseMaterial3D else entry.material.get_shader_parameter("atmosphere_hue")
  atmosphere.bindings.apply_palette(values, atmosphere.sun, false)
  for entry: Dictionary in atmosphere.bindings.hue_parameters:
   if entry.group == "foliage":
    plant_count += 1
    if entry.material is ShaderMaterial: check(is_equal_approx(entry.material.get_shader_parameter("atmosphere_hue"), 0.17), "Streamed plant material responds to Foliage")
    else: check(entry.material.albedo_color != originals[entry.material], "Streamed standard plant responds to Foliage")
   elif entry.material is ShaderMaterial:
    check(entry.material.get_shader_parameter("atmosphere_hue") == originals[entry.material], "Streamed non-plant hue remains unchanged")
   else: check(entry.material.albedo_color == originals[entry.material], "Streamed non-plant color remains unchanged")
  atmosphere.bindings.apply_palette(atmosphere.values, atmosphere.sun, false)
 if game.active_sequence == 0: check(plant_count > 0, "Opening Sanctuary Zone contains baked plant bindings")

func capture(label: String) -> void:
 if DisplayServer.get_name() == "headless" or "--captures" not in OS.get_cmdline_user_args(): return
 for i in 3: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png("res://test-results/endless-" + label + ".png")
 # GPU readback and PNG compression are test work, not streaming frame time.
 game._last_frame_usec = Time.get_ticks_usec()
