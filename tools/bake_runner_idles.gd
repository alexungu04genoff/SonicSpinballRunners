extends "res://tools/bake_runner_portraits.gd"
## Freeze the full-detail portrait pose, keeping the skeleton and skin for menu motion.
## Run with -- --preview to inspect the packed rigs outside the game assets.
const DESTINATION := "res://assets/ui/runners/idle"

func run() -> void:
 if DisplayServer.get_name() == "headless":
  push_error("Use a graphical Godot run to frame the idle rigs.")
  quit(1)
  return
 var output := OUT.path_join("idle") if "--preview" in OS.get_cmdline_user_args() else DESTINATION
 DirAccess.make_dir_recursive_absolute(output)
 setup()
 for id: String in CharacterSpecials.CHARACTERS:
  if not await save_rig(id, output):
   push_error("Could not save idle rig for " + id)
   stage.free()
   quit(1)
   return
 stage.free()
 quit(0)

func save_rig(id: String, output: String) -> bool:
 var actor := pose_actor(id)
 if not actor: return false
 var shot := await render_body(id)
 if not shot: return false
 # Preserve one orthographic frame throughout the idle. Reframing each pose
 # would make planted feet drift when a runner turns or raises a hand.
 actor.set_meta("portrait_camera", camera.transform)
 actor.set_meta("portrait_size", camera.size)
 var player := actor.find_child("AnimationPlayer", true, false)
 if player: player.free()
 var scene := PackedScene.new()
 var result := scene.pack(actor)
 actor.free()
 if result != OK: return false
 var path := output.path_join(id + ".res")
 print("IDLE ", id, " ", shot.get_size())
 return ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS) == OK
