extends SceneTree
## Production appearance only. Run via tools/capture_prototype_appearance.ps1.
const Fixture = preload("res://tests/prototype_appearance_fixture.gd")
const Review = preload("res://scripts/diagnostics/shadow_review.gd")
var failures := 0
var captures: Array[Dictionary] = []
var output := "res://test-results/prototype-appearance"

func _initialize() -> void:
 Engine.time_scale = 0.0
 run.call_deferred()

func check(value: bool, label: String) -> void:
 if not value:
  failures += 1
  push_error(label)

func run() -> void:
 var act := Fixture.DEFAULT_ACT
 var scenery_target := Vector2.INF
 var themes: Array = Fixture.Registry.IDS.duplicate()
 for argument: String in OS.get_cmdline_user_args():
  if argument.begins_with("--act="): act = argument.trim_prefix("--act=")
  if argument.begins_with("--output="): output = argument.trim_prefix("--output=")
  if argument.begins_with("--theme="): themes = [argument.trim_prefix("--theme=")]
  if argument.begins_with("--themes="): themes = Array(argument.trim_prefix("--themes=").split(","))
  if argument.begins_with("--scenery-target="):
   var xy := argument.trim_prefix("--scenery-target=").split(",")
   if xy.size() == 2 and xy[0].is_valid_float() and xy[1].is_valid_float():
    scenery_target = Vector2(float(xy[0]), float(xy[1]))
   if not scenery_target.is_finite():
    push_error("Scenery target must be two finite Act coordinates.")
    quit(1)
    return
 if DisplayServer.get_name() == "headless" or RenderingServer.get_current_rendering_method() != "forward_plus" or RenderingServer.get_current_rendering_driver_name() != "vulkan":
  push_error("Canonical captures require Forward+/Vulkan with a graphical display.")
  quit(1)
  return
 root.mode = Window.MODE_WINDOWED
 root.size = Vector2i(1440, 1000)
 Review.position_review_window(root)
 root.gui_disable_input = true
 DirAccess.make_dir_recursive_absolute(output)
 # Appearance comparisons must not inherit a player's device-quality experiment.
 var options := preload("res://scripts/rendering_options.gd")
 options.settings_path = output.path_join("isolated-graphics.cfg")
 check(options.set_pixel_profile(4, 100) == OK, "Apply the canonical capture quality")
 check(options.pixel_profile().msaa == 4 and options.pixel_profile().scale_percent == 100, "Canonical identity captures retain 4x MSAA and 100% native scale")
 # Freeze shader animation time as well as gameplay for matched review frames.
 var expected := {}
 var expected_scenery := {}
 if scenery_target.is_finite(): DirAccess.make_dir_recursive_absolute(output.path_join("scenery"))
 for theme: String in themes:
  var fixture := Fixture.new()
  if not await fixture.open(self, act, theme, output):
   check(false, fixture.error)
   await fixture.close()
   break
  var before := fixture.state()
  if expected.is_empty(): expected = before
  check(before == expected, "Theme changed the matched Act state/camera: " + theme)
  for frame in 12: await process_frame
  await RenderingServer.frame_post_draw
  check(fixture.state() == before, "Capture advanced gameplay/camera: " + theme)
  check(fixture.still_current(), "Source/bake changed during capture: " + theme)
  check(fixture.authority_error().is_empty(), "Production authority changed: " + theme)
  check(not fixture.session.overlay_root.visible and not fixture.game.loading_panel.visible, "Menu/loading overlay obscures the capture: " + theme)
  var image := root.get_texture().get_image()
  check(image.save_png(output.path_join(theme + ".png")) == OK, "Could not save " + theme)
  var receipt: Dictionary = fixture.receipt.duplicate(true)
  receipt["current_texture_matches"] = fixture.texture_evidence()
  check(fixture.error.is_empty(), fixture.error)
  check(not receipt.current_texture_matches.is_empty(), "No current source pixels found in loaded bake: " + theme)
  receipt["state"] = before
  var environment: Environment = fixture.game.presentation._world_environment.environment
  receipt["lighting"] = {"native_ssao": environment.ssao_enabled, "ssao_radius": environment.ssao_radius,
   "ssao_power": environment.ssao_power, "ssao_intensity": environment.ssao_intensity,
   "cast_levels": fixture.game.terrain_shadows.cast_levels,
   "contact_levels": fixture.game.terrain_shadows.contact_levels}
  receipt["graphics"] = {"window_size": str(root.size), "world_size": str(fixture.game.view.size),
   "msaa_3d": fixture.game.view.msaa_3d, "scale_3d": fixture.game.view.scaling_3d_scale,
   "fxaa": fixture.game.view.screen_space_aa, "retro": fixture.game.retro_filter.selected_effects.duplicate(),
   "shadow_atlas": options.shadow_resolution(), "shadow_cascades": options.shadow_cascades(),
   "ultra_filter": options.ultra_filter_enabled(),
   "project_shadow_filter": ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")}
  receipt["image"] = theme + ".png"
  # Take a second view in the same paused session. The primary evidence
  # above always retains the requested gameplay camera and settings.
  if scenery_target.is_finite():
   fixture.game.presentation.camera_settings.zoom = .6
   fixture.game.presentation.reset_camera(scenery_target)
   fixture.game._process(0.0)
   var wide := fixture.state()
   if expected_scenery.is_empty(): expected_scenery = wide
   check(wide == expected_scenery, "Scenery camera differs between Zones: " + theme)
   for key: String in before:
    if not key.begins_with("camera_"): check(wide[key] == before[key], "Scenery view changed " + key)
   for frame in 12: await process_frame
   await RenderingServer.frame_post_draw
   check(fixture.state() == wide and fixture.authority_error().is_empty(), "Scenery view advanced the session: " + theme)
   check(fixture.still_current(), "Source/bake changed during scenery capture: " + theme)
   var path := "scenery/" + theme + ".png"
   check(root.get_texture().get_image().save_png(output.path_join(path)) == OK, "Could not save " + path)
   receipt["scenery_view"] = {"state":wide, "image":path, "target":str(scenery_target)}
  captures.append(receipt)
  print("PROTOTYPE_APPEARANCE | ", theme, " | ", JSON.stringify(before))
  await fixture.close()
 var file := FileAccess.open(output.path_join("manifest.json"), FileAccess.WRITE)
 if file:
  file.store_string(JSON.stringify({"authority": "Prototype", "complete": failures == 0 and captures.size() == themes.size(), "captures": captures}, "  "))
 else: check(false, "Cannot write capture manifest")
 print("RESULT | Prototype appearance | %d captures | %d failures" % [captures.size(), failures])
 quit(1 if failures else 0)
