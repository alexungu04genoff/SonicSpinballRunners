extends Node3D
## Studio playback only. All motion and expressions live in the GLB.
const MODEL := "res://assets/models/marine/motion.glb"
const VictoryTurn = preload("res://scripts/prototype/victory_turn.gd")
const VICTORIES := ["Victory Heading","Victory Wink","Victory Star"]
const LAB_CLIPS := ["Captain's Orders","Land Ho!","Hard to Port","Ghost Ship","Ahoy!","Run","Landing"] + VICTORIES + [
 "Spin Ball","Boost Run","Stumble","Fall","Spring Jump","Dash Ring","Defeat",
 "Asteroid Start","Laser Start","Drill Start"]
const CLIPS := LAB_CLIPS + ["Idle"]
const FACE := ["Eye_R","Iris_R","Wink_R","Eye_L","Iris_L","Wink_L","Smirk","Laugh","Gasp"]
const EXPRESSIONS := ["Live","Grin","Wink","Gasp"]
const POSES := ["","110110010","001110010","110110001"]
var player: AnimationPlayer
var skeleton: Skeleton3D
var body: MeshInstance3D
var paint := ShaderMaterial.new()
var ink := ShaderMaterial.new()
var clip := ""
var expression := 0
var features: Array[int] = []

func prepare(model_path := MODEL) -> bool:
 var doc := GLTFDocument.new()
 var state := GLTFState.new()
 if doc.append_from_file(model_path,state) != OK: return false
 var rig := doc.generate_scene(state,60.0,false,false)
 if not rig: return false
 add_child(rig)
 player = rig.find_children("*","AnimationPlayer",true,false).pop_front()
 skeleton = rig.find_children("*","Skeleton3D",true,false).pop_front()
 body = rig.find_children("*","MeshInstance3D",true,false).pop_front()
 if not player or not skeleton or not body or not body.skin: return false
 for name_: String in CLIPS:
  if not player.has_animation(name_): return false
 for feature: String in FACE:
  var id := skeleton.find_bone(feature)
  if id<0: return false
  features.append(id)
 var material := body.get_active_material(0) as BaseMaterial3D
 if not material or not material.albedo_texture: return false
 player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 paint.shader = preload("res://experiments/visual_lab/marine/sunlight.gdshader")
 paint.set_shader_parameter("atlas",material.albedo_texture)
 ink.shader = preload("res://experiments/visual_lab/emerl/ink.gdshader")
 ink.set_shader_parameter("stroke",.0026)
 set_finish(0)
 return true

func set_finish(index: int) -> void:
 body.material_override = null if index==0 else paint
 paint.next_pass = ink if index==2 else null

func play(index: int) -> float:
 clip = CLIPS[index]
 player.play(clip)
 sample(0)
 return player.current_animation_length

func sample(seconds: float) -> void:
 player.seek(seconds,true)
 # Snap the face cels between sampled frames so there is always a visible mouth.
 for i in features.size():
  var id := features[i]
  var show_part := skeleton.get_bone_pose_scale(id).x>.5
  if expression>0: show_part = POSES[expression][i]=="1"
  skeleton.set_bone_pose_scale(id,Vector3.ONE*(1.0 if show_part else .02))
 var phase := seconds/player.current_animation_length
 basis = VictoryTurn.basis(Basis.IDENTITY,phase) if clip in VICTORIES else Basis.IDENTITY
