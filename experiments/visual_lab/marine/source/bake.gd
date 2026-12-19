extends SceneTree
## Offline authoring only. Emit the same single skinned body + motion library
## used by the other Visual Labs. The striped tail has continuous skin weights.
const Study = preload("res://experiments/visual_lab/marine/source/motion.gd")
const OUTPUT := "res://assets/models/marine/motion.glb"
const UNIT := .1
const FPS := 30
var model := Study.new()
var joints: Array[Node] = []
var rig := Node3D.new()
var skeleton := Skeleton3D.new()
var atlas := Image.create_empty(128,128,false,Image.FORMAT_RGB8)
var palette: Array[Color] = []

# The gameplay palette shares the runners' ivory gloves and darker soles.
# Keep the studio master and the animation library independent of this pass.
func _field_paint(color: Color, part: String) -> Color:
 match color.to_html(false):
  "92cf20": return Color("58a534")
  "599f19": return Color("287046")
  "fc8c17": return Color("e57619")
  "743b25": return Color("5b2a1b")
  "ffdb88": return Color("ebbe6f") if part == "Head" else Color("e7e5df")
  "322d40": return Color("292b44")
 return color

func _initialize() -> void:
 _bake.call_deferred()

func _bake() -> void:
 var output := OUTPUT
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--field-source="):
   output = arg.trim_prefix("--field-source=")
   model.field = true
 var source := Node3D.new()
 root.add_child(source)
 model.build(source)
 joints = source.find_children("*","Node3D",true,false)
 rig.name = "Marine"
 skeleton.name = "Skeleton3D"
 root.add_child(rig)
 rig.add_child(skeleton)
 var body := MeshInstance3D.new()
 body.name = "Body"
 skeleton.add_child(body)
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for part: Node3D in joints:
  var id := skeleton.add_bone(part.name)
  skeleton.set_bone_parent(id,joints.find(part.get_parent()))
  var bind := part.transform
  bind.origin *= UNIT
  skeleton.set_bone_rest(id,bind)
  if not part is MeshInstance3D: continue
  # The helm and spyglass only appear in the two studio scenes. Keep their
  # transforms in the skeleton so the clip library and bone IDs stay identical.
  if model.field and part in [model.wheel, model.scope]: continue
  var arrays: Array = part.mesh.surface_get_arrays(0)
  for k in arrays[Mesh.ARRAY_INDEX]:
   var n: Vector3 = part.global_basis*arrays[Mesh.ARRAY_NORMAL][k]
   var c: Color = arrays[Mesh.ARRAY_COLOR][k]
   if model.field: c = _field_paint(c, part.name)
   if not palette.has(c):
    var cell := palette.size()
    palette.append(c)
    atlas.fill_rect(Rect2i(Vector2i(cell%8,cell/8)*16,Vector2i(16,16)),c)
   var tile := palette.find(c)
   surface.set_uv((Vector2(tile%8,tile/8)+Vector2(.5,.5))/8.0)
   surface.set_normal(n.normalized())
   var index := id
   var weight := 0.0
   if part == model.tail[0]:
    var local: Vector3 = arrays[Mesh.ARRAY_VERTEX][k]
    var u := clampf(-local.z/Study.SECTION,0,Study.STRIPES-1)
    var a := mini(floori(u),Study.STRIPES-2)
    index += a
    weight = u-a
   surface.set_bones(PackedInt32Array([index,index+1 if weight>0 else 0,0,0]))
   surface.set_weights(PackedFloat32Array([1.0-weight,weight,0,0]))
   surface.add_vertex((part.global_transform*arrays[Mesh.ARRAY_VERTEX][k])*UNIT)
 surface.index()
 var mat := StandardMaterial3D.new()
 mat.resource_name = "Marine"
 mat.albedo_texture = ImageTexture.create_from_image(atlas)
 mat.roughness = .94 if model.field else .86
 surface.set_material(mat)
 body.mesh = surface.commit()
 skeleton.reset_bone_poses()
 body.skin = skeleton.create_skin_from_rest_transforms()
 var player := AnimationPlayer.new()
 rig.add_child(player)
 var library := AnimationLibrary.new()
 for clip: String in Study.CLIPS:
  library.add_animation(clip,_animation(clip))
 player.add_animation_library("",library)
 var doc := GLTFDocument.new()
 var state := GLTFState.new()
 var err := doc.append_from_scene(rig,state)
 if err == OK: err = doc.write_to_filesystem(state,output)
 print("MARINE_BAKE | bones=",joints.size()," | triangles=",body.mesh.get_faces().size()/3,
     " | clips=",library.get_animation_list()," | ",error_string(err))
 quit(err)

func _animation(clip: String) -> Animation:
 var anim := Animation.new()
 anim.length = Study.CLIPS[clip]
 anim.loop_mode = Animation.LOOP_LINEAR
 var fps := 60 if anim.length <= 1.0 else FPS
 var frames := roundi(anim.length*fps)
 var tracks := []
 for part: Node3D in joints:
  var path := NodePath("Skeleton3D:"+part.name)
  var bone_tracks := []
  for type in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D,Animation.TYPE_SCALE_3D]:
   if type == Animation.TYPE_POSITION_3D and not part in [model.hips,model.wheel,model.scope]: continue
   if type == Animation.TYPE_SCALE_3D and part.get_parent() != model.head and not part in [model.wheel,model.scope]: continue
   var track := anim.add_track(type)
   anim.track_set_path(track,path)
   if type == Animation.TYPE_SCALE_3D:
    anim.track_set_interpolation_type(track,Animation.INTERPOLATION_NEAREST)
   bone_tracks.append(track)
  tracks.append(bone_tracks)
 for frame in frames+1:
  model.sample(clip,float(frame)/frames)
  var seconds := anim.length * frame / frames
  for i in joints.size():
   var part: Node3D = joints[i]
   var indices: Array = tracks[i]
   anim.rotation_track_insert_key(indices[0],seconds,part.quaternion)
   if indices.size() > 1:
    if part in [model.hips,model.wheel,model.scope]:
     anim.position_track_insert_key(indices[1],seconds,part.position*UNIT)
    if part != model.hips:
     anim.scale_track_insert_key(indices[-1],seconds,part.scale)
 return anim
