extends RefCounted
## Raw game models retain pose metadata and embedded textures in both source and PCK.
const SONIC_POSES := "res://assets/models/sonic/poses.glb"
const POSES_PATH := "res://assets/models/%s/poses.glb"
const MOTION_PATH := "res://assets/models/%s/motion.glb"
const CURLS := {"sonic": "sn_ball_loop", "tails": "tl_jump_ball_loop", "knuckles": "kn_jump_ball_loop", "shadow": "sh_jump_ball_loop", "rouge": "ru_jump_ball_loop", "amy": "am_jump_ball_loop", "blaze": "bl_jump_ball_loop", "cream": "cr_jump_ball_loop", "big": "bg_jump_ball_loop", "metal_sonic": "ms_jump_ball_loop"}
const PREFIX := {"sonic": "sn", "tails": "tl", "knuckles": "kn", "shadow": "sh", "rouge": "ru", "amy": "am", "blaze": "bl", "cream": "cr", "big": "bg", "metal_sonic": "ms"}
const POWER_DIVE := {"knuckles": "kn_jump_bunk_loop", "blaze": "bl_jump_bunk_loop", "big": "bg_jump_bunk_loop"}
const FLIGHT := "tl_jump_bunk_loop"
const FLIGHT_CLIPS := {"tails": FLIGHT, "rouge": "ru_jump_bunk_loop", "cream": "cr_jump_bunk_loop"}
const DASH_RING := {"sonic": "sn_dashring_loop", "tails": "tl_dashring_loop", "knuckles": "kn_dashring_loop", "shadow": "sh_dashring_loop", "rouge": "ru_dashring_loop", "amy": "am_dashring_loop", "blaze": "bl_dashring_loop", "cream": "cr_dashring_loop", "big": "bg_dashring_loop", "metal_sonic": "ms_dashring_loop"}
const BOOST := {"sonic": "sn_boost_loop", "tails": "tl_boost_loop", "shadow": "sh_boost_loop", "knuckles": "kn_boost_loop", "rouge": "ru_boost_loop", "amy": "am_boost_loop", "blaze": "bl_boost_loop", "cream": "cr_boost_loop", "big": "bg_boost_loop", "metal_sonic": "ms_boost_loop"}
const BOOST_SPEED := 1.25
const DEFAULT_LOOP_CYCLES_PER_SECOND := 3.125
# Sonic's reference stride is 80 frames at 60 Hz, played at 3x on boost entry.
const BOOST_CYCLES_PER_SECOND := 2.25
# The eight original curl shapes make one relaxed sweep behind the ball.
const TAIL_WEAVE_DURATION := 0.8 / 0.7

static func set_playback_speed(player: AnimationPlayer, id: String, boost_scale: float, on_loop: bool) -> void:
 if player.current_animation == BOOST.get(id):
  var cadence := BOOST_CYCLES_PER_SECOND * boost_scale
  if on_loop: cadence = DEFAULT_LOOP_CYCLES_PER_SECOND * (boost_scale / BOOST_SPEED)
  player.speed_scale = player.current_animation_length * cadence
 else: player.speed_scale = 1.0

static func trick_names(id: String) -> Array:
 var prefix: String = PREFIX.get(id, "")
 return [prefix + "_jump_trick", prefix + "_jump_trick_02", prefix + "_jump_trick_03"]

static func pose_center(fit: Dictionary, player: AnimationPlayer, yaw := 0.0) -> Vector3:
 var clip := player.current_animation
 var tracks: Dictionary = fit.get("pose_center_tracks", {})
 var samples: Array = tracks.get(clip, [])
 # Running limbs and flying appendages change the silhouette each frame.
 # Keep the body anchored while the original skeletal animation plays.
 if clip in FLIGHT_CLIPS.values() or clip in BOOST.values() or samples.size() < 3:
  var first: Array = fit.get("preview_centers", {}).get(clip, [0, 0.48, 0])
  return Vector3(first[0], first[1], first[2])
 var time := player.current_animation_position
 if is_zero_approx(yaw) or not tracks.has(clip + "@15"): return sample_center(samples, time)
 var step := fposmod(rad_to_deg(yaw), 90.0) / 15.0
 var lo := floori(step) % 6
 var hi := (lo + 1) % 6
 var lower: Array = samples if lo == 0 else tracks[clip + "@%d" % (lo * 15)]
 var upper: Array = samples if hi == 0 else tracks[clip + "@%d" % (hi * 15)]
 return sample_center(lower, time).lerp(sample_center(upper, time), step - floorf(step))

static func sample_center(samples: Array, time: float) -> Vector3:
 var last := floori(samples.size() / 3.0) - 1
 var frame := clampf(time * 60.0, 0.0, last)
 var a := floori(frame) * 3
 var b := mini(a + 3, last * 3)
 return Vector3(samples[a], samples[a+1], samples[a+2]).lerp(Vector3(samples[b], samples[b+1], samples[b+2]), frame - floorf(frame))

static func start_clip(rig: Node3D, player: AnimationPlayer, clip: String) -> void:
 # Sparse clips omit joints that should use their bind pose on entry.
 for skeleton: Skeleton3D in rig.find_children("*", "Skeleton3D", true, false):
  skeleton.reset_bone_poses()
 player.play(clip)
 player.advance(0.0)

static func sample_roll_tails(tails: MeshInstance3D, seconds: float) -> void:
 # Frame zero is the base mesh. The last source frame returns to that shape.
 var count := tails.get_blend_shape_count()
 var frame := fposmod(seconds, TAIL_WEAVE_DURATION) * (count + 1) / TAIL_WEAVE_DURATION
 for i in count:
  tails.set_blend_shape_value(i, maxf(0.0, 1.0 - absf(frame - (i + 1))))

static func animated_scene(id: String) -> Node3D:
 var path := "res://assets/models/guests/metal.glb" if id == "metal_sonic" else MOTION_PATH % id
 var document := GLTFDocument.new()
 # Playable rigs use reduced meshes. Badniks keep their original eyes and appendages.
 var state := read_state(path, document, PREFIX.has(id))
 return document.generate_scene(state, 60.0, false, false) if state != null else null

static func read_state(path: String, document := GLTFDocument.new(), prefer_low_poly := true) -> GLTFState:
 var low_poly := path.get_basename() + ".low.glb"
 if prefer_low_poly and FileAccess.file_exists(low_poly) and (not FileAccess.file_exists(path) or FileAccess.get_modified_time(low_poly) >= FileAccess.get_modified_time(path)):
  var reduced := GLTFState.new()
  if document.append_from_file(low_poly, reduced) == OK: return reduced
 if not FileAccess.file_exists(path): return null
 var state := GLTFState.new()
 if document.append_from_file(path, state) != OK: return null
 return state

static func static_meshes(path: String) -> Dictionary:
 var meshes := {}
 var state := read_state(path)
 if state == null or not state.get_skins().is_empty(): return meshes
 var definitions: Array = state.get_json().get("meshes", [])
 var imported := state.get_meshes()
 for i in imported.size():
  var part: ArrayMesh = imported[i].mesh.get_mesh()
  part.set_meta("bake", definitions[i].get("extras", {}))
  meshes[definitions[i].get("name", str(i))] = part
 return meshes

static func poses_path(id: String) -> String:
 return "res://assets/models/guests/metal_runners_poses.glb" if id == "metal_sonic" else POSES_PATH % id

static func load_set(path: String, painted: ShaderMaterial, id: String) -> Dictionary:
 var poses := static_meshes(path)
 var color_map := path.get_basename() + ".png"
 var tricks_for_character := trick_names(id)
 if not poses.has_all([CURLS[id]] + tricks_for_character) or not FileAccess.file_exists(color_map): return {}
 if id == "tails" and not poses.has("tl_roll_tails"): return {}
 var image := Image.new()
 if image.load(color_map) != OK: return {}
 image.generate_mipmaps()
 var shell := ImageTexture.create_from_image(image)
 var roll := MeshInstance3D.new()
 roll.name = "Runners%sRoll" % id.capitalize()
 roll.mesh = poses[CURLS[id]]
 for surface in roll.mesh.get_surface_count():
  var skin: BaseMaterial3D = roll.mesh.surface_get_material(surface)
  var blur: ShaderMaterial = painted.duplicate()
  blur.set_shader_parameter("runners_model", true)
  blur.set_shader_parameter("runners_skin", skin.albedo_texture)
  blur.set_shader_parameter("runners_shell", shell)
  # Keep Amy's small white boot cuffs and red dress legible through the pink smear.
  if id == "amy": blur.set_shader_parameter("smear_mix", 0.40)
  roll.set_surface_override_material(surface, blur)
 var tricks: Array[Mesh] = []
 for clip: String in tricks_for_character: tricks.append(poses[clip])
 var result := {"roll": roll, "tricks": tricks}
 if id in ["rouge", "amy", "blaze", "cream", "big"]: result.shell_markings = shell
 if id == "tails":
  var tails := MeshInstance3D.new()
  tails.name = "TrailingTails"
  tails.mesh = poses.tl_roll_tails
  result.trailing_tails = tails
 return result
