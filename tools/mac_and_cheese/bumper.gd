extends "res://main.gd"
## The Felix build starts in the unrestricted native workshop. The short
## tutorial remains available from How to play without blocking normal matches.

func _ready():
	# Apple Silicon shares memory with the CPU. The normal integrated GPU
	# fallback would reduce the workshop's fixed 480p CRT input a second time.
	if OS.get_name() == "macOS" and RenderingServer.get_current_rendering_method() == "forward_plus" \
			and RenderingServer.get_video_adapter_name().to_lower().begins_with("apple m") \
			and not FileAccess.file_exists("user://graphics_settings.cfg"):
		var quality = load("res://scripts/rendering_options.gd")
		quality.update_quality(quality.preset("desktop"), false)
	super._ready()
	get_window().title = "Bumper Shot - Felix Debug Edition"
	print("Bumper Shot / Felix Debug Edition ready")

func load_profile(lab):
	# Only override the initial selection. Keep the workshop profile switch.
	super.load_profile(lab or profile_path.is_empty())

func go(next, practice = ""):
	super.go(next, practice)
	if page != "battle":
		btn(nav, "Playtest Data", 500, 14, 170, 48, _show_data, BLUE)

func _show_data():
	get_node("/root/PlaytestData").open()
