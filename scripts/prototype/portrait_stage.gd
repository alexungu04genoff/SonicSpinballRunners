extends SubViewport
## Keep live previews and static portraits on the same lighting and camera setup.
var camera := Camera3D.new()

func _init(side: int) -> void:
 size = Vector2i(side, side)
 transparent_bg = true
 own_world_3d = true
 msaa_3d = Viewport.MSAA_4X
 render_target_update_mode = SubViewport.UPDATE_DISABLED
 var world := WorldEnvironment.new()
 world.environment = Environment.new()
 world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 world.environment.ambient_light_color = Color.WHITE
 world.environment.ambient_light_energy = 0.91
 add_child(world)
 var light := DirectionalLight3D.new()
 light.rotation_degrees = Vector3(-35, -26, 0)
 light.light_energy = 0.56
 add_child(light)
 camera.set_orthogonal(3.0, 0.01, 20.0)
 camera.position = Vector3(0, 0.5, 6)
 add_child(camera)
 camera.current = true
