extends SceneTree

var output := "res://"
var samples := []

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--output="): output = arg.trim_prefix("--output=")
 print("DISPLAY ", root.current_screen, " ", DisplayServer.screen_get_position(root.current_screen), " PRIMARY ", DisplayServer.get_primary_screen())
 if root.current_screen == DisplayServer.get_primary_screen(): quit(1); return
 var world := Node3D.new()
 root.add_child(world)
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 4.0
 camera.position.z = 10
 world.add_child(camera)
 var environment := Environment.new()
 environment.background_mode = Environment.BG_COLOR
 environment.background_color = Color.BLACK
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color = Color.WHITE
 environment.ambient_light_energy = 0.3
 var owner := WorldEnvironment.new()
 owner.environment = environment
 world.add_child(owner)
 var sun := DirectionalLight3D.new()
 sun.light_energy = 0.65
 sun.light_specular = 0.0
 world.add_child(sun)
 var codes := [
  "ALBEDO = tint.rgb;",
  "ALBEDO = vec3(0.21404114);",
  "ALBEDO = tint.rgb * 0.35;",
  "ALBEDO = vec3(0.0); EMISSION = tint.rgb * 0.35;",
  "ALBEDO = tint.rgb;"
 ]
 for i in codes.size():
  var shader := Shader.new()
  shader.code = "shader_type spatial; render_mode " + ("unshaded" if i == 4 else "specular_disabled, diffuse_lambert") + "; uniform vec4 tint : source_color = vec4(0.5, 0.5, 0.5, 1.0); void fragment() { " + codes[i] + " ROUGHNESS = 1.0; }"
  var material := ShaderMaterial.new()
  material.shader = shader
  var mesh := MeshInstance3D.new()
  mesh.mesh = QuadMesh.new()
  mesh.material_override = material
  mesh.position.x = (i - 2) * 1.65
  world.add_child(mesh)
  samples.append(camera.unproject_position(mesh.position))
 var results := {}
 for test in ["both_shadow", "both_no_shadow", "ambient", "sun", "exposure_half"]:
  sun.shadow_enabled = test in ["both_shadow", "sun", "exposure_half"]
  sun.light_energy = 0.0 if test == "ambient" else 0.65
  environment.ambient_light_energy = 0.0 if test == "sun" else 0.3
  environment.tonemap_exposure = 0.5 if test == "exposure_half" else 1.0
  for i in 12: await process_frame
  await RenderingServer.frame_post_draw
  var img := root.get_texture().get_image()
  img.save_png(output.path_join(test+".png"))
  var values := []
  for point in samples: values.append(img.get_pixelv(point).r)
  results[test] = values
 print("PROBE ", JSON.stringify(results))
 FileAccess.open(output.path_join("probe.json"), FileAccess.WRITE).store_string(JSON.stringify(results, "  "))
 quit()
