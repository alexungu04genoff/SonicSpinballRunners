extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var session := preload("res://scripts/prototype/session.gd").new()
 session.settings_path = "user://integration-menu-readiness.cfg"
 var settings := ConfigFile.new()
 settings.set_value("run_setup", "selected_themes", ["green_hill", "casino_night"])
 settings.save(session.settings_path)
 root.add_child(session)
 var deadline := Time.get_ticks_msec() + 30000
 while session.setup_menu.checking and Time.get_ticks_msec() < deadline: await process_frame
 print("MENU_READINESS ", JSON.stringify({"checking":session.setup_menu.checking,
  "disabled":session.start_button.disabled, "reason":session.setup_menu.reason.text,
  "state":session.state, "themes":session.run_configuration.selected_theme_ids,
  "acts":session.run_configuration.selected_act_paths, "arguments":OS.get_cmdline_user_args()}))
 quit(1 if session.setup_menu.checking else 0)
