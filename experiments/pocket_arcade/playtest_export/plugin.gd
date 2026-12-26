@tool
extends EditorPlugin
## Only installed in a temporary export snapshot. Preserve the baked scenes'
## original res:// paths so the live camera can load them without a sidecar.
var exporter: EditorExportPlugin

class BoardContent extends EditorExportPlugin:
	func _get_name() -> String:
		return "BumperShotContent"

	func _export_begin(_features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
		var repo := OS.get_environment("POCKET_SOURCE").replace("\\","/")
		# An isolated build can pin its own bake instead of the workshop preview.
		var manifest := "res://addons/playtest_export/Skyline.manifest"
		if not FileAccess.file_exists(manifest):
			manifest = repo.path_join("test-results/pocket-arcade/Skyline.json")
		var files: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest))
		var cards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json")).cards
		if cards.size()!=100 or not files.has("res://experiments/skyline_cruiser/match_view.gd"):
			push_error("Incomplete card or scenery data.")
			return
		for id: String in cards:
			var folder := "pilot" if cards[id].pool=="pilot" else "rumble_party"
			var source := "res://assets/ui/buddies/%s/%s.png" % [folder,id]
			files["res://art/"+id+".png"] = source
		files["res://art/emerl.png"]="res://assets/ui/runners/guests/emerl.png"
		files["res://menu_theme.tres"]="res://assets/ui/runners/runners_theme.tres"
		for target: String in files:
			var source: String = files[target]
			if not target.begins_with("res://") or not source.begins_with("res://") or ".." in source:
				push_error("Invalid resource path in board manifest")
				return
			var bytes := FileAccess.get_file_as_bytes(repo.path_join(source.trim_prefix("res://")))
			if bytes.is_empty():
				push_error("Missing export content " + source)
				return
			if target.begins_with("res://art/") and Image.new().load_png_from_buffer(bytes)!=OK:
				push_error("Unreadable Buddy portrait " + source)
				return
			add_file(target,bytes,false)
		var notices := Engine.get_license_text()+"\n"+JSON.stringify(Engine.get_copyright_info(),"  ")
		var licenses := Engine.get_license_info()
		for key in licenses: notices+="\n"+key+"\n"+licenses[key]
		add_file("res://Godot licenses.txt",notices.to_utf8_buffer(),false)
		print("Embedded Skyline and 100 portraits")

func _enter_tree():
	exporter=BoardContent.new()
	add_export_plugin(exporter)

func _exit_tree():
	remove_export_plugin(exporter)
