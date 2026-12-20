extends RefCounted
## Additional limb phrasing for the local study rig, sampled once when it loads.
const READY := "Launch Ready"
const RunnerMotion = preload("res://experiments/visual_lab/runner_motion.gd")
const LIMBS := [
 "UpperArm_L", "UpperArm_R", "ForeArm_L", "ForeArm_R", "Hand_L", "Hand_R",
 "Thigh_L", "Thigh_R", "Calf_L", "Calf_R", "Foot_L", "Foot_R", "Spine1", "Head",
 "HairBack1", "HairSideA1_L", "HairSideA1_R", "SkirtBack2", "SkirtSideC2_L", "SkirtSideC2_R",
]

# Sage tries Metal's three Runners tricks in order. Keep the gesture, but
# let her open hands, tilted head and pointed boots balance the long dress.
# These are additive turns in Sage's rest axes under the shared camera turn.
const TRICKS := {
 # Reach past the leading boot with an open palm in place of Metal's claw.
 "Victory Reach": {
  "Spine1": Vector3(11, 2, -10), "Head": Vector3(-14, 14, 3),
  "UpperArm_L": Vector3(0, -8, 3), "ForeArm_L": Vector3(0, 3, 11), "Hand_L": Vector3(-6, -2, 47),
  "UpperArm_R": Vector3(1, -10, 16), "ForeArm_R": Vector3(-2, -14, -20),
  "Thigh_R": Vector3(-9, 0, 3), "Calf_R": Vector3(25, -2, -8),
  "SkirtSideA2_R": Vector3(-4, 0, 0),
  "Foot_R": Vector3(24, 2, 2), "Foot_L": Vector3(3, 24, 17),
 },
 # Peek over the raised right hand, knee tucked and opposite leg trailing.
 "Victory Guard": {
  "Hips": Vector3(-7, 53, -10), "Spine1": Vector3(4, 33, 6), "Head": Vector3(-7, -59, 4),
  "UpperArm_R": Vector3(-4, 2, 11), "ForeArm_R": Vector3(44, 17, -2), "Hand_R": Vector3(-53, -5, -32),
  "UpperArm_L": Vector3(0, 35, 7), "ForeArm_L": Vector3(67, -2, -34), "Hand_L": Vector3(-63, -13, 4),
  "Thigh_L": Vector3(21, 0, 3), "Calf_L": Vector3(24, 0, 4), "Foot_L": Vector3(12, -4, -2),
  "Thigh_R": Vector3(-30, -6, 15), "Calf_R": Vector3(22, 5, 10), "Foot_R": Vector3(40, -13, -11),
  "SkirtFront2": Vector3(-19, 0, 0), "SkirtSideA2_R": Vector3(-11, 0, -5),
  "SkirtBack2": Vector3(16, 0, 0), "SkirtSideE2_L": Vector3(15, 0, 4),
 },
 # Sweep the left sleeve across the kick and throw the other arm back.
 "Victory Kick": {
  "Hips": Vector3(-9, -40, -10), "Spine1": Vector3(23, -29, 1), "Head": Vector3(-2, 65, -12),
  "UpperArm_L": Vector3(-3, -28, -3), "ForeArm_L": Vector3(58, 36, 40), "Hand_L": Vector3(-61, 17, -28),
  "UpperArm_R": Vector3(0, -8, 2), "ForeArm_R": Vector3(0, -2, -6),
  "Thigh_L": Vector3(-3, 0, 8), "Calf_L": Vector3(2, 0, 2), "Foot_L": Vector3(12, 3, 3),
  "Thigh_R": Vector3(14, 0, 3), "Calf_R": Vector3(43, -2, -8), "Foot_R": Vector3(12, 34, 26),
  "SkirtSideB2_L": Vector3(-4, 0, 8), "SkirtSideC2_L": Vector3(-4, 0, 8),
 },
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
  if clip == "Ring Dash":
   _ring_launch(anim, skeleton)
   continue
  for track in anim.get_track_count():
   var bone := str(anim.track_get_path(track).get_concatenated_subnames())
   var index := skeleton.find_bone(bone)
   if index < 0: continue
   if clip == READY and (bone in ["Root", "Hips", "Pelvis"] or bone.begins_with("Thigh") or bone.begins_with("Calf") or bone.begins_with("Foot") or bone.begins_with("Toe")):
    var rest := skeleton.get_bone_rest(index)
    for k in anim.track_get_key_count(track):
     if anim.track_get_type(track) == Animation.TYPE_ROTATION_3D: anim.track_set_key_value(track, k, rest.basis.get_rotation_quaternion())
     elif anim.track_get_type(track) == Animation.TYPE_POSITION_3D: anim.track_set_key_value(track, k, rest.origin)
   elif anim.track_get_type(track) == Animation.TYPE_ROTATION_3D:
    if clip in TRICKS:
     if TRICKS[clip].has(bone):
      var axes := skeleton.get_bone_global_rest(index).basis.orthonormalized()
      var turn := local_rotation(axes, TRICKS[clip][bone])
      for key in anim.track_get_key_count(track):
       var base: Quaternion = anim.track_get_key_value(track, key)
       anim.track_set_key_value(track, key, (base * turn).normalized())
    elif bone in LIMBS:
     # Swing from the shoulder or hip in the parent's frame. The imported
     # arms point in very different directions across the study poses.
     var parent := skeleton.get_bone_parent(index)
     animate_track(anim, track, bone, skeleton.get_bone_global_rest(parent).basis.orthonormalized(), clip)

static func local_rotation(axes: Basis, degrees: Vector3) -> Quaternion:
 return (axes.inverse() * Basis.from_euler(degrees * PI / 180.0) * axes).get_rotation_quaternion()

static func _ring_launch(anim: Animation, skeleton: Skeleton3D) -> void:
 # Hold the silhouette through one spin. Sage's rest arms point sideways,
 # so lower them in model space before applying the turn at the hips.
 anim.length = RunnerMotion.DASH_RING_SECONDS
 var pose := {"Spine1": Vector3(-5,0,0), "Head": Vector3(-29,0,0)}
 for side: String in ["L", "R"]:
  var s := 1 if side == "L" else -1
  pose["UpperArm_"+side] = Vector3(0,0,-46*s)
  pose["Thigh_"+side] = Vector3(5,0,3*s)
  pose["Foot_"+side] = Vector3(37,0,0)
 for track in anim.get_track_count():
  var name := str(anim.track_get_path(track).get_concatenated_subnames())
  var index := skeleton.find_bone(name)
  if index < 0: continue
  var rest := skeleton.get_bone_rest(index)
  for k in range(anim.track_get_key_count(track)-1,-1,-1): anim.track_remove_key(track,k)
  match anim.track_get_type(track):
   Animation.TYPE_POSITION_3D: anim.position_track_insert_key(track,0,rest.origin)
   Animation.TYPE_SCALE_3D: anim.scale_track_insert_key(track,0,rest.basis.get_scale())
   Animation.TYPE_ROTATION_3D:
    var parent := skeleton.get_bone_parent(index)
    var axes := skeleton.get_bone_global_rest(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
    var base := rest.basis.get_rotation_quaternion()
    if name == "Hips":
     for k in 21:
      var turn := local_rotation(axes,Vector3(0,k*18,0))
      anim.rotation_track_insert_key(track,anim.length*k/20.0,(turn*base).normalized())
    else:
     var local := local_rotation(axes,pose.get(name,Vector3.ZERO))
     anim.rotation_track_insert_key(track,0,(local*base).normalized())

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
  var wind := 1.0 if clip == "Boost Hover" else 0.65 if clip == "Flight" else 0.25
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
 return Vector3.ZERO
