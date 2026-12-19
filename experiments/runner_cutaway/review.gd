extends SceneTree
## Run with --screen <secondary> --script res://experiments/runner_cutaway/review.gd.
## Add -- --palm, --ramp or --loop for other scenes. Use --capture to compare the blends.
const Fixture = preload("res://tests/prototype_appearance_fixture.gd")
const Cutaway = preload("res://scripts/rendering/runner_cutaway.gd")
const Options = preload("res://scripts/rendering_options.gd")
const WALL_CASES := {"trick": Vector2(410, 140), "roll": Vector2(410, 140), "open": Vector2(410, 106),
 "edge": Vector2(410, 128), "partial": Vector2(410, 134)}
const PALM_CASES := {"trick": Vector2(325, 189), "roll": Vector2(325, 189), "open": Vector2(260, 183)}
const SCENES := {
 "wall": ["res://data/acts/Authored/GateDash.tres", "casino_night", WALL_CASES],
 "palm": [Fixture.DEFAULT_ACT, "green_hill", PALM_CASES],
 "ramp": ["res://data/acts/Authored/Ribbon Viaduct.tres", "green_hill",
  {"trick": Vector2(222, 248), "roll": Vector2(222, 248), "open": Vector2(288, 394)}],
 "loop": ["res://data/acts/Authored/Corkscrew Quay.tres", "green_hill",
  {"trick": Vector2(308, 252), "roll": Vector2(308, 252), "open": Vector2(285, 342)}],
}
const MODES := {"off": 0, "smooth": 0, "1x1": 1, "2x2": 2, "3x3": 3}
var fixture := Fixture.new()
var cases: Dictionary
var cut: Cutaway
var enabled := true
var candidate := false
var dithered := true
var pixel_size := 2
var output := "res://test-results/runner-cutaway"

func _initialize() -> void:
 Engine.time_scale = 0.0
 run.call_deferred()

func run() -> void:
 if DisplayServer.get_name() == "headless" or root.current_screen == DisplayServer.get_primary_screen():
  push_error("Start the graphical review on the secondary display with --screen.")
  quit(1)
  return
 print("CUTAWAY_DISPLAY | ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
 root.size = Vector2i(1440, 1000)
 preload("res://scripts/diagnostics/shadow_review.gd").position_review_window(root)
 var scene := "wall"
 for arg in OS.get_cmdline_user_args():
  if arg.trim_prefix("--") in SCENES: scene = arg.trim_prefix("--")
 var reference_theme: String = SCENES[scene][1]
 cases = SCENES[scene][2]
 var theme := reference_theme
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--theme="): theme = arg.trim_prefix("--theme=")
 if theme not in Fixture.Registry.IDS:
  push_error("Unknown theme " + theme)
  quit(1)
  return
 output = output.path_join(theme + "-" + scene)
 DirAccess.make_dir_recursive_absolute(output)
 Options.settings_path = output.path_join("graphics.cfg")
 Options.set_pixel_profile(4, 100)
 if not await fixture.open(self, SCENES[scene][0], theme, output):
  push_error(fixture.error)
  await fixture.close()
  quit(1)
  return
 var game := fixture.game
 game._detach_launch_tube()
 game.ball.serve_pending = false
 cut = game.runner_cutaway
 if not cut:
  push_error("The runner cutaway requires Forward+.")
  await fixture.close()
  quit(1)
  return
 if "--capture" not in OS.get_cmdline_user_args():
  place(cases.trick, true)
  root.window_input.connect(on_input)
  return
 var ok := true
 for name: String in cases:
  place(cases[name], name == "trick")
  var state := fixture.state()
  var original := ""
  for mode: String in MODES:
   cut.visible = mode != "off" and candidate
   cut.surface.set_shader_parameter("dither_px", MODES[mode])
   for frame in 5: await process_frame
   await RenderingServer.frame_post_draw
   var file := name + "-" + mode + ".png"
   var image := root.get_texture().get_image()
   if image.save_png(output.path_join(file)) != OK: ok = false
   if fixture.state() != state: ok = false
   if mode == "off":
    original = Fixture.image_digest(image)
   else:
    var changed := original != Fixture.image_digest(image)
    print("CUTAWAY | ", name, " | ", mode, " | changed=", changed, " | ", output)
    if theme == reference_theme and changed != (name not in ["open", "edge"]):
     push_error("Unexpected cutaway activation in " + file)
     ok = false
 ok = ok and fixture.authority_error().is_empty() and fixture.still_current()
 await fixture.close()
 quit(0 if ok else 1)

func place(position: Vector2, trick := false) -> void:
 var game := fixture.game
 var pose = game.character_pose
 pose.restore_ball()
 game.ball.position = position
 game.presentation.reset_camera()
 game._process(0.0)
 game.character._process(0.0)
 if trick:
  pose.trick_index = -1
  pose.start_trick()
  pose.place_trick(0.15)
 cut.refresh()
 candidate = cut.visible
 update_mode()

func update_mode() -> void:
 cut.visible = enabled and candidate
 cut.surface.set_shader_parameter("dither_px", pixel_size if dithered else 0)
 var mode := "%d×%d" % [pixel_size, pixel_size] if dithered else "Smooth"
 root.title = ("Cutaway " + mode if enabled else "Original") + "    |    Space   Toggle     D   Dither / Smooth     −/+   Size     1   Trick     2   Roll     3   Open     Up/Down   Move     Esc   Close"

func on_input(event: InputEvent) -> void:
 if not event is InputEventKey or not event.pressed: return
 if event.echo and event.keycode not in [KEY_UP, KEY_DOWN]: return
 match event.keycode:
  KEY_SPACE:
   enabled = not enabled
   update_mode()
  KEY_D:
   dithered = not dithered
   enabled = true
   update_mode()
  KEY_MINUS, KEY_EQUAL, KEY_PLUS:
   pixel_size = clampi(pixel_size + (-1 if event.keycode == KEY_MINUS else 1), 1, 3)
   dithered = true
   enabled = true
   update_mode()
  KEY_1: place(cases.trick, true)
  KEY_2: place(cases.roll)
  KEY_3: place(cases.open)
  KEY_UP: place(fixture.game.ball.position + Vector2.UP)
  KEY_DOWN: place(fixture.game.ball.position + Vector2.DOWN)
  KEY_ESCAPE:
   root.window_input.disconnect(on_input)
   await fixture.close()
   quit()
