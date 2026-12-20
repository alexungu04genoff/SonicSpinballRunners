extends RefCounted
## Playable motion adjustments live outside the shared stage and Badnik loader.
const Assets = preload("res://experiments/visual_lab/runners_sonic_assets.gd")
# sn_dashring_loop holds a launch pose through one positive Y turn in 20 frames.
const DASH_RING_SECONDS := 20.0 / 60.0
# Pose bakes normalize each curl separately. Restore the relative heights of
# the uncurled cast using standing silhouettes at the same camera distance.
const BODY_SCALE := {
 "shadow": 1.12, "amy": .84, "cream": .73, "tails": .78, "rouge": 1.22,
 "omega": 1.61, "big": 1.46, "vector": 1.49,
}
const SILVER_FLIGHT_PITCH := -.74

static func body_scale(id: String) -> float:
 return BODY_SCALE.get(id, 1.0)

static func complete_espio_turn(player: AnimationPlayer, fit: Dictionary) -> void:
 var name: String = Assets.DASH_RING.espio
 if not player.has_animation(name): return
 var clip := player.get_animation(name)
 # The original 10-frame track stops facing backwards. Continue its root
 # rotation through 360 degrees, leaving the held pose on the skeleton.
 if not is_equal_approx(clip.length, DASH_RING_SECONDS * .5): return
 for track in clip.get_track_count():
  if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D: continue
  if not str(clip.track_get_path(track)).ends_with("Reference"): continue
  var start: Quaternion = clip.track_get_key_value(track, 0)
  var frames := roundi(DASH_RING_SECONDS * 60.0)
  # Author each frame at the same angular rate on both sides of the seam.
  while clip.track_get_key_count(track) > 1:
   clip.track_remove_key(track, 1)
  clip.length = DASH_RING_SECONDS
  for i in range(1, frames + 1):
   var turn := Quaternion(Vector3.UP, TAU * float(i) / frames)
   clip.rotation_track_insert_key(track, i / 60.0, turn * start)
  break
 # The back half of the turn mirrors every camera-dependent center about Y.
 var tracks: Dictionary = fit.get("pose_center_tracks", {})
 for key: String in tracks:
  if key != name and not key.begins_with(name + "@"): continue
  var samples: Array = tracks[key]
  var count := samples.size()
  if count != 3 * (roundi(clip.length * 30.0) + 1): continue
  for i in range(3, count, 3):
   samples.append_array([-samples[i], samples[i+1], -samples[i+2]])
