class_name AreaSpecialFeedback
extends Node3D
## A short, camera-facing sprite animation at the authoritative landing point.
const BURST := preload("res://assets/textures/specials/table_smash.png")
# Exposure times in 60 Hz frames. Hold the split plumes, then linger on embers.
const EXPOSURE_ENDS := [2, 4, 7, 11, 16, 22, 28, 35]

var game: Node
var effect: MeshInstance3D
var material := ShaderMaterial.new()
var elapsed := 0.0
var cel := 0

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_PAUSABLE
 effect = MeshInstance3D.new()
 var sprite := QuadMesh.new()
 sprite.size = Vector2(7.0, 4.5)
 # Pixel row 26 of each 56 x 36 cel meets the floor at the runner's feet.
 sprite.center_offset.y = 1.0
 effect.mesh = sprite
 material.shader = preload("res://scripts/table_smash.gdshader")
 material.set_shader_parameter("burst", BURST)
 effect.material_override = material
 effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 effect.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3.ONE * 8.0)
 add_child(effect)
 clear()
 game.specials.area_started.connect(show_area)
 game.specials.effects_cleared.connect(func(_reason: String): clear())

func clear() -> void:
 effect.hide()
 set_process(false)

func show_area(_source: String, origin: Vector2, _size: Vector2) -> void:
 effect.position = TablePresentation.map_point(origin, 0.08)
 effect.scale = Vector3.ONE * (game.ball.radius * TablePresentation.SCALE)
 material.set_shader_parameter("tint", game.specials.definition.color)
 elapsed = 0.0
 cel = 0
 material.set_shader_parameter("cel", cel)
 effect.show()
 set_process(true)

func _process(delta: float) -> void:
 elapsed += delta
 while cel < EXPOSURE_ENDS.size() and elapsed * 60.0 >= EXPOSURE_ENDS[cel]:
  cel += 1
 if cel == EXPOSURE_ENDS.size():
  clear()
 else:
  material.set_shader_parameter("cel", cel)
