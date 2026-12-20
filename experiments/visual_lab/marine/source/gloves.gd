extends RefCounted
## The packed Cream portrait retains the full-resolution mesh, bind poses and
## relaxed grip. Import only the gloves and cuffs into Marine's offline bake.
const SOURCE = preload("res://assets/ui/runners/idle/cream.res")
const Atlas = preload("res://experiments/visual_lab/paint_atlas.gd")
const DIGITS := ["Index","Middle","Ring","Pinky","Thumb"]
# The palm offset, finger chains and handheld props share this fit.
const FIT := .86
const SCALE := 9.2 * FIT # Cream's metres to Marine's studio units.
const GLOVE := Rect2i(192,96,64,132)
const CUFF := Rect2i(52,204,96,52)
const GLOVE_AT := Vector2i(0,184)
const CUFF_AT := Vector2i(144,184)
# The two hands in Cream's idle curl differently. Close the middle fingers
# farther than the pinky, and let the thumb wrap behind the handle.
const HELM_GRIP := [[1.2,1.2,1.1,.9,.65],[1.1,1.1,.98,.78,.62]]

var actor := SOURCE.instantiate()
var source: Skeleton3D = actor.find_children("*","Skeleton3D",true,false)[0]
var targets := {}
var hands: Array[Node3D] = []
var cuffs: Array[Node3D] = []
var origins: Array[Vector3] = []
var axes: Array[Basis] = []
var fingers := [[],[]]
var curls := [[],[]]

func attach(arm: Node3D, wrist: float, side: int, suffix: String) -> Node3D:
 var hand := Node3D.new()
 hand.name = "Hand_"+suffix
 arm.add_child(hand)
 hand.position = Vector3.DOWN*wrist
 var i := hands.size()
 hands.append(hand)
 var id := source.find_bone(hand.name)
 targets[id] = hand
 var cuff := Node3D.new()
 cuff.name = "Wrist_"+suffix
 arm.add_child(cuff)
 cuff.position = hand.position
 cuffs.append(cuff)
 targets[source.find_bone(cuff.name)] = cuff
 # Turn the outstretched bind pose down the forearm, thumbs toward +Z.
 var axis := Basis(Vector3.BACK,-side*PI*.5)
 axes.append(axis)
 origins.append(source.get_bone_global_rest(id).origin)
 for digit: String in DIGITS:
  var parent := hand
  for segment in [1,2]:
   var label := digit+str(segment)+"_"+suffix
   var bone := source.find_bone(label)
   var local := source.get_bone_rest(bone)
   var frame := axis*source.get_bone_global_rest(source.get_bone_parent(bone)).basis
   var joint := Node3D.new()
   joint.name = label
   parent.add_child(joint)
   joint.position = frame*local.origin*SCALE
   targets[bone] = joint
   fingers[i].append(joint)
   var curl := frame*source.get_bone_pose(bone).basis*local.basis.inverse()*frame.inverse()
   curls[i].append(curl.get_rotation_quaternion())
   parent = joint
 return hand

func pose(i: int, grip: float, extended := 0, bends := []) -> void:
 # Share the twist around the forearm, leaving wrist flex to the hand.
 # Otherwise the two influences wind the cuff through the sleeve.
 var q := hands[i].quaternion
 var twist := Quaternion(0,q.y,0,q.w)
 cuffs[i].quaternion = twist.normalized() if twist.length_squared()>.00001 else Quaternion.IDENTITY
 for j in fingers[i].size():
  var bend: float = bends[j/2] if not bends.is_empty() else (0.0 if j<2*extended else grip)
  var joint: Node3D = fingers[i][j]
  joint.quaternion = Quaternion.IDENTITY.slerp(curls[i][j],bend)

func append(surface: SurfaceTool, joints: Array[Node], atlas: Image, unit: float) -> void:
 var mesh: MeshInstance3D = actor.find_children("*","MeshInstance3D",true,false)[0]
 var paint: Image = mesh.get_active_material(0).albedo_texture.get_image()
 if paint.is_compressed(): paint.decompress()
 paint.convert(atlas.get_format())
 # Fit the long glove island across the unused bottom of the painted atlas.
 var glove := paint.get_region(GLOVE)
 glove.rotate_90(CLOCKWISE)
 atlas.blit_rect(glove,Rect2i(Vector2i.ZERO,glove.get_size()),GLOVE_AT)
 atlas.blit_rect(paint,CUFF,CUFF_AT)
 # The inset buttons close the cuffs on a separate metal surface in Cream.
 atlas.fill_rect(Rect2i(244,244,12,12),Color("ffb735"))
 var remap := PackedInt32Array()
 for bind in mesh.skin.get_bind_count():
  var bone := mesh.skin.get_bind_bone(bind)
  if bone<0: bone = source.find_bone(mesh.skin.get_bind_name(bind))
  remap.append(joints.find(targets[bone]) if targets.has(bone) else -1)
 _surface(surface,mesh.mesh.surface_get_arrays(0),remap,unit,paint.get_size(),false)
 _surface(surface,mesh.mesh.surface_get_arrays(1),remap,unit,paint.get_size(),true)
 actor.free()

func _surface(surface: SurfaceTool, data: Array, remap: PackedInt32Array,
    unit: float, size: Vector2i, button: bool) -> void:
 for k in data[Mesh.ARRAY_INDEX]:
  # Both islands are disconnected from the sleeve and fully hand-weighted.
  if remap[data[Mesh.ARRAY_BONES][4*k]]<0: continue
  var vertex: Vector3 = data[Mesh.ARRAY_VERTEX][k]
  var i := 1 if vertex.x>0 else 0
  var bones := PackedInt32Array([0,0,0,0])
  var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS].slice(4*k,4*k+4)
  for slot in 4:
   if weights[slot]<=0: continue
   bones[slot] = remap[data[Mesh.ARRAY_BONES][4*k+slot]]
   assert(bones[slot]>=0,"Unexpected Cream glove influence")
  var uv: Vector2 = data[Mesh.ARRAY_TEX_UV][k]
  var px := uv.posmod(1.0)*Vector2(size)
  if button:
   px = Vector2(250,250)
  elif GLOVE.has_point(Vector2i(px)):
   px = Vector2(GLOVE_AT)+Vector2(GLOVE.end.y-px.y,px.x-GLOVE.position.x)
  else:
   assert(CUFF.has_point(Vector2i(px)),"Missing Cream cuff UV")
   px += Vector2(CUFF_AT-CUFF.position)
  surface.set_uv(px/Atlas.SIZE)
  surface.set_normal(axes[i]*data[Mesh.ARRAY_NORMAL][k])
  surface.set_bones(bones)
  surface.set_weights(weights)
  surface.add_vertex((hands[i].global_position+axes[i]*(vertex-origins[i])*SCALE)*unit)
