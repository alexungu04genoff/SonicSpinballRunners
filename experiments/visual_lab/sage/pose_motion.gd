extends RefCounted
## Additional limb phrasing for the local study rig, sampled once when it loads.
const READY := "Launch Ready"
const LIMBS := [
 "UpperArm_L", "UpperArm_R", "ForeArm_L", "ForeArm_R", "Hand_L", "Hand_R",
 "Thigh_L", "Thigh_R", "Calf_L", "Calf_R", "Foot_L", "Foot_R", "Spine1", "Head",
 "HairBack1", "HairSideA1_L", "HairSideA1_R", "SkirtBack2", "SkirtSideC2_L", "SkirtSideC2_R",
]

# Keep each brief milestone readable while the shared camera-relative turn plays.
const TRICKS := {
 "Victory Reach": {"UpperArm_L": Vector3(-18, 0, 26), "ForeArm_L": Vector3(-7, 0, 13), "Spine1": Vector3(-5, 9, 0)},
 "Victory Guard": {"UpperArm_R": Vector3(-26, -15, -16), "ForeArm_R": Vector3(-32, 0, -22), "Spine1": Vector3(8, -12, 0)},
 "Victory Kick": {"Thigh_L": Vector3(24, 0, 19), "Calf_L": Vector3(-10, 0, 8), "UpperArm_R": Vector3(0, 0, -18)},
}

# Fold toward one compact pose from any outgoing animation, including a
# charged launch. Use the relaxed stance as the reference for the shoulders.
const TUCK := {
 "Spine1": Vector3(39, 0, 0), "Head": Vector3(26, 0, 0),
 "UpperArm_L": Vector3(-48, 0, -11), "UpperArm_R": Vector3(-48, 0, 11),
 "ForeArm_L": Vector3(-24, -23, 0), "ForeArm_R": Vector3(-24, 23, 0),
 "Thigh_L": Vector3(-39, 0, 0), "Thigh_R": Vector3(-39, 0, 0),
 "Calf_L": Vector3(92, 0, 0), "Calf_R": Vector3(92, 0, 0),
 "SkirtFront2": Vector3(-33, 0, 0),
 "SkirtSideA2_L": Vector3(-23, 0, 0), "SkirtSideA2_R": Vector3(-23, 0, 0),
}

static func prepare(player: AnimationPlayer, skeleton: Skeleton3D) -> void:
 var ready: Animation = player.get_animation("Hover").duplicate()
 player.get_animation_library("").add_animation(READY, ready)
 for clip: String in player.get_animation_list():
  var anim := player.get_animation(clip)
  for track in anim.get_track_count():
   var bone := str(anim.track_get_path(track).get_concatenated_subnames())
   var index := skeleton.find_bone(bone)
   if index < 0: continue
   if clip == READY and (bone in ["Root", "Hips", "Pelvis"] or bone.begins_with("Thigh") or bone.begins_with("Calf") or bone.begins_with("Foot") or bone.begins_with("Toe")):
    var rest := skeleton.get_bone_rest(index)
    for k in anim.track_get_key_count(track):
     if anim.track_get_type(track) == Animation.TYPE_ROTATION_3D: anim.track_set_key_value(track, k, rest.basis.get_rotation_quaternion())
     elif anim.track_get_type(track) == Animation.TYPE_POSITION_3D: anim.track_set_key_value(track, k, rest.origin)
   elif anim.track_get_type(track) == Animation.TYPE_ROTATION_3D and bone in LIMBS:
    if clip in TRICKS:
     if TRICKS[clip].has(bone):
      var axes := skeleton.get_bone_global_rest(index).basis.orthonormalized()
      var turn := local_rotation(axes, TRICKS[clip][bone])
      for key in anim.track_get_key_count(track):
       var base: Quaternion = anim.track_get_key_value(track, key)
       anim.track_set_key_value(track, key, (base * turn).normalized())
    else:
     # Swing from the shoulder or hip in the parent's frame. The imported
     # arms point in very different directions across the study poses.
     var parent := skeleton.get_bone_parent(index)
     animate_track(anim, track, bone, skeleton.get_bone_global_rest(parent).basis.orthonormalized(), clip)

static func local_rotation(axes: Basis, degrees: Vector3) -> Quaternion:
 return (axes.inverse() * Basis.from_euler(degrees * PI / 180.0) * axes).get_rotation_quaternion()

static func animate_track(anim: Animation, track: int, bone: String, rest_frame: Basis, clip: String) -> void:
 var steps := maxi(2, ceili(anim.length * 30.0))
 var keys: Array[Quaternion] = []
 for i in steps + 1:
  var phase := float(i) / steps
  var degrees := offset(clip, bone, phase)
  var local := local_rotation(rest_frame, degrees)
  keys.append((local * anim.rotation_track_interpolate(track, phase * anim.length)).normalized())
 for i in range(anim.track_get_key_count(track) - 1, -1, -1): anim.track_remove_key(track, i)
 for i in keys.size(): anim.rotation_track_insert_key(track, anim.length * i / steps, keys[i])

static func offset(clip: String, bone: String, phase: float) -> Vector3:
 var side := -1.0 if bone.ends_with("_R") else 1.0
 var cycle := TAU * phase
 var wave := sin(cycle)
 var follow := sin(cycle - 0.72)
 var trail := sin(cycle - 1.28)
 var part := bone.get_slice("_", 0)
 if part.begins_with("Hair") or part.begins_with("Skirt"):
  var wind := 1.0 if clip == "Boost Hover" else 0.65 if clip in ["Flight", "Ring Dash"] else 0.25
  var ripple := sin(2.0 * cycle - side) * wind
  if part.begins_with("Hair"):
   return Vector3(5.0 + 5.0 * follow + 2.0 * ripple, 0, 4.0 * trail) * wind
  return Vector3(4.0 * trail + 2.0 * ripple, 0, 3.0 * side * follow) * wind
 match clip:
  "Hover":
   # The eyes lead a small lift of the open left hand.
   var lift := 0.5 - 0.5 * cos(cycle)
   match bone:
    "Head": return Vector3(-4 + 5 * lift, 12 * lift + 3 * wave, -4 * follow)
    "UpperArm_L": return Vector3(-31 * lift, 0, 9 + 15 * lift)
    "ForeArm_L": return Vector3(-45 * lift, 0, 4 * follow)
    "Hand_L": return Vector3(-8 * lift + 6 * trail, 0, 0)
    "UpperArm_R": return Vector3(5 * follow, 0, -9 - 4 * wave)
   if part == "Thigh": return Vector3(-6 * side * follow, 0, 0)
   if part == "Foot": return Vector3(8 + 5 * side * trail, 0, 0)
  READY:
   if part == "Head": return Vector3(-5 + 2 * follow, 0, 0)
   if part == "UpperArm": return Vector3(4 * wave, 0, side * (7 + 3 * follow))
  "Flight":
   # Bank through a broad stroke. Elbows, wrists and toes finish in sequence.
   match part:
    "Spine1": return Vector3(3 * follow, 6 * wave, 6 * wave)
    "Head": return Vector3(-6 - 3 * follow, -5 * wave, -5 * follow)
    "UpperArm": return Vector3(10 * side * wave, -side * 22 + 25 * wave, side * (11 + 10 * follow))
    "ForeArm": return Vector3(-9 + 10 * side * follow, -side * 12 + 11 * follow, side * 6 * follow)
    "Hand": return Vector3(10 * side * trail, 0, -side * 9 * trail)
    "Thigh": return Vector3(-14 * side * wave, 0, side * 4)
    "Calf": return Vector3(8 + 7 * side * follow, 0, 0)
    "Foot": return Vector3(12 + 6 * side * trail, 0, 0)
  "Boost Hover":
   # Streamline the arms and stagger the feet. Keep the thrust steady.
   match part:
    "Spine1": return Vector3(9 + 2 * wave, 0, -2 * wave)
    "Head": return Vector3(-15 - 2 * follow, 0, 0)
    "UpperArm": return Vector3(-10 - 4 * wave, -side * 6, 0)
    "Hand": return Vector3(6 * trail, 0, 0)
    "Thigh": return Vector3(side * (7 + 3 * follow), 0, 0)
    "Foot": return Vector3(19 + 4 * trail, 0, 0)
  "Ring Dash":
   # Keep the reaching hand outside the face through the spring arc.
   match bone:
    "Head": return Vector3(-16 + 3 * follow, 9, -4)
    "UpperArm_L": return Vector3(10 + 4 * wave, -6, -29 + 4 * wave)
    "ForeArm_L": return Vector3(-5 * follow, 0, -4)
    "Hand_L": return Vector3(-8 + 6 * trail, 0, 0)
    "UpperArm_R": return Vector3(-5 * wave, 18, -8)
    "Thigh_L": return Vector3(-17 + 6 * wave, 0, 5)
    "Calf_L": return Vector3(22 + 7 * follow, 0, 0)
    "Thigh_R": return Vector3(9 + 4 * follow, 0, -4)
   if part == "Foot": return Vector3(12 + 4 * trail, 0, 0)
 return Vector3.ZERO
