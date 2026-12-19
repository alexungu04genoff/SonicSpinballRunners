class_name AreaSpecialFeedback
extends Node3D
## A camera-facing burst and a floor shockwave share the authoritative landing point.
const BURST := preload("res://assets/textures/specials/table_smash.png")
# Exposure times in 60 Hz frames. Hold the split plumes, then linger on embers.
const EXPOSURE_ENDS := [2, 4, 7, 11, 16, 22, 28, 35]

const BURST_SCALE := 1.45
const WAVE_DURATION := 0.55

var game: Node
var effect: MeshInstance3D
var material := ShaderMaterial.new()
var shockwave := MeshInstance3D.new()
var wave_material := ShaderMaterial.new()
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
 shockwave.mesh = _wave_strip()
 wave_material.shader = preload("res://scripts/table_smash_wave.gdshader")
 shockwave.material_override = wave_material
 shockwave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(shockwave)
 clear()
 game.specials.area_started.connect(show_area)
 game.specials.effects_cleared.connect(func(_reason: String): clear())

# Only the narrow crest is drawn, even when the wave spans the whole viewport.
static func _wave_strip() -> ArrayMesh:
 var strip := SurfaceTool.new()
 strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
 const SEGMENTS := 72
 for i in SEGMENTS + 1:
  var u := float(i) / SEGMENTS
  var radial := Vector3(cos(u * TAU), 0.0, sin(u * TAU))
  for edge in 2:
   strip.set_uv(Vector2(u, edge))
   strip.add_vertex(radial * (0.7 if edge == 0 else 1.0))
 return strip.commit()

func clear() -> void:
 shockwave.hide()
 effect.hide()
 set_process(false)

func show_area(_source: String, origin: Vector2, size: Vector2) -> void:
 position = TablePresentation.map_point(origin, 0.08)
 effect.scale = Vector3.ONE * (game.ball.radius * TablePresentation.SCALE * BURST_SCALE)
 if size.x > 0.0:
  shockwave.scale = Vector3.ONE * size.x * TablePresentation.SCALE
  wave_material.set_shader_parameter("tint", game.specials.definition.color)
  wave_material.set_shader_parameter("relative_ball_radius", game.ball.radius / size.x)
  wave_material.set_shader_parameter("phase", 0.0)
 shockwave.visible = size.x > 0.0
 material.set_shader_parameter("tint", game.specials.definition.color)
 elapsed = 0.0
 cel = 0
 material.set_shader_parameter("cel", cel)
 effect.show()
 set_process(true)

func _process(delta: float) -> void:
 elapsed += delta
 if shockwave.visible:
  wave_material.set_shader_parameter("phase", minf(elapsed / WAVE_DURATION, 1.0))
  shockwave.visible = elapsed < WAVE_DURATION
 while cel < EXPOSURE_ENDS.size() and elapsed * 60.0 >= EXPOSURE_ENDS[cel]:
  cel += 1
 if cel == EXPOSURE_ENDS.size():
  clear()
 else:
  material.set_shader_parameter("cel", cel)
