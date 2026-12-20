extends SceneTree
## Render the selector, HUD and results art from local rigs and Runners icons.
## Pass a RunnersDecomp/Assets path after --. Append --preview to leave game art alone.
const Assets = preload("res://experiments/visual_lab/runners_sonic_assets.gd")
const Chaos = preload("res://experiments/visual_lab/chaos/actor.gd")
const OUT := "res://test-results/roster-art"
const SHEETS := "res://assets/ui/runners"
const RIGS := "res://experiments/visual_lab/local/runners-decomp"
const SOURCE := RIGS + "/RunnersDecomp/Assets"
const Art = preload("res://scripts/prototype/menu_style.gd")
const NATIVE_FACES := {
 "sonic": 0, "tails": 1, "amy": 3, "shadow": 4, "blaze": 5,
 "rouge": 6, "omega": 7, "cream": 9, "espio": 10, "charmy": 11,
 "vector": 12, "silver": 13, "metal_sonic": 14, "tikal": 17,
}
# Sample the planted phase of each rig's landing. Preserve the custom studies' poses.
const PHASE := {"sonic": 0.0, "tails": 0.0, "shadow": 0.1, "knuckles": 0.0, "cream": 1.0, "charmy": 1.0}
const PITCH := {
 "sonic": -22, "shadow": -21, "espio": -47, "metal_sonic": -40, "knuckles": -23,
 "silver": -37, "rouge": -29, "blaze": -29, "vector": -17, "omega": -34,
 "big": -10, "sage": -16, "marine": -4, "charmy": -21, "eggman": -6,
}
# Wide silhouettes need more horizontal space to match compact heads at HUD scale.
const ICON_EDGES := {
 "big": 90, "shadow": 90, "cream": 89, "eggman": 89, "marine": 88, "omega": 86,
 "vector": 81, "metal_sonic": 74, "silver": 83, "emerl": 82, "chaos": 82,
 "sage": 66, "rouge": 82, "knuckles": 72,
}
const YAW := {"shadow": 6, "knuckles": 5, "tails": 4, "silver": 4, "amy": 4, "cream": 9}
var stage := preload("res://scripts/prototype/portrait_stage.gd").new(1024)
var camera := stage.camera

func _initialize() -> void:
 run.call_deferred()

func setup() -> void:
 stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 root.add_child(stage)

# A portrait fills hundreds of pixels. Render the original rig once and keep
# the smaller play-camera meshes out of the portrait sheet whenever possible.
func portrait_model(id: String) -> Node3D:
 var path := Assets.MOTION_PATH % id
 var original := path
 if id in ["metal_sonic", "eggman"]:
  var guest := "metal.glb" if id == "metal_sonic" else "eggmobile.glb"
  var directory := OS.get_environment("EGGMOBILE_ART")
  if directory.is_empty(): directory = "res://test-results/team-eggman-source-review"
  original = directory.path_join(guest)
  path = "res://assets/models/guests/" + guest
 elif id == "big":
  original = "res://experiments/visual_lab/local/runtime/big_fitted.glb"
 elif Assets.PREFIX.has(id):
  original = RIGS.path_join(id).path_join(id.capitalize() + " Runners - original animations.glb")
 if FileAccess.file_exists(original):
  path = original
 else:
  push_warning("Missing %s. Using %s for this portrait." % [original, path])
 var document := GLTFDocument.new()
 var state := Assets.read_state(path, document, false)
 if state == null: return null
 print("PORTRAIT MODEL ", id, " ", path)
 return document.generate_scene(state, 60.0, false, false)

func pose_actor(id: String) -> Node3D:
 if id == "chaos":
  var water := Chaos.new()
  stage.add_child(water)
  water.configure(1, 0.68, 0.65)
  water.sample(0, 0.0)
  water.rotation_degrees.y = 6.5
  return water
 var actor := portrait_model(id)
 if not actor: return null
 stage.add_child(actor)
 var player := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
 player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var clip: String = {"eggman": "egm_idle_loop", "sage": "Hover", "marine": "Idle", "emerl": "Battle Idle"}.get(id, "")
 if Assets.PREFIX.has(id):
  clip = Assets.PREFIX[id] + "_landing"
 Assets.start_clip(actor, player, clip)
 var time := minf(player.current_animation_length * 0.25, 0.39)
 if Assets.PREFIX.has(id):
  time = player.current_animation_length * float(PHASE.get(id, 0.58))
 player.seek(0 if id == "eggman" else time, true)
 actor.rotation_degrees.y = YAW.get(id, 0)
 var rig := actor.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
 if id == "eggman":
  # Level the idle bank and face the cockpit toward the viewer.
  var left := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Booster_L")).origin)
  var right := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Booster_R")).origin)
  var nose := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Body")).origin) - (left + right) * 0.5
  actor.rotation.y = -atan2(nose.x, nose.z)
  var across := actor.basis * (left - right)
  actor.rotate_z(-atan(across.y / across.x))
 turn(rig, "Head", Vector3.RIGHT, PITCH.get(id, -8))
 if id == "cream":
  turn(rig, "Ear1_L", Vector3.BACK, -18)
  turn(rig, "Ear1_R", Vector3.BACK, 3)
 if id == "charmy":
  turn(rig, "Antenna_L", Vector3.RIGHT, -35)
 return actor

func turn(rig: Skeleton3D, name: String, axis: Vector3, degrees: float) -> void:
 var bone := rig.find_bone(name)
 var pose := rig.get_bone_global_pose(bone)
 var local_axis := (rig.global_basis.inverse() * axis).normalized()
 pose.basis = Basis(local_axis, deg_to_rad(degrees)) * pose.basis
 rig.set_bone_global_pose(bone, pose)

func capture() -> Image:
 for i in 2: await process_frame
 await RenderingServer.frame_post_draw
 return stage.get_texture().get_image()

func render_body(id: String) -> Image:
 if id == "eggman": return await render(Vector3(0, 0.3, 0), 3.8, 22.0)
 return await render(Vector3(0, 0.65, 0), 3.5, 6.0)

# Frame the entire silhouette, then resample at full resolution for a crisp outline.
func render(center: Vector3, extent: float, tilt: float, whiskers_only := false) -> Image:
 camera.size = extent
 camera.position = center + Vector3.BACK.rotated(Vector3.RIGHT, deg_to_rad(-tilt)) * 6.0
 camera.look_at(center)
 var initial := await capture()
 var rect := initial.get_used_rect()
 if not rect.has_area(): return null
 var unit := extent / stage.size.x
 var offset := Vector2(rect.get_center() - stage.size / 2) * unit
 camera.position += camera.global_basis.x * offset.x - camera.global_basis.y * offset.y
 camera.size = maxf(rect.size.x, rect.size.y) * unit * 1.12
 var frame := await capture()
 var bounds := frame.get_used_rect()
 if whiskers_only:
  # Big's rear tufts share his head mesh. Limit depth only below the ears,
  # so the whiskers form the lower silhouette while both ear tips stay intact.
  var far := camera.far
  camera.far = 6.06
  var front := await capture()
  camera.far = far
  var lower := Rect2i(bounds.position, bounds.size)
  lower.position.y += bounds.size.y * 2 / 3
  lower.end = bounds.end
  frame.blit_rect(front, lower, lower.position)
  bounds = frame.get_used_rect()
 return frame.get_region(bounds) if bounds.has_area() else null

func custom_face(id: String, actor: Node3D, body: Image) -> Image:
 if id == "chaos":
  # Include the trailing fins as well as the crest in the HUD silhouette.
  var water := actor as Chaos
  var pose := Chaos.Pose.new()
  pose.build(0, 0, 0, 0, 0, 0)
  pose.skin = Chaos.Surface.new()
  pose.glide = .68
  pose.phase = 1.2
  pose._crown()
  water.shell.mesh = pose.skin.bake()
  for bubble in water.bubbles: bubble.hide()
  return await render(water.focus, 2.0, 6.0)
 if id == "sage":
  return body.get_region(Rect2i(0, 0, body.get_width(), body.get_height() * 0.321))
 # Separate the rigid head and its attachments from any fingers or shoulders.
 var rig := actor.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
 var index := rig.find_bone("Head")
 var pose := rig.get_bone_global_pose(index)
 # Aim the profile icon straight ahead independently of the menu stance.
 if id == "emerl":
  pose.basis = Basis(Vector3.RIGHT, deg_to_rad(-8))
 elif id in ["big", "knuckles"]:
  actor.rotation = Vector3.ZERO
  pose.basis = Basis(Vector3.BACK, Vector3.DOWN, Vector3.RIGHT)
  if id == "knuckles": pose.basis = Basis(Vector3.RIGHT, deg_to_rad(4)) * pose.basis
 var center := rig.to_global(pose.origin) + Vector3.UP * 4.0
 pose.origin = rig.to_local(center)
 rig.set_bone_global_pose(index, pose)
 if id == "knuckles":
  # Foreshorten the seven locks in the icon, keeping the side and rear rows distinct.
  fit_attachment(rig, "Hair_C", Vector3.RIGHT, -4, Vector3(1, 1, .76))
  for side: String in ["L", "R"]:
   var sign_x := 1.0 if side == "L" else -1.0
   fit_attachment(rig, "Hair_F_" + side, Vector3.BACK, sign_x * 3, Vector3(1, 1, .65))
   fit_attachment(rig, "Hair_S_" + side, Vector3.BACK, sign_x * 15, Vector3(1, 1, .65))
   fit_attachment(rig, "Hair_B_" + side, Vector3.BACK, sign_x * -3, Vector3(1, 1, .69))
 elif id == "big":
  fit_attachment(rig, "Ear_L", Vector3.BACK, -4, Vector3.ONE * .84)
  fit_attachment(rig, "Ear_R", Vector3.BACK, 4, Vector3.ONE * .84)
 for mesh in actor.find_children("*", "MeshInstance3D", true, false):
  mesh.extra_cull_margin = 8.0
 return await render(center, 1.8, 14.0 if id == "eggman" else 8.0, id == "big")

func fit_attachment(rig: Skeleton3D, bone: String, axis: Vector3, angle: float, size: Vector3) -> void:
 turn(rig, bone, axis, angle)
 var index := rig.find_bone(bone)
 var pose := rig.get_bone_global_pose(index)
 pose.basis = pose.basis.scaled(size)
 rig.set_bone_global_pose(index, pose)

func load_faces(source: String) -> Dictionary:
 var texture := Image.load_from_file(source.path_join("Texture2D/ui_result_Atlas.png"))
 if not texture: return {}
 var metadata := FileAccess.get_file_as_string(source.path_join("PrefabInstance/ui_result_Atlas.prefab"))
 var pattern := RegEx.create_from_string(r"name: ui_tex_player_set_(\d+)_\w+\s+x: (\d+)\s+y: (\d+)\s+width: (\d+)\s+height: (\d+)")
 var icons := {}
 for item: RegExMatch in pattern.search_all(metadata):
  var id: Variant = NATIVE_FACES.find_key(item.get_string(1).to_int())
  if not id: continue
  var area := Rect2i(item.get_string(2).to_int(), item.get_string(3).to_int(), item.get_string(4).to_int(), item.get_string(5).to_int())
  icons[id] = texture.get_region(area)
 return icons

func tile(art: Image, size: int, edge: int, ink: int) -> Image:
 art = art.get_region(art.get_used_rect())
 art.convert(Image.FORMAT_RGBA8)
 art.fix_alpha_edges()
 var ratio := float(edge) / maxi(art.get_width(), art.get_height())
 art.resize(roundi(art.get_width() * ratio), roundi(art.get_height() * ratio), Image.INTERPOLATE_LANCZOS)
 var cell := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
 var region := Rect2i(Vector2i.ZERO, art.get_size())
 var offset := (cell.get_size() - art.get_size()) / 2
 if ink > 0:
  var shadow := Image.create_empty(art.get_width(), art.get_height(), false, Image.FORMAT_RGBA8)
  shadow.fill(Color("070e21"))
  var pixels := shadow.get_data()
  var source := art.get_data()
  for i in range(3, source.size(), 4):
   pixels[i] = source[i]
  shadow.set_data(art.get_width(), art.get_height(), false, Image.FORMAT_RGBA8, pixels)
  for i in 16:
   var delta := Vector2i((Vector2.RIGHT.rotated(TAU * i / 16) * ink).round())
   cell.blend_rect(shadow, region, offset + delta)
 cell.blend_rect(art, region, offset)
 cell.fix_alpha_edges()
 return cell

func run() -> void:
 if DisplayServer.get_name() == "headless":
  push_error("Use a graphical Godot run to bake runner portraits.")
  quit(1)
  return
 var args := OS.get_cmdline_user_args()
 var icons := load_faces(args[0] if not args.is_empty() and args[0] != "--preview" else SOURCE)
 if icons.size() != NATIVE_FACES.size():
  push_error("Pass the local RunnersDecomp/Assets folder after --.")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(OUT)
 setup()
 var grid := Vector2i(Art.TEAM_COUNT, 3)
 var lineup := Image.create_empty(grid.x * 384, grid.y * 384, false, Image.FORMAT_RGBA8)
 var faces := Image.create_empty(grid.x * 96, grid.y * 96, false, Image.FORMAT_RGBA8)
 var index := 0
 for id: String in CharacterSpecials.CHARACTERS:
  var actor := pose_actor(id)
  if not actor:
   push_error("Could not load the portrait model for " + id)
   stage.free()
   quit(1)
   return
  var body := await render_body(id)
  var head: Image = icons.get(id)
  if body and not head: head = await custom_face(id, actor, body)
  if not body or not head or not head.get_used_rect().has_area():
   push_error("Could not frame " + id)
   stage.free()
   quit(1)
   return
  var pos := Vector2i(index % grid.x, index / grid.x)
  var portrait := tile(body, 384, 352, 4)
  lineup.blit_rect(portrait, Rect2i(Vector2i.ZERO, portrait.get_size()), pos * 384)
  var width: int = ICON_EDGES.get(id, 72)
  var face := tile(head, 96, width, 0 if icons.has(id) else 2)
  faces.blit_rect(face, Rect2i(Vector2i.ZERO, face.get_size()), pos * 96)
  print("PORTRAIT ", id, " ", body.get_size(), " ", head.get_size())
  actor.free()
  index += 1
 stage.free()
 var output := OUT if "--preview" in args else SHEETS
 var ok := lineup.save_png(output.path_join("lineup.png")) == OK and faces.save_png(output.path_join("faces.png")) == OK
 lineup.resize(grid.x * 204, grid.y * 204, Image.INTERPOLATE_LANCZOS)
 var review := Image.create_empty(lineup.get_width(), lineup.get_height(), false, Image.FORMAT_RGBA8)
 review.fill(Color("206bd8"))
 review.blend_rect(lineup, Rect2i(Vector2i.ZERO, lineup.get_size()), Vector2i.ZERO)
 review.save_png(OUT.path_join("lineup-review.png"))
 quit(0 if ok else 1)
