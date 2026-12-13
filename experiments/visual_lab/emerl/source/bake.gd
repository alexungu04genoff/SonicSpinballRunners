extends SceneTree
## Offline authoring only. Emit the same single skinned body + motion library
## used by the other Visual Labs. Each rigid panel has one full-weight bone.
const Study = preload("res://experiments/visual_lab/emerl/source/speed_motion.gd")
const OUTPUT := "res://assets/models/emerl/motion.glb"
const UNIT := .1
const FPS := 30
var model := Study.new()
var joints: Array[Node] = []
var rig := Node3D.new()
var skeleton := Skeleton3D.new()
var atlas := Image.create_empty(128,128,false,Image.FORMAT_RGB8)
var palette: Array[Color] = []

func _initialize() -> void:
 _bake.call_deferred()

func _bake() -> void:
 var source := Node3D.new()
 root.add_child(source)
 model.build(source)
 joints = source.find_children("*","MeshInstance3D",true,false)
 rig.name = "Emerl"
 skeleton.name = "Skeleton3D"
 root.add_child(rig)
 rig.add_child(skeleton)
 var body := MeshInstance3D.new()
 body.name = "Body"
 skeleton.add_child(body)
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for part: MeshInstance3D in joints:
  var id := skeleton.add_bone(part.name)
  skeleton.set_bone_parent(id,joints.find(part.get_parent()))
  var bind := part.transform
  bind.origin *= UNIT
  skeleton.set_bone_rest(id,bind)
  var arrays := part.mesh.surface_get_arrays(0)
  for k in arrays[Mesh.ARRAY_INDEX]:
   var n: Vector3 = part.global_basis*arrays[Mesh.ARRAY_NORMAL][k]
   var c: Color = arrays[Mesh.ARRAY_COLOR][k]
   if not palette.has(c):
    var cell := palette.size()
    palette.append(c)
    var corner := Vector2i(cell%4,cell/4)*32
    atlas.fill_rect(Rect2i(corner,Vector2i(32,32)),c)
    if c == Study.GLASS:
     _paint_lens(corner)
   var tile := palette.find(c)
   var uv := Vector2(.5,.5)
   if c == Study.GLASS:
    var v: Vector3 = arrays[Mesh.ARRAY_VERTEX][k]
    var center := Vector2(0,.35) if absf(v.x) < .33 else Vector2(.91*signf(v.x),-.46)
    uv += (Vector2(v.x,v.y)-center)*Vector2(.635,-.685)
   surface.set_uv((Vector2(tile%4,tile/4)+uv)*.25)
   surface.set_normal(n.normalized())
   surface.set_bones(PackedInt32Array([id,0,0,0]))
   surface.set_weights(PackedFloat32Array([1,0,0,0]))
   surface.add_vertex((part.global_transform*arrays[Mesh.ARRAY_VERTEX][k])*UNIT)
 surface.index()
 var mat := StandardMaterial3D.new()
 mat.resource_name = "Emerl enamel"
 mat.albedo_texture = ImageTexture.create_from_image(atlas)
 mat.roughness = .86
 surface.set_material(mat)
 body.mesh = surface.commit()
 skeleton.reset_bone_poses()
 body.skin = skeleton.create_skin_from_rest_transforms()
 model.read_trick("Tails","tails","tl_jump_trick",35)
 model.read_trick("Knuckles","knuckles","kn_jump_trick_02",65)
 model.read_trick("Sonic","sonic","sn_jump_trick_03",43)
 var player := AnimationPlayer.new()
 rig.add_child(player)
 var library := AnimationLibrary.new()
 for clip: String in Study.CLIPS.keys()+Study.SPEED.keys():
  library.add_animation(clip,_animation(clip))
 player.add_animation_library("",library)
 var doc := GLTFDocument.new()
 var state := GLTFState.new()
 var err := doc.append_from_scene(rig,state)
 if err == OK: err = doc.write_to_filesystem(state,OUTPUT)
 print("EMERL_BAKE | bones=",joints.size()," | triangles=",body.mesh.get_faces().size()/3,
     " | clips=",library.get_animation_list()," | ",error_string(err))
 quit(err)

func _paint_lens(corner: Vector2i) -> void:
 for y in 32:
  for x in 32:
   var p := Vector2(x,y)/32.0
   var c := Color("8bebff").lerp(Color("2084ed"),smoothstep(.19,.89,p.y))
   var spot := (p-Vector2(.412,.36)).rotated(.35)*Vector2(1,1.3)
   var shine := 1.0-smoothstep(.116,.16,spot.length())
   atlas.set_pixelv(corner+Vector2i(x,y),c.lerp(Color("dcf7ff"),shine))

func _animation(clip: String) -> Animation:
 var anim := Animation.new()
 anim.length = Study.CLIPS.get(clip,Study.SPEED.get(clip))
 anim.loop_mode = Animation.LOOP_LINEAR
 var fps := 120 if clip in ["Run","Boost Run","Target Boost"] else (60 if Study.SPEED.has(clip) else FPS)
 var frames := roundi(anim.length*fps)
 var tracks := []
 for part: Node3D in joints:
  var path := NodePath("Skeleton3D:"+part.name)
  var bone_tracks := []
  for type in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D,Animation.TYPE_SCALE_3D]:
   if type != Animation.TYPE_ROTATION_3D and part != model.hips and not part in model.shutters: continue
   var track := anim.add_track(type)
   anim.track_set_path(track,path)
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
    anim.position_track_insert_key(indices[1],seconds,part.position*UNIT)
    anim.scale_track_insert_key(indices[2],seconds,part.scale)
 return anim
