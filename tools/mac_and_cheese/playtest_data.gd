extends Node
## Installed only in the two private export snapshots. The launcher owns HOME
## before Godot starts. There is deliberately no filesystem browser or uploader.

const RUNS := "telemetry/runs"
const RUN_NAME := "^\\d{4}-\\d{2}-\\d{2}_\\d{2}-\\d{2}-\\d{2}_seed--?\\d+_(practice|challenge)_[A-Za-z0-9_-]+\\.json$"
const CARD_NAME := "^(collection|sandbox)\\.json(\\.\\d+)?$"
const DISCOVERIES := "buddy_compendium.json"
var game := str(ProjectSettings.get_setting("playtest/data_id", ""))
var dialog: AcceptDialog
var status: Label
var confirmation: ConfirmationDialog
var previous_mode: ProcessMode
var scene: Node

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if OS.get_name() == "macOS":
		var home := OS.get_environment("HOME")
		if not home.ends_with("/MacAndCheese/" + game) or OS.get_user_data_dir() != home + "/Library/Application Support/Playtest":
			push_error("Missing private playtest directory. Open the application from Finder.")
			get_tree().quit(1)
			return
		# Godot's macOS window coordinates are backing pixels. Keep the
		# existing logical size on Retina without covering the Dock or menu.
		var window := get_window()
		if window.mode == Window.MODE_WINDOWED:
			var area := DisplayServer.screen_get_usable_rect(window.current_screen)
			var scale := minf(DisplayServer.screen_get_max_scale(),
				0.92 * minf(float(area.size.x) / window.size.x, float(area.size.y) / window.size.y))
			window.size = Vector2i(Vector2(window.size) * scale)
			window.position = area.get_center() - window.size / 2

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.keycode == KEY_D:
		get_viewport().set_input_as_handled()
		open()

func open() -> void:
	if not dialog:
		_make_dialog()
	if dialog.visible:
		return
	scene = get_tree().current_scene
	if is_instance_valid(scene):
		if scene.has_method("_flush_run_feel"):
			scene.call("_flush_run_feel")
		previous_mode = scene.process_mode
		scene.process_mode = PROCESS_MODE_DISABLED
	status.text = "Progress is temporary. macOS can remove it at any time."
	dialog.popup_centered()

func _make_dialog() -> void:
	dialog = AcceptDialog.new()
	dialog.title = "Playtest Data"
	dialog.ok_button_text = "Back to game"
	dialog.exclusive = true
	dialog.transient = true
	dialog.visibility_changed.connect(func():
		if not dialog.visible and is_instance_valid(scene):
			scene.process_mode = previous_mode)
	add_child(dialog)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size = Vector2(510, 0)
	stack.add_theme_constant_override("separation", 12)
	dialog.add_child(stack)
	var description := Label.new()
	description.text = "Saved runs and notes" if game == "SpinballRunners" else "Saved profiles, packs, decks and feedback"
	description.text += "  •  Local only"
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(description)
	confirmation = ConfirmationDialog.new()
	confirmation.title = "Clear Playtest Data"
	confirmation.dialog_text = "Delete this game's temporary progress, settings, feedback\nand playtest ZIPs, then quit? This cannot be undone."
	confirmation.ok_button_text = "Delete and quit"
	confirmation.confirmed.connect(_erase_and_quit)
	dialog.add_child(confirmation)
	_button(stack, "Open Playtest Data Folder", _show_folder)
	_button(stack, "Export Playtest Data", _export)
	_button(stack, "Clear Playtest Data", func():
		confirmation.popup_centered()
		confirmation.get_cancel_button().grab_focus())
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 56
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(status)

func _button(stack: Control, title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 46
	button.pressed.connect(action)
	stack.add_child(button)

func _show_folder() -> void:
	if OS.shell_open(OS.get_user_data_dir()) != OK:
		status.text = OS.get_user_data_dir()

func _export() -> void:
	var path := create_archive()
	if path.is_empty():
		status.text = "No saved records yet, or ZIP could not be written. Check the data folder."
		return
	status.text = "Share this ZIP manually before clearing data:\n" + path.get_file()
	if OS.shell_show_in_file_manager(ProjectSettings.globalize_path(path)) != OK:
		_show_folder()

func _erase_and_quit() -> void:
	if clear_records():
		get_tree().quit()
	else:
		status.text = "Some files could not be removed. Check the data folder."

# Enumerate only game-owned names. Never recurse, follow links, or include
# graphics settings, engine logs, previous exports or arbitrary JSON in a ZIP.
func _files(relative: String = "") -> Array[String]:
	var result: Array[String] = []
	var directory := DirAccess.open("user://")
	if not directory:
		return result
	for part in relative.split("/", false):
		if directory.is_link(part) or directory.change_dir(part) != OK:
			return result
	for file in directory.get_files():
		if not directory.is_link(file):
			result.append(file)
	return result

func _records(clear: bool) -> Array[String]:
	var result: Array[String] = []
	if game == "SpinballRunners":
		var pattern := RegEx.create_from_string(RUN_NAME)
		for file in _files(RUNS):
			if pattern.search(file):
				result.append(RUNS.path_join(file))
		if clear:
			for file in _files():
				if file in ["graphics_settings.cfg", "prototype_settings.cfg", DISCOVERIES, DISCOVERIES + ".bak", DISCOVERIES + ".tmp"]:
					result.append(file)
	elif game == "BumperShot":
		var pattern := RegEx.create_from_string(CARD_NAME)
		for file in _files():
			if pattern.search(file) or (clear and pattern.search(file.trim_suffix(".tmp"))):
				result.append(file)
	return result

func create_archive() -> String:
	var archive := ZIPPacker.new()
	var name := "user://%s-Playtest-%d-%d.zip" % [game, int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
	var directory := DirAccess.open("user://")
	if not directory or directory.is_link(name.get_file()) or FileAccess.file_exists(name):
		return ""
	var included := 0
	for relative in _records(false):
		var bytes := FileAccess.get_file_as_bytes("user://" + relative)
		var data: Variant = JSON.parse_string(bytes.get_string_from_utf8())
		if not data is Dictionary:
			continue
		if game == "SpinballRunners":
			if not data.has_all(["telemetry_format_version", "run_seed", "acts", "buddy_drafts", "character"]):
				continue
		elif data.get("kind") != "pocket-arcade-native" or not data.has_all(["cards", "packs", "decks", "feedback"]):
			continue
		if included == 0 and archive.open(name) != OK:
			return ""
		if archive.start_file(relative) != OK or archive.write_file(bytes) != OK or archive.close_file() != OK:
			archive.close()
			DirAccess.remove_absolute(name)
			return ""
		included += 1
	if included == 0:
		return ""
	if archive.close() != OK:
		DirAccess.remove_absolute(name)
		return ""
	return name

func clear_records() -> bool:
	var ok := true
	var owned := _records(true)
	var exports := RegEx.create_from_string("^" + game + "-Playtest-\\d+-\\d+\\.zip$")
	for file in _files():
		if exports.search(file):
			owned.append(file)
	for relative in owned:
		if DirAccess.remove_absolute("user://" + relative) != OK:
			ok = false
	return ok
