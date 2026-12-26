extends SceneTree
## Executed outside the game against each exported PCK and a fresh profile.

func _initialize() -> void:
	check.call_deferred()

func put(relative: String, data: Dictionary) -> void:
	var file := FileAccess.open("user://" + relative, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func check() -> void:
	var isolated := OS.get_environment("POCKET_REVIEW").replace("\\", "/")
	if isolated.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(isolated + "/"):
		push_error("Data checks require isolated APPDATA.")
		quit(1)
		return
	var panel := root.get_node("PlaytestData")
	assert(not ProjectSettings.get_setting_with_override("debug/file_logging/enable_file_logging"))
	assert(not ProjectSettings.get_setting("rendering/rendering_device/pipeline_cache/enable"))
	assert(ProjectSettings.get_setting("application/config/disable_project_settings_override.macos"))
	assert(ProjectSettings.get_setting("application/config/use_custom_user_dir"))
	assert(ProjectSettings.get_setting("application/config/custom_user_dir_name") == "Playtest")
	assert(ProjectSettings.get_setting("rendering/rendering_device/driver.macos") == "metal")
	assert(panel.game in ["SpinballRunners", "BumperShot"])
	panel.open()
	await process_frame
	assert(panel.dialog.visible)
	panel.dialog.hide()
	assert(panel.create_archive().is_empty())
	var path := "sandbox.json"
	var data := {"kind":"pocket-arcade-native", "cards":[], "packs":[], "decks":[], "feedback":{"notes":"test"}}
	if panel.game == "SpinballRunners":
		path = "telemetry/runs/2026-12-26_19-05-55_seed-100_challenge_loss_2.json"
		assert(DirAccess.make_dir_recursive_absolute("user://telemetry/runs") == OK)
		data = {"telemetry_format_version":6,"run_seed":100,"character":"sonic","acts":[],"buddy_drafts":[]}
		put("telemetry/runs/unrelated.json", data)
		put("buddy_compendium.json", {"version":1,"levels":{"chao":1}})
	put(path, data)
	put("other.json", data)
	put("unrelated.zip", data)
	var archive: String = panel.create_archive()
	var reader := ZIPReader.new()
	assert(reader.open(archive) == OK)
	# ZIPPacker emits an empty directory member for a nested run record.
	var expected := PackedStringArray([path])
	if panel.game == "SpinballRunners":
		expected.insert(0, "telemetry/runs/")
	assert(reader.get_files() == expected)
	assert(reader.read_file(path) == FileAccess.get_file_as_bytes("user://" + path))
	reader.close()
	assert(panel.clear_records())
	assert(not FileAccess.file_exists("user://" + path))
	assert(not FileAccess.file_exists(archive))
	assert(FileAccess.file_exists("user://other.json") and FileAccess.file_exists("user://unrelated.zip"))
	if panel.game == "SpinballRunners":
		assert(not FileAccess.file_exists("user://buddy_compendium.json"))
		assert(FileAccess.file_exists("user://telemetry/runs/unrelated.json"))
	print("Playtest data verification passed / ", panel.game)
	quit()
