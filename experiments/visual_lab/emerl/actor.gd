extends Node3D
## Lab-only playback of Emerl's baked character study.
const MODEL := "res://assets/models/emerl/motion.glb"
const VictoryTurn = preload("res://scripts/prototype/victory_turn.gd")
const VICTORIES := ["Victory Tails","Victory Knuckles","Victory Sonic"]
const STUDIES := ["Standby","Battle Idle","Run","One Two","High Kick","Landing","Skill Link"] + VICTORIES
const Assets = preload("res://experiments/visual_lab/runners_sonic_assets.gd")
const RUNNERS := {
 "Spin Ball":"sn_ball_loop", "Boost Run":"sn_boost_loop", "Stumble":"sn_stumble_run_loop",
 "Fall":"sn_jump_fall_loop", "Spring Jump":"sn_springjump_loop", "Dash Ring":"sn_dashring_loop",
 "Defeat":"sn_damage_miss_loop", "Asteroid Start":"sn_ph_astero_start",
 "Laser Start":"sn_ph_laser_start", "Drill Start":"sn_ph_spin_start",
}
const TARGET := "Target Boost"
var clips := STUDIES + RUNNERS.keys() + [TARGET]
var player: AnimationPlayer
var wake: MeshInstance3D
var boost := ShaderMaterial.new()
var reference_phase := 0.0
var duration := 1.0
var skeleton: Skeleton3D
var body: MeshInstance3D
var enamel := ShaderMaterial.new()
var ink := ShaderMaterial.new()
var clip := ""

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
 for name_: String in clips:
  if not player.has_animation(name_): return false
 var material := body.get_active_material(0) as BaseMaterial3D
 if not material or not material.albedo_texture: return false
 player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 enamel.shader = preload("res://experiments/visual_lab/emerl/plate.gdshader")
 enamel.set_shader_parameter("atlas",material.albedo_texture)
 ink.shader = preload("res://experiments/visual_lab/emerl/ink.gdshader")
 _prepare_wake()
 set_finish(0)
 return true

func _prepare_wake() -> void:
 wake = MeshInstance3D.new()
 var sphere := SphereMesh.new()
 sphere.radius = 1.0
 sphere.height = 2.0
 sphere.radial_segments = 40
 sphere.rings = 20
 boost.shader = preload("res://experiments/visual_lab/target_boost.gdshader")
 boost.set_shader_parameter("tint",Color("ff970d"))
 wake.mesh = sphere
 wake.material_override = boost
 wake.custom_aabb = AABB(Vector3(-2.1,-1.55,-2.1),Vector3(4.2,8.75,4.2))
 wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 wake.transform = Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,.387,.18))
 add_child(wake)

func set_finish(index: int) -> void:
 body.material_override = null if index == 0 else enamel
 enamel.next_pass = ink if index == 2 else null
 enamel.set_shader_parameter("finish",index-1)

func play(index: int) -> float:
 clip = clips[index]
 wake.visible = clip == TARGET
 player.play(clip)
 duration = player.current_animation_length
 if clip == "Boost Run": duration = 1.0/(Assets.BOOST_CYCLES_PER_SECOND*Assets.BOOST_SPEED)
 sample(0.0)
 return duration

# Keep Sonic's reference stride in step with the three strides baked into Target Boost.
static func target_strides(phase: float) -> float:
 return clampf((phase-.2)/.67,0.0,1.0)*3.0

func sample(seconds: float) -> void:
 var phase := seconds / duration
 reference_phase = phase
 player.seek(phase*player.current_animation_length,true)
 if clip == TARGET:
  var burst := smoothstep(.14,.25,phase)*(1.0-smoothstep(.84,.99,phase))
  wake.visible = burst > .001
  wake.scale = Vector3.ONE*(.30*burst+.025)
  boost.set_shader_parameter("phase",seconds)
  boost.set_shader_parameter("travel",phase)
  reference_phase = fposmod(target_strides(phase),1.0)
 basis = VictoryTurn.basis(Basis.IDENTITY,phase) if clip in VICTORIES else Basis.IDENTITY
 var scan := smoothstep(.32,.43,phase)*(1.0-smoothstep(.647,.78,phase))
 enamel.set_shader_parameter("charge",scan if clip == "Skill Link" else 0.0)
