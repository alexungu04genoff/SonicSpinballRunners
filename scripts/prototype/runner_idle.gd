extends RefCounted
## Add motion to the framed pose in camera-facing axes. Each sample starts
## from that pose, so neither the bones nor the camera drift over time.
const EYE := preload("res://assets/ui/runners/portrait_eye.gdshader")
# Seconds per breath or hover cycle, then time to first blink.
const TIMING := {
 "sonic": Vector2(3.2, 1.15), "shadow": Vector2(4.1, 2.45), "amy": Vector2(2.85, 1.95),
 "espio": Vector2(4.35, 3.25), "metal_sonic": Vector2(2.8, 0), "marine": Vector2(3.0, 0.83),
 "emerl": Vector2(3.55, 0), "tails": Vector2(2.95, 1.55), "rouge": Vector2(3.7, 2.74),
 "cream": Vector2(3.1, 1.35), "charmy": Vector2(2.45, 0.96), "sage": Vector2(4.2, 3.55),
 "silver": Vector2(3.6, 2.1), "tikal": Vector2(3.85, 2.95), "knuckles": Vector2(3.45, 1.76),
 "omega": Vector2(4.65, 0), "big": Vector2(4.8, 3.8), "vector": Vector2(3.15, 2.28),
 "eggman": Vector2(3.65, 0), "blaze": Vector2(3.9, 3.05),
}
const LIDS := {
 "sonic": Color("1148dd"), "shadow": Color("24202c"), "amy": Color("f37caa"),
 "espio": Color("853695"), "tails": Color("ef9a31"), "rouge": Color("b18dcc"),
 "cream": Color("ffd8a4"), "charmy": Color("21202b"), "sage": Color("ffe1cb"),
 "silver": Color("b6bfd5"), "tikal": Color("ffac60"), "knuckles": Color("dc2434"),
 "big": Color("ead154"), "vector": Color("72b838"), "blaze": Color("ca91e6"),
}
var actor: Node3D
var id: String
var rig: Skeleton3D
var pose: Array[Transform3D] = []
var axes: Array[Basis] = []
var eyes: Array[ShaderMaterial] = []
var chest: String
var height: float
var rest: Transform3D
var timing: Vector2

func _init(model: Node3D, character: String) -> void:
 actor = model
 id = character
 rest = actor.transform
 height = actor.get_meta("portrait_size")
 if id == "chaos":
  actor.configure(1, 0.68, 0.65)
  return
 timing = TIMING[id]
 rig = actor.find_children("*", "Skeleton3D", true, false)[0]
 chest = "Spine1" if rig.find_bone("Spine1") >= 0 else "Spine"
 for i in rig.get_bone_count():
  pose.append(rig.get_bone_pose(i))
  var basis := rig.global_basis * rig.get_bone_global_pose(i).basis
  axes.append(basis.orthonormalized().inverse())
 if LIDS.has(id): _setup_eyes()

func _setup_eyes() -> void:
 for mesh: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
  for i in mesh.mesh.get_surface_count():
   var source := mesh.get_active_material(i) as BaseMaterial3D
   if not source or not "eye" in source.resource_name.to_lower(): continue
   var uv: PackedVector2Array = mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_TEX_UV]
   var bounds := Rect2(uv[0], Vector2.ZERO)
   for point in uv: bounds = bounds.expand(point)
   var material := ShaderMaterial.new()
   material.shader = EYE
   material.set_shader_parameter("diffuse", source.albedo_texture)
   material.set_shader_parameter("lid_color", LIDS[id])
   material.set_shader_parameter("eye_rect", Vector4(bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y))
   mesh.set_surface_override_material(i, material)
   eyes.append(material)

func _move(bone: String, degrees: Vector3, offset := Vector3.ZERO) -> void:
 var i := rig.find_bone(bone)
 if i < 0: return
 var local := pose[i]
 var rotation := Basis.from_euler(degrees * (PI / 180.0))
 local.origin += local.basis * (axes[i] * offset) * height
 local.basis = local.basis * axes[i] * rotation * axes[i].transposed()
 rig.set_bone_pose(i, local)

static func _blink(time: float) -> float:
 # A quick close and a slightly slower opening.
 return smoothstep(0.0, 0.075, time) * (1.0 - smoothstep(0.105, 0.215, time))

func _expression(time: float) -> void:
 var blink := _blink(fposmod(time - timing.y, timing.x + 0.93))
 if id in ["charmy", "amy", "cream"]:
  blink = maxf(blink, _blink(fposmod(time - timing.y - 0.3, (timing.x + 0.93) * 2.0)))
 for material in eyes: material.set_shader_parameter("blink", blink)
 if id == "marine":
  for side in ["_L", "_R"]:
   var closed := blink > 0.55
   for feature in ["Eye", "Iris", "Wink"]:
    var visible := closed if feature == "Wink" else not closed
    rig.set_bone_pose_scale(rig.find_bone(feature + side), Vector3.ONE if visible else Vector3.ONE * 0.02)

func sample(time: float) -> void:
 if id == "chaos":
  actor.sample(0, time)
  return
 _expression(time)
 var beat := time * TAU / timing.x
 var cycle := fposmod(time * 3.2 / timing.x, 6.4)
 var breath := sin(beat)
 var settle := sin(beat - 0.55) * smoothstep(0.0, 0.32, time)
 var shift := sin(beat * 0.5)
 var gesture := smoothstep(1.7, 2.45, cycle) * (1.0 - smoothstep(2.85, 3.85, cycle))
 var tilt := Vector3(-1.3 * breath, 2.1 * shift, -1.6 * shift)
 var head := Vector3(1.6 * settle, -2.0 * shift, shift)
 var lift := 0.007 * breath
 var arm_l := 3.0 * settle
 var arm_r := -arm_l
 var hover := 0.0
 match id:
  "sonic":
   head += Vector3(-4, 7, -4) * gesture
   arm_l += 12.0 * gesture
   _move("Hand_L", Vector3(-10, 4, 14) * gesture)
   _move("Needles", Vector3(2.0 * settle, 0, 0))
  "shadow":
   head += Vector3(6, -6, 3) * gesture
   tilt *= 0.55
   arm_r -= 7.0 * gesture
   _move("Needles", Vector3(1.5 * settle, 0, 0))
  "amy":
   head.z += 7.0 * gesture
   arm_l += 22.0 * gesture
   _move("Hand_L", Vector3(0, 0, 17.0 * sin(11.0 * time) * gesture))
   _move("Hair", Vector3(1.5 * settle, 0, -2 * shift))
  "espio":
   head += Vector3(4, 8, 0) * gesture
   tilt *= 0.6
   _move("Tail", Vector3(0, 14 * shift, 0))
  "metal_sonic":
   hover = 0.019 * breath
   tilt = Vector3(0, 4 * shift, 0)
   head = Vector3(4, -10, -5) * gesture
   lift = 0
  "marine":
   # Keep the eye line level and both gloves low through the weight shift.
   tilt = Vector3(tilt.x, 0, 0)
   head = Vector3(head.x, 0, 0)
   _move("Pigtail_L", Vector3(0, 0, 6 * settle))
   _move("Pigtail_R", Vector3(0, 0, -6 * settle))
   _move("Tail1", Vector3(0, 12 * breath, 0))
  "emerl":
   tilt = Vector3(tilt.x, 0, 0)
   head = Vector3(2 * breath, 2 * gesture, 0)
   _move("ShutterTop", Vector3(-12 * gesture, 0, 0))
  "tails":
   head.z -= 6 * gesture
   _move("Tail1_L", Vector3(6 * settle, 9 * breath, 4 * breath))
   _move("Tail1_R", Vector3(-6 * settle, -9 * breath, -4 * breath))
   _move("Hair", Vector3(3 * settle, 0, 0))
  "rouge":
   head += Vector3(-3, 5, 6) * gesture
   _move("Wing1_L", Vector3(0, 12 * settle, 0))
   _move("Wing1_R", Vector3(0, -12 * settle, 0))
  "cream":
   head += Vector3(6, 0, -5) * gesture
   _move("Ear1_L", Vector3(0, 0, 5 * settle + 6 * gesture))
   _move("Ear1_R", Vector3(0, 0, -5 * settle - 6 * gesture))
  "charmy":
   hover = 0.014 * sin(beat * 2.0)
   head.z -= 5 * gesture
   _move("Wing_L", Vector3(0, 20 * sin(time * 21), 0))
   _move("Wing_R", Vector3(0, -20 * sin(time * 21), 0))
   _move("Antenna_L", Vector3(5 * settle, 0, 4 * breath))
   _move("Antenna_R", Vector3(5 * settle, 0, -4 * breath))
  "sage":
   hover = 0.021 * breath
   head += Vector3(0, -4, 6) * gesture
   _move("HairBack1", Vector3(3 * settle, 0, 1.6 * shift))
  "silver":
   hover = 0.016 * breath
   head.y -= 4 * gesture
   arm_l += 16 * gesture
   _move("Hand_L", Vector3(0, 14, 8) * gesture)
  "tikal":
   head += Vector3(5, 0, 4) * gesture
   _move("Needle_L", Vector3(0, 0, 3 * settle))
   _move("Needle_R", Vector3(0, 0, -3 * settle))
  "knuckles":
   head.x += 5 * gesture
   arm_l += 10 * gesture
   arm_r -= 10 * gesture
   _move("Hair_F_L", Vector3(3 * settle, 0, 2 * breath))
   _move("Hair_F_R", Vector3(3 * settle, 0, -2 * breath))
  "omega":
   head = Vector3(0, 11 * gesture, 0)
   tilt *= 0.45
   lift *= 0.4
   arm_r -= 5 * gesture
  "big":
   head += Vector3(3, -5, -4) * gesture
   lift *= 1.35
   _move("Ear_L", Vector3(0, 0, 6 * gesture * sin(11 * time)))
  "vector":
   head += Vector3(-5, 5, 0) * gesture
   _move("Jaw", Vector3(7 * gesture, 0, 0))
  "eggman":
   hover = 0.018 * breath
   tilt *= 0.5
   head += Vector3(3, 6, 0) * gesture
   _move("Mustache_L", Vector3(0, 0, 5 * gesture))
   _move("Mustache_R", Vector3(0, 0, -5 * gesture))
  "blaze":
   head += Vector3(-3, -7, 3) * gesture
   _move("Hair", Vector3(2 * settle, 0, -2 * shift))
 actor.position = rest.origin + Vector3.UP * hover * height
 _move(chest, tilt, Vector3(0.005 * shift, lift, 0))
 _move("Head", head)
 _move("UpperArm_L", Vector3(0, 0, arm_l))
 _move("UpperArm_R", Vector3(0, 0, arm_r))
