extends SceneTree
## Graphical A/B captures and viewport timings in the normal Green Hill application.
## Headless mode checks wiring/restoration; it cannot validate pixels or GPU cost.
const Filter := preload("res://scripts/retro/retro_filter.gd")
const FOOTER := Rect2i(0, 710, 1280, 190)
var output := "res://test-results/retro-stack"
var game: Node
var checks := 0
var failures := 0
var graphical := false
var baseline: Image
var crt_footer: PackedByteArray

func _initialize() -> void:
 call_deferred("run")

func check(ok: bool, description: String) -> void:
 checks += 1
 if ok:
  print("PASS | ", description)
 else:
  failures += 1
  push_error("FAIL | " + description)

func frames(count: int) -> void:
 for _i in count:
  await process_frame

func freeze_processes(node: Node) -> void:
 node.set_process(false)
 node.set_physics_process(false)
 for child in node.get_children():
  freeze_processes(child)

func snapshot() -> Array:
 return [game.ball.position, game.ball.linear_velocity, game.score, game.rings_collected,
  game.authored_document.fingerprint(), game.tuning.effective.duplicate(true), game.presentation.camera.global_transform,
  game.presentation.camera.fov, game.presentation.camera_settings.duplicate(true), Engine.physics_ticks_per_second]

func key(shift := false) -> void:
 var event := InputEventKey.new()
 event.physical_keycode = KEY_F4
 event.keycode = KEY_F4
 event.pressed = true
 event.shift_pressed = shift
 root.push_input(event, true)
 event = event.duplicate()
 event.pressed = false
 root.push_input(event, true)
 await frames(3)

func image_now() -> Image:
 await RenderingServer.frame_post_draw
 return root.get_texture().get_image()

func check_curvature(curved: Image) -> void:
 var slider: HSlider = game.retro_controls.fields.crt_curvature
 var original := slider.value
 slider.value = 0.0
 await frames(3)
 var flat := await image_now()
 var size := curved.get_size()
 var center := Rect2i(Vector2i.ZERO, size).grow(-ceili(mini(size.x, size.y) * 0.06))
 check(curved.get_region(center).get_data() == flat.get_region(center).get_data(), "Tube curvature preserves the center pixel for pixel")
 for x in [0, size.x - 1]:
  for y in [0, size.y - 1]:
   check(curved.get_pixel(x, y).v == 0.0 and flat.get_pixel(x, y).v > 0.0, "Only the curved tube masks corner (%d, %d)" % [x, y])
 slider.value = original

func stats(values: Array[float]) -> Dictionary:
 values.sort()
 var total := 0.0
 for value in values:
  total += value
 return {"mean_ms": total / values.size(), "median_ms": values[values.size() / 2], "p95_ms": values[int(values.size() * 0.95)]}

func measure(index: int) -> Dictionary:
 if index < 5:
  game.retro_filter.set_preset(index)
 else:
  game.retro_filter.set_effects([Filter.Preset.PIXEL, Filter.Preset.CRT] if index == 5 else Filter.ORDER)
 # Warm shaders, screen-copy buffers and GPU timestamp queries before sampling.
 await frames(90)
 var wall: Array[float] = []
 var gpu: Array[float] = []
 var cpu: Array[float] = []
 var previous := Time.get_ticks_usec()
 for _sample in 240:
  await RenderingServer.frame_post_draw
  var now := Time.get_ticks_usec()
  wall.append((now - previous) / 1000.0)
  previous = now
  var gpu_ms := 0.0
  var cpu_ms := RenderingServer.get_frame_setup_time_cpu()
  for viewport: Viewport in [root, game.view]:
   gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport.get_viewport_rid())
   cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(viewport.get_viewport_rid())
  gpu.append(gpu_ms)
  cpu.append(cpu_ms)
 return {"preset": game.retro_filter.display_name(), "world_size": str(game.view.size), "frame": stats(wall), "gpu": stats(gpu), "render_cpu": stats(cpu)}

func run() -> void:
 graphical = DisplayServer.get_name() != "headless"
 if OS.get_cmdline_user_args().has("--native-report"):
  output += "-native"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
 game = load("res://experiments/visual_lab/visual_lab.tscn").instantiate()

 root.add_child(game)
 await frames(45)
 check(game.retro_filter.selected_effects == [Filter.Preset.N64, Filter.Preset.VHS, Filter.Preset.CRT], "Normal application starts with the selected N64/VHS/CRT stack")
 check(game.presentation.camera_preset == TablePresentation.CameraPreset.DRAMATIC_PINBALL and game.presentation.camera_settings.zoom == 2.0 and game.debug_panel.camera_fields.zoom.value == 2.0, "Dramatic Pinball and zoom 2 are synchronized startup defaults")
 var defaults = game.retro_filter.settings
 var width_480p := 2 * roundi(game.view_container.size.aspect() * Filter.VGA_LINES * 0.5)
 check(game.view.size == Vector2i(width_480p, 480) and game.retro_filter.crt_display.get_shader_parameter("raster_lines") == 480 and game.retro_controls.fixed_raster.button_pressed, "Full Retro starts with a 480-line source and matching display raster at the playfield aspect")
 var display := game.retro_filter.crt_layer as Filter.CRTLayer
 check(is_equal_approx(game.retro_filter.crt_display.get_shader_parameter("curvature"), 0.015), "CRT starts with subtle tube curvature")
 check(display.get_viewport() == root and display.layer > 1024 and display.visible, "CRT covers the root viewport above embedded popups")
 check(game.retro_filter._output.material != display.material, "The world is not filtered by CRT twice")
 if graphical:
  var startup := await image_now()
  startup.save_png(output + "/startup-defaults.png")
 check(defaults.n64_resolution_divisor == 1.9 and defaults.n64_color_levels == 119 and defaults.n64_dither_strength == 0.75, "N64 sampling loads from the project defaults")
 check(defaults.vhs_wobble == 0.00015 and defaults.vhs_grain == 0.010 and defaults.vhs_tracking == 0.001, "Full Retro starts with the shared grain and tracking settings")
 check(defaults.crt_raster_lines == 300 and defaults.crt_broad_lines == 0.56 and defaults.crt_scanlines == 0.62 and defaults.crt_mask == 0.02 and defaults.crt_cell_size == 3.0, "The shared CRT preset starts with the stronger beam and the middle frame's grille")
 check(defaults.crt_glow == 0.54 and defaults.crt_glow_radius == 3.0 and defaults.crt_brightness == 0.0, "The shared CRT preset starts with the middle frame's glow and brightness")
 defaults.vhs_grain = 0.013
 game.retro_controls.soft_grid.button_pressed = true
 check(game.retro_filter.crt_display.get_shader_parameter("broad_lines") == 0.5 and defaults.vhs_grain == 0.007 and game.view.size.y == 480, "Quieter comparison restores the original middle frame at the same source resolution")
 game.retro_controls.soft_grid.button_pressed = false
 check(defaults.crt_broad_lines == 0.56 and defaults.vhs_grain == 0.013 and defaults.crt_glow == 0.54, "Closing the comparison restores the previous tuning including a custom grain setting")
 game.retro_controls.reset_tuning()
 check(game.retro_filter.settings.vhs_grain == 0.010, "Reset tuning restores the shared grain default")
 game.retro_filter.set_preset(Filter.Preset.OFF)
 await frames(4)
 paused = true
 Engine.time_scale = 0.0 # Freeze shader TIME as well as node processing during image comparisons.
 # Freeze the entire same scene, including cosmetic animations and HUD counters.
 # Only preset shaders change; camera, actors, rings, lights and geometry stay fixed.
 freeze_processes(game)
 game.retro_controls.visible = false
 await frames(4)
 var original := snapshot()
 var original_size: Vector2i = game.view.size
 var original_filter: int = game.view_container.texture_filter
 if graphical:
  baseline = await image_now()
  baseline.save_png(output + "/off.png")
 for index in range(1, 6):
  await key()
  var selected := index % 5
  var menu: PopupMenu = game.retro_controls.selector.get_popup()
  check(game.retro_filter.preset == selected and (selected == 0 or menu.is_item_checked(menu.get_item_index(selected))), "F4 cycles and synchronizes selector: " + Filter.NAMES[selected])
  check(snapshot() == original, "Preset preserves camera and gameplay state: " + Filter.NAMES[selected])
  check(game.debug_panel.get_viewport() == root and game.lab_ui.get_viewport() == root and game.act_ui.get_viewport() == root, "HUD, debug, Scorecraft and menus stay in native root viewport")
  if graphical:
   var rendered := await image_now()
   rendered.save_png(output + "/" + ["off-restored", "pixel", "n64", "crt", "vhs"][selected] + ".png")
   # The opaque footer contains actual UI and is independent of the world behind it.
   var footer := rendered.get_region(FOOTER).get_data()
   if selected == Filter.Preset.CRT:
    crt_footer = footer
    await check_curvature(rendered)
   check((baseline.get_region(FOOTER).get_data() != footer) == (selected == Filter.Preset.CRT), "Only CRT affects the HUD in preset " + Filter.NAMES[selected])
   if selected == 0:
    check(baseline.get_data() == rendered.get_data(), "OFF round-trip restores identical full-frame pixels")
   else:
    check(baseline.get_data() != rendered.get_data(), "Preset visibly changes world pixels: " + Filter.NAMES[selected])
 check(game.view.size == original_size and game.view_container.texture_filter == original_filter and game.view_container.material == null, "OFF restores resolution, sampler and original material")
 # Selector path works too, including while the normal F1 panel is visible.
 game.toggle_debug()
 game.retro_controls.selector.get_popup().id_pressed.emit(Filter.Preset.PIXEL)
 await frames(4)
 check(game.retro_filter.preset == Filter.Preset.PIXEL and game.view.size == Vector2i(game.view_container.size / 2.0), "Debug panel resizes filtered world without filtering its UI")
 game.toggle_debug()
 game.retro_filter.set_preset(Filter.Preset.OFF)
 await frames(4)
 await check_stacking(original)
 await check_ranges(original)
 if graphical:
  var window_size := DisplayServer.window_get_size()
  var window_mode := DisplayServer.window_get_mode()
  game.fullscreen_button.pressed.emit()
  await frames(12)
  check(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN and game.player_view and not game.development_footer.is_visible_in_tree(), "Play View button enters fullscreen and hides the development toolbar")
  check(game.view.size == Vector2i(game.view_container.size), "World viewport follows fullscreen sizing")
  var fullscreen_key := InputEventKey.new()
  fullscreen_key.physical_keycode = KEY_F11
  fullscreen_key.pressed = true
  root.push_input(fullscreen_key, true)
  await frames(12)
  check(DisplayServer.window_get_mode() == window_mode and DisplayServer.window_get_size() == window_size and not game.player_view and game.fullscreen_button.text == "F11  Play View", "F11 restores the previous development window mode and dimensions")
 if graphical and OS.get_cmdline_user_args().has("--benchmark"):
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
  Engine.max_fps = 0
  for viewport: Viewport in [root, game.view]:
   RenderingServer.viewport_set_measure_render_time(viewport.get_viewport_rid(), true)
  var report := {"godot": Engine.get_version_info().string, "adapter": RenderingServer.get_video_adapter_name(), "driver": RenderingServer.get_current_rendering_driver_name(), "root_size": str(root.size), "samples": 240, "warmup": 90, "runs": []}
  # Reverse pass reduces order/thermal bias. These are static-scene rendering costs.
  for index in [0, 1, 2, 3, 4, 5, 6, 6, 5, 4, 3, 2, 1, 0]:
   var result := await measure(index)
   report.runs.append(result)
   print("RETRO_PERF | ", JSON.stringify(result))
  var file := FileAccess.open(output + "/performance.json", FileAccess.WRITE)
  file.store_string(JSON.stringify(report, "  "))
 # Removing just the adapter returns to the exact legacy presentation path.
 game.retro_filter.set_preset(Filter.Preset.OFF)
 game.retro_filter.queue_free()
 await frames(4)
 check(game.view_container.material == null and game.view.size == original_size, "Adapter removal restores the original presentation path")
 check(not is_instance_valid(game.retro_controls), "Adapter removal also removes its controls and key handler")
 if graphical:
  var removed := await image_now()
  # Removing the toolbar button intentionally changes footer layout; the world must match.
  var world := Rect2i(0, 0, 1280, 690)
  check(removed.get_region(world).get_data() == baseline.get_region(world).get_data(), "OFF world matches the adapter removed entirely")
 game.queue_free()
 await frames(3)
 print("RESULT | Retro filters | %d checks | %d failures" % [checks, failures])
 quit(0 if failures == 0 else 1)

func check_stacking(original: Array) -> void:
 var adapter = game.retro_filter
 var controls = game.retro_controls
 controls.selector.get_popup().id_pressed.emit(Filter.Preset.PIXEL)
 controls.selector.get_popup().id_pressed.emit(Filter.Preset.CRT)
 check(adapter.selected_effects == [Filter.Preset.PIXEL, Filter.Preset.CRT], "Multiselect adds CRT without replacing Pixel")
 controls.selector.get_popup().id_pressed.emit(Filter.Preset.PIXEL)
 check(adapter.selected_effects == [Filter.Preset.CRT], "Unchecking Pixel preserves CRT")
 for mask in 16:
  var selected: Array = []
  for effect in range(1, 5):
   if mask & (1 << (effect - 1)):
    selected.append(effect)
  adapter.set_effects(selected)
  await frames(3)
  check(snapshot() == original, "Stack %d preserves camera and gameplay state" % mask)
  var enabled_passes := 0
  var correct := true
  for effect: int in Filter.ORDER:
   var enabled: bool = adapter.crt_layer.visible
   if effect != Filter.Preset.CRT:
    enabled = adapter.passes[effect].rect.visible
    correct = correct and adapter.passes[effect].copy.visible == enabled
   enabled_passes += int(enabled)
   correct = correct and enabled == selected.has(effect) and controls.checks[effect].button_pressed == enabled
  check(correct and enabled_passes == selected.size(), "Stack %d renders exactly its selected passes and synchronizes checkboxes" % mask)
  if graphical:
   var frame := await image_now()
   var expected := crt_footer if selected.has(Filter.Preset.CRT) else baseline.get_region(FOOTER).get_data()
   check(frame.get_region(FOOTER).get_data() == expected, "Stack %d applies only the selected CRT pass to the HUD" % mask)
   if mask in [5, 12, 15]:
    frame.save_png(output + "/stack-%d.png" % mask)
   if mask == 5:
    check(frame.get_data() != Image.load_from_file(ProjectSettings.globalize_path(output + "/pixel.png")).get_data() and frame.get_data() != Image.load_from_file(ProjectSettings.globalize_path(output + "/crt.png")).get_data(), "Pixel plus CRT differs visibly from either individual effect")
 adapter.set_effects([Filter.Preset.PIXEL, Filter.Preset.CRT])
 controls.fixed_raster.button_pressed = false
 # Hold the display pattern fixed while changing only the world's resolution.
 controls.fields.crt_raster_lines.value = Filter.VGA_LINES
 await frames(3)
 check(game.view.size == Vector2i(game.view_container.size / adapter.settings.pixel_resolution_divisor) and game.lab_ui.get_viewport() == root, "The resolution divisor scales only the playfield")
 if graphical:
  var resized := await image_now()
  check(resized.get_region(FOOTER).get_data() == crt_footer, "World rescaling keeps the CRT-filtered HUD pixel-identical")
 var original_cell: float = adapter.settings.crt_cell_size
 var original_glow: float = adapter.settings.crt_glow
 controls.fields.crt_cell_size.value = 12
 controls.fields.crt_raster_lines.value = 240
 controls.fields.crt_glow.value = 0.6
 controls.fields.crt_brightness.value = 0.08
 await frames(3)
 check(adapter.crt_display.get_shader_parameter("grille_pitch") == 12 and adapter.crt_display.get_shader_parameter("raster_lines") == 240 and is_equal_approx(adapter.settings.crt_brightness, 0.08) and adapter.crt_display.get_shader_parameter("glow_strength") == 0.6, "Live sliders independently update grille pitch, raster, brightness and glow")
 check(snapshot() == original, "Live tuning preserves gameplay and camera state")
 if graphical:
  var tuned := await image_now()
  tuned.save_png(output + "/pixel-crt-tuned.png")
 controls.visible = true
 controls.toast.hide()
 await key(true)
 check(controls.tuning_panel.visible and adapter.selected_effects == [Filter.Preset.PIXEL, Filter.Preset.CRT], "Shift+F4 opens live tuning without changing the stack")
 check(root.get_visible_rect().encloses(controls.tuning_panel.get_global_rect()) and controls.open_button.get_global_rect().end.x <= root.get_visible_rect().end.x, "Tuning panel and normal Retro button fit the window")
 if graphical:
  var ui := await image_now()
  ui.save_png(output + "/live-tuning.png")
 controls.toggle_panel()
 controls.visible = false
 controls.reset_tuning()
 check(adapter.settings.crt_cell_size == original_cell and adapter.settings.crt_glow == original_glow and adapter.selected_effects.size() == 2, "Reset tuning restores defaults while keeping the selected stack")
 await key()
 check(adapter.preset == Filter.Preset.OFF, "F4 returns a custom stack to OFF")
 await frames(3)
 if graphical:
  var off := await image_now()
  check(off.get_data() == baseline.get_data(), "OFF remains pixel-identical after stacking and live tuning")

func check_ranges(original: Array) -> void:
 var adapter = game.retro_filter
 var controls = game.retro_controls
 adapter.set_effects([Filter.Preset.PIXEL, Filter.Preset.CRT])
 controls.fixed_raster.button_pressed = false
 controls.fields.pixel_resolution_divisor.value = 1.1
 controls.fields.crt_cell_size.value = 1.0
 await frames(4)
 check(is_equal_approx(adapter.settings.pixel_resolution_divisor, 1.1) and game.view.size == Vector2i(game.view_container.size / 1.1), "Resolution divisor 1.1 renders the actual fractional viewport size")
 check(adapter.crt_display.get_shader_parameter("grille_pitch") == 1.0, "Grille accepts one-pixel pitch and filters unresolved detail")
 game.toggle_debug()
 await frames(4)
 check(game.view.size == Vector2i(game.view_container.size / 1.1), "Fractional resolution follows F1 layout resizing")
 game.toggle_debug()
 adapter.toggle_effect(Filter.Preset.N64)
 controls.fields.n64_resolution_divisor.value = 1.7
 await frames(4)
 check(game.view.size == Vector2i(game.view_container.size / 1.7), "Stacked fractional divisors choose the larger value")
 adapter.set_effects(Filter.ORDER)
 for maximum in [false, true]:
  var matched := true
  for name: String in controls.fields:
   var slider: HSlider = controls.fields[name]
   var endpoint := slider.max_value if maximum else slider.min_value
   slider.value = endpoint
   matched = matched and is_equal_approx(float(adapter.settings.get(name)), endpoint)
  await frames(4)
  check(matched and snapshot() == original, "All sliders accept their %s endpoints without changing gameplay" % ("maximum" if maximum else "minimum"))
  if graphical:
   var frame := await image_now()
   check(frame.get_region(FOOTER).get_data() != crt_footer, "Extreme CRT slider values change the HUD from the default CRT image")
 controls.reset_tuning()
 adapter.set_preset(Filter.Preset.OFF)
 await frames(4)
 if graphical:
  var off := await image_now()
  check(off.get_data() == baseline.get_data(), "OFF restores identical pixels after fractional and extreme tuning")
