extends SceneTree
## Build only the scenery used by the standalone Pocket Arcade project.
## Gameplay bodies, input, editor and pinball session code never enter the pack.
const Studio = preload("res://experiments/skyline_cruiser/cruiser.gd")
const Flicky = preload("res://scripts/decor/island_flicky.gd")
const Recipe = preload("res://scripts/endless/visual_recipe.gd")
const ENTRY := "res://experiments/skyline_cruiser/match_view.gd"
var files := {}
var includes := RegEx.new()

func _initialize() -> void:
 _run.call_deferred()

func _run() -> void:
 var output := "res://test-results/pocket-arcade"
 var args := OS.get_cmdline_user_args()
 var index := args.find("--skyline-output")
 if index >= 0 and index + 1 < args.size():
  output = ProjectSettings.localize_path(args[index + 1].replace("\\", "/"))
 if not output.begins_with("res://test-results/"):
  push_error("Skyline output must be under test-results in this project.")
  quit(1)
  return
 var boards := output.path_join("boards")
 if DirAccess.make_dir_recursive_absolute(boards) != OK:
  push_error("Could not create " + boards)
  quit(1)
  return
 includes.compile('(?:preload\\(|#include\\s+)"(res://[^"]+)"')
 for zone: String in Studio.Themes.IDS:
  var path := boards.path_join(zone + ".scn")
  if "--repack" not in OS.get_cmdline_user_args():
   var error := await _bake(zone, path)
   if not error.is_empty():
    push_error(zone + " " + error)
    quit(1)
    return
   print("Baked ", zone)
  files["res://skyline/" + zone + ".scn"] = path
  for dependency in ResourceLoader.get_dependencies(path):
   _include(dependency.split("::")[-1])
 _include(ENTRY)
 files["res://assets/models/big/motion.glb"] = "res://assets/models/big/motion.glb"
 for id in Flicky.available_species():
  var path := Flicky.ASSET_PATH % id
  files[path] = path
 var pack := PCKPacker.new()
 var cache := output.path_join("Skyline.tmp.pck")
 if pack.pck_start(cache) != OK:
  push_error("Could not open " + cache)
  quit(1)
  return
 for target: String in files:
  if not FileAccess.file_exists(files[target]) or pack.add_file(target, files[target]) != OK:
   push_error("Could not pack " + files[target])
   quit(1)
   return
 if pack.flush() != OK or DirAccess.rename_absolute(cache, output.path_join("Skyline.pck")) != OK:
  push_error("Could not publish Skyline.pck")
  quit(1)
  return
 # The single-file Windows build embeds these same resources directly.
 var manifest := FileAccess.open(output.path_join("Skyline.json"), FileAccess.WRITE)
 if not manifest:
  push_error("Could not write Skyline export manifest")
  quit(1)
  return
 manifest.store_string(JSON.stringify(files))
 manifest.close()
 print("Skyline ready / %d zones / %d files" % [Studio.Themes.IDS.size(), files.size()])
 quit()

func _bake(zone: String, path: String) -> String:
 var studio := Studio.new()
 var source := studio.presentation
 root.add_child(source)
 source.add_child(studio.spot)
 studio.theme_id = zone
 var error := studio._build_board()
 if error.is_empty():
  studio.set_froggy(false)
  await process_frame
  error = _save(studio, path)
 source.free()
 studio.models.free()
 studio.view.free()
 studio.retro.free()
 studio.free()
 return error

func _save(studio: Studio, path: String) -> String:
 var source := studio.presentation
 source._world_environment.name = "BoardEnvironment"
 source._key_light.name = "BoardSun"
 source.camera.name = "BoardCamera"
 studio.spot.name = "FishingLedge"
 studio.spot.set_meta("yaw", -deg_to_rad(studio.document.big_spot_rotation_degrees))
 for ring in source.ring_visuals: ring.set_meta("sky_ring", true)
 var board := Node3D.new()
 board.name = "Skyline"
 board.set_meta("looks", Studio.Variants.new().authored_records(studio.theme_id))
 for child in source.get_children():
  if child != source.ball_visual: child.reparent(board, false)
 # Restore the animated rig at runtime, like a streamed Act.
 for node in board.find_children("*", "Node3D", true, false):
  if not is_instance_valid(node) or node.get_script() != Flicky: continue
  node.set_meta("perch", [node.species, node.phase, node.plumage])
  if node.rig: node.rig.free()
 # Dummy rendering discards GPU instance buffers. Keep the CPU copy from
 # the same capture helper as Endless and restore it on the target GPU.
 var recipe := Recipe.new()
 for node in board.find_children("*", "", true, false):
  node.owner = board
  if node.get_script() != null: node.set_script(null)
  if node is MultiMeshInstance3D and node.multimesh != null and node.multimesh.instance_count > 0:
   node.set_meta("instances", recipe._capture_instances(node.multimesh))
   node.multimesh = null
 var scene := PackedScene.new()
 var result := scene.pack(board)
 board.free()
 if not recipe.error.is_empty(): return recipe.error
 if result == OK: result = ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS)
 return "" if result == OK else error_string(result)

func _include(path: String) -> void:
 if files.has(path): return
 files[path] = path
 var remap := ConfigFile.new()
 if FileAccess.file_exists(path + ".import") and remap.load(path + ".import") == OK:
  files[path + ".import"] = path + ".import"
  for key in remap.get_section_keys("remap"):
   if key.begins_with("path"):
    var target: String = remap.get_value("remap", key)
    files[target] = target
 elif path.get_extension() in ["gd", "gdshader", "gdshaderinc"]:
  for item in includes.search_all(FileAccess.get_file_as_string(path)):
   _include(item.get_string(1))
 else:
  for dependency in ResourceLoader.get_dependencies(path):
   _include(dependency.split("::")[-1])
