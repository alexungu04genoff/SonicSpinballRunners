extends RefCounted
## Native play windows and the renderer used by authoring previews.

static func fit_to_display(window: Window) -> void:
 if DisplayServer.get_name() == "headless" or window.is_embedded(): return
 var resize_ui := _fit_content.bind(window)
 if not window.size_changed.is_connected(resize_ui): window.size_changed.connect(resize_ui)
 _fit_content(window)
 if window.mode != Window.MODE_WINDOWED: return
 var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
 var frame := (window.get_size_with_decorations() - window.size).max(Vector2i.ZERO)
 var available := (usable.size - frame).max(Vector2i.ONE)
 if window.size.x <= available.x and window.size.y <= available.y: return
 var origin := window.get_position_with_decorations()
 var inset := window.position - origin
 var scale := minf(float(available.x) / window.size.x, float(available.y) / window.size.y)
 window.size = Vector2i((Vector2(window.size) * scale).floor()).max(Vector2i.ONE)
 window.position = origin.clamp(usable.position, (usable.end - frame - window.size).max(usable.position)) + inset

static func _fit_content(window: Window) -> void:
 var design := Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
 var reference := window.size.clamp(Vector2i.ONE, design)
 if reference != window.content_scale_size: window.content_scale_size = reference

static func renderer_arguments(window: Window = null) -> PackedStringArray:
 var arguments := PackedStringArray()
 if DisplayServer.get_name() != "headless":
  arguments.append_array(["--rendering-method", RenderingServer.get_current_rendering_method(),
   "--rendering-driver", RenderingServer.get_current_rendering_driver_name()])
 if window != null: arguments.append_array(["--screen", str(window.current_screen)])
 return arguments

static func profile_arguments() -> PackedStringArray:
 var result := PackedStringArray()
 for argument: String in OS.get_cmdline_user_args():
  if argument.begins_with("--graphics-profile="): result.append(argument)
 return result
