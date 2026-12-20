extends Node3D
## A small, collisionless fishing diorama. Use the runner's existing rig in its
## rest pose and aim limbs in model space so the boots and gloves stay attached.
const Assets = preload("res://experiments/visual_lab/runners_sonic_assets.gd")
var _rig: Skeleton3D
var _to_rig := Transform3D.IDENTITY
var _head: int
var _chest: int
var _neck_rest: Basis
var _chest_rest: Basis
var _rod: Node3D
var _line: Node3D
var _frog: MeshInstance3D
var _breath: int
var _blink: int
var _time := 0.0
var _paint := {}

func setup(as_frog: bool) -> void:
 process_mode = Node.PROCESS_MODE_PAUSABLE
 if as_frog:
  _build_frog()
  return
 var model := Assets.animated_scene("big")
 if model == null: return
 add_child(model)
 # In the sitting pose the lowest boot is 0.11 model units above the origin.
 model.position.y -= 0.11
 _rig = model.find_child("Skeleton3D", true, false)
 # A streamed visitor can be posed before it enters the scene tree.
 var part: Node3D = _rig
 while part != self:
  _to_rig = _to_rig * part.transform.affine_inverse()
  part = part.get_parent()
 _rig.reset_bone_poses()
 for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
  for i in mesh.mesh.get_surface_count():
   var mat := mesh.mesh.surface_get_material(i) as StandardMaterial3D
   if not mat: continue
   mat = mat.duplicate()
   mesh.set_surface_override_material(i, mat)
   mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
   mat.cull_mode = BaseMaterial3D.CULL_DISABLED
   mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 for side in ["L", "R"]:
  var sign_x := 1.0 if side == "L" else -1.0
  _turn("Ear_" + side, Vector3.BACK, sign_x * 0.43)
  _aim("Thigh_" + side, "Calf_" + side, Vector3(0.28 * sign_x, 0.12, 1))
  _aim("Calf_" + side, "Foot_" + side, Vector3(0.22 * sign_x, -0.65, 1))
  _aim("Foot_" + side, "Toe_" + side, Vector3(0.24 * sign_x, 0.5, 1))
 _turn("Head", Vector3.UP, 0.32)
 _turn("Head", Vector3.RIGHT, -0.34)
 _turn("Tail", Vector3.UP, 0.82)
 _head = _rig.find_bone("Head")
 _chest = _rig.find_bone("Spine1")
 _neck_rest = _rig.get_bone_global_pose(_head).basis
 _chest_rest = _rig.get_bone_global_pose(_chest).basis
 _build_rod()

func _turn(bone: String, axis: Vector3, angle: float) -> void:
 var index := _rig.find_bone(bone)
 var pose := _rig.get_bone_global_pose(index)
 pose.basis = Basis(axis, angle) * pose.basis
 _rig.set_bone_global_pose(index, pose)

func _aim(bone: String, child: String, direction: Vector3) -> void:
 var index := _rig.find_bone(bone)
 var pose := _rig.get_bone_global_pose(index)
 var original := _rig.get_bone_global_pose(_rig.find_bone(child)).origin - pose.origin
 pose.basis = Basis(Quaternion(original.normalized(), direction.normalized())) * pose.basis
 _rig.set_bone_global_pose(index, pose)

func _grip(side: String, sign_x: float, handle: Transform3D) -> void:
 # Solve in skeleton space. The fingers and reel share the rod's frame
 # even as the chest breathes and the tip rocks independently.
 var upper := "UpperArm_" + side
 var fore := "ForeArm_" + side
 var hand := "Hand_" + side
 for bone: String in [upper, fore, hand]:
  _rig.reset_bone_pose(_rig.find_bone(bone))
 var shoulder := _rig.get_bone_global_pose(_rig.find_bone(upper)).origin
 var elbow := _rig.get_bone_global_pose(_rig.find_bone(fore)).origin
 var wrist := _rig.get_bone_global_pose(_rig.find_bone(hand)).origin
 var a := shoulder.distance_to(elbow)
 var b := elbow.distance_to(wrist)
 var target := handle * Vector3(sign_x * .302, .054, -.114)
 var axis := shoulder.direction_to(target)
 var d := shoulder.distance_to(target)
 var reach := (a*a - b*b + d*d) / (2.0*d)
 var pole := Vector3(sign_x, -.75, -.25).slide(axis).normalized()
 var bend := shoulder + axis * reach + pole * sqrt(maxf(0.0, a*a - reach*reach))
 _aim(upper, fore, bend - shoulder)
 _aim(fore, hand, target - bend)
 var index := _rig.find_bone(hand)
 var palm := _rig.get_bone_global_pose(index)
 palm.basis = handle.basis * Basis(Vector3.UP, -sign_x * PI * .5) * _rig.get_bone_global_rest(index).basis
 _rig.set_bone_global_pose(index, palm)
 for digit: String in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
  var first := digit + "1_" + side
  var second := digit + "2_" + side
  _rig.reset_bone_pose(_rig.find_bone(first))
  _rig.reset_bone_pose(_rig.find_bone(second))
  var thumb := digit == "Thumb"
  var direction := Vector3(-.25 * sign_x, -.94, .36) if thumb else Vector3(0, -1, .34)
  _aim(first, second, handle.basis * direction)
  _turn(second, handle.basis.x, -.92 if thumb else 1.24)

func _build_rod() -> void:
 _rod = Node3D.new()
 _rod.name = "FishingRod"
 add_child(_rod)
 _rod.position.z = 0.615
 _pole(_rod, -0.68, 0.51, 0.05, 0.05, "642f28")
 _pole(_rod, -0.69, -0.61, 0.065, 0.065, "ffc855")
 _pole(_rod, 0.51, 2.00, 0.041, 0.014, "f39533")
 _pole(_rod, 0.46, 0.55, 0.055, 0.055, "ffd857")
 _pole(_rod, 1.24, 1.31, 0.035, 0.035, "933036")
 _pole(_rod, 1.94, 2.01, 0.026, 0.026, "933036")
 _oval(_rod, Vector3(0.03, -0.10, 0), Vector3(0.118, 0.118, 0.072), "31355d")
 _oval(_rod, Vector3(0.03, -0.10, 0.066), Vector3(0.08, 0.08, 0.026), "ffd857")
 _line = Node3D.new()
 _line.name = "Line"
 _rod.add_child(_line)
 _line.position.x = 2.0
 _pole(_line, 0, 1.19, 0.009, 0.009, "eef5ff")
 _oval(_line, Vector3(1.19, 0, 0), Vector3(0.122, 0.096, 0.096), "f12d26")
 _pole(_line, 1.17, 1.22, 0.108, 0.108, "fff6da")
 _pose()

func _build_frog() -> void:
 var gltf := GLTFDocument.new()
 var state := Assets.read_state("res://assets/models/froggy/fishing.glb", gltf)
 if state == null: return
 var model := gltf.generate_scene(state) as Node3D
 add_child(model)
 model.rotation.y = -0.22
 _frog = model if model is MeshInstance3D else model.find_child("Froggy", true, false) as MeshInstance3D
 _breath = _frog.find_blend_shape_by_name("Breathe")
 _blink = _frog.find_blend_shape_by_name("Blink")
 _pose()

func _process(delta: float) -> void:
 _time += delta
 _pose()

func _pose() -> void:
 var breath := sin(_time * 1.58)
 if _frog:
  # Only the throat and eyelids move. All four feet stay planted.
  _frog.set_blend_shape_value(_breath, (1.0 + breath) * 0.5)
  _frog.set_blend_shape_value(_blink, 1.0 - smoothstep(0.018, 0.106, absf(fmod(_time, 4.7) - 3.2)))
 elif _rig:
  var chest := _rig.get_bone_global_pose(_chest)
  chest.basis = Basis(Vector3.RIGHT, breath * 0.018) * _chest_rest
  _rig.set_bone_global_pose(_chest, chest)
  var head := _rig.get_bone_global_pose(_head)
  head.basis = Basis(Vector3.RIGHT, breath * 0.035) * _neck_rest
  _rig.set_bone_global_pose(_head, head)
  _rod.position.y = 0.58 - breath * 0.011
  _rod.rotation.z = 0.41 + 0.024 * sin(_time * 1.58 - 0.5)
  var handle := _to_rig * _rod.transform
  _grip("L", 1.0, handle)
  _grip("R", -1.0, handle)
  _line.rotation.z = -PI * 0.5 - _rod.rotation.z + sin(_time * 2.1) * 0.045

func _oval(parent: Node3D, at: Vector3, radii: Vector3, tint: String) -> MeshInstance3D:
 var mesh := SphereMesh.new()
 mesh.radial_segments = 12
 mesh.rings = 6
 var node := _part(parent, mesh, tint)
 node.position = at
 node.scale = radii * 2
 return node

func _pole(parent: Node3D, start: float, end: float, base: float, tip: float, tint: String) -> void:
 var mesh := CylinderMesh.new()
 mesh.radial_segments = 8
 mesh.rings = 1
 mesh.bottom_radius = base
 mesh.top_radius = tip
 mesh.height = end - start
 var node := _part(parent, mesh, tint)
 node.rotation.z = -PI / 2
 node.position.x = (start + end) / 2

func _part(parent: Node3D, mesh: PrimitiveMesh, tint: String) -> MeshInstance3D:
 if not _paint.has(tint):
  var material := StandardMaterial3D.new()
  material.albedo_color = Color(tint)
  material.roughness = 0.87
  _paint[tint] = material
 mesh.material = _paint[tint]
 var node := MeshInstance3D.new()
 node.mesh = mesh
 parent.add_child(node)
 return node
