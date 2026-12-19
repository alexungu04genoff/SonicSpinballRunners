extends SceneTree
## CPU response invariants plus real-renderer pixels. No goldens or test framework.
const Response := preload("res://scripts/rendering/compatibility_lighting.gd")
var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(message)

func run() -> void:
 var env := Environment.new()
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color(.61, .73, .9)
 env.ambient_light_energy = .6
 env.tonemap_exposure = 1.04
 var color := Color(.8, .9, 1)
 for energy: float in [.15, .55, 1.2]:
  for upward: float in [.2, .7, 1.0]:
   var corrected := Response.sun_color(env, color, energy, upward)
   var scale := Response.REFERENCE_ALBEDO * env.tonemap_exposure
   var ambient := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy * scale
   var direct := color.srgb_to_linear() * energy * upward * scale
   var expected := (ambient + direct).linear_to_srgb()
   var actual := ambient.linear_to_srgb() + (corrected.srgb_to_linear() * energy * upward * scale).linear_to_srgb()
   check(Vector3(actual.r, actual.g, actual.b).distance_to(Vector3(expected.r, expected.g, expected.b)) < .00001,
    "Shadow-pass normalization preserves the reference diffuse sum")
 check(Response.sun_color(env, color, 0, .8).is_equal_approx(color), "Zero key is unchanged")
 check(Response.sun_color(env, color, 1, 0).is_equal_approx(color), "Grazing key is unchanged")
 env.ambient_light_energy = 0
 check(Response.sun_color(env, color, .8, .8).is_equal_approx(color), "No fill needs no shadow-pass correction")
 env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
 check(Response.sun_color(env, color, .8, .8) == color, "Do not approximate unsupported nonlinear tone curves")
 env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
 env.ambient_light_energy = .3
 env.ambient_light_color = Color.WHITE
 env.tonemap_exposure = 1.0
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color.BLACK
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 if "--profile" in OS.get_cmdline_user_args():
  var samples := []
  var result := Color.BLACK
  for block in 6:
   var start := Time.get_ticks_usec()
   for i in 10000: result = Response.sun_color(env, color, .65, .8)
   if block > 0: samples.append((Time.get_ticks_usec() - start) / 10000.0)
  print("BACKEND_RESPONSE_CPU microseconds_per_call=", samples, " result=", result)
 if DisplayServer.get_name() != "headless":
  check(root.current_screen != DisplayServer.get_primary_screen(), "Launch rendered checks on secondary monitor")
  await check_pixels(env)
 print("BACKEND_COLOR_RESULT checks=", checks, " failures=", failures,
  " renderer=", RenderingServer.get_current_rendering_method(), " display=", DisplayServer.get_name())
 quit(1 if failures else 0)

func check_pixels(env: Environment) -> void:
 root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
 root.content_scale_size = Vector2i.ZERO
 await process_frame
 var world := Node3D.new()
 root.add_child(world)
 var owner := WorldEnvironment.new()
 owner.environment = env
 world.add_child(owner)
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 4.0
 camera.position.z = 10
 world.add_child(camera)
 var sun := DirectionalLight3D.new()
 sun.light_energy = .65
 sun.light_specular = 0
 sun.shadow_enabled = true
 world.add_child(sun)
 # The calibration plate faces the light; production passes the floor's upward cosine.
 if RenderingServer.get_current_rendering_method() == "gl_compatibility":
  sun.light_color = Response.sun_color(env, Color.WHITE, sun.light_energy, 1.0)
 var shaders := [
  "render_mode specular_disabled, diffuse_lambert; uniform vec4 tint : source_color = vec4(.5,.5,.5,1.); void fragment(){ ALBEDO=tint.rgb; }",
  "render_mode unshaded; uniform vec4 tint : source_color = vec4(.5,.5,.5,1.); void fragment(){ ALBEDO=atmosphere_shift(tint.rgb); }",
  "render_mode unshaded; uniform vec4 tint : source_color = vec4(0.,0.,1.,1.); void fragment(){ ALBEDO=atmosphere_shift(tint.rgb); }",
  """render_mode unshaded; void fragment(){
 ALBEDO=vec3(.024,.038,.072); ALPHA=.35;
 #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 if (compatibility_color_response) {
  ALPHA=compatibility_overlay_alpha(ALBEDO,ALPHA);
  ALBEDO=compatibility_to_srgb(ALBEDO);
 }
 #endif
 }"""
 ]
 var points := []
 for i in shaders.size():
  var shader := Shader.new()
  shader.code = "shader_type spatial;\n#include \"res://scripts/atmosphere/hue.gdshaderinc\"\n" + shaders[i]
  var material := ShaderMaterial.new()
  material.shader = shader
  if i == 1: material.set_shader_parameter("atmosphere_brightness", .35)
  if i == 2:
   material.set_shader_parameter("atmosphere_ranges_enabled", true)
   material.set_shader_parameter("atmosphere_range_blue", Vector3(0, 0, .35))
  var mesh := MeshInstance3D.new()
  mesh.mesh = QuadMesh.new()
  mesh.material_override = material
  mesh.position.x = (i - 1.5) * 1.8
  if i == 3:
   var receiver := MeshInstance3D.new()
   receiver.mesh = QuadMesh.new()
   receiver.position.x = mesh.position.x
   var gray_receiver := StandardMaterial3D.new()
   gray_receiver.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
   gray_receiver.albedo_color = Color(.18, .18, .18).linear_to_srgb()
   receiver.material_override = gray_receiver
   world.add_child(receiver)
   mesh.position.z = .1
  world.add_child(mesh)
  points.append(mesh.position)
 for frame in 20: await process_frame
 await RenderingServer.frame_post_draw
 var img := root.get_texture().get_image()
 var gray := Color(.5, .5, .5).srgb_to_linear()
 var overlay := Color(.18, .18, .18).lerp(Color(.024, .038, .072), .35).linear_to_srgb().r
 var expected := [(gray * .95).linear_to_srgb().r, (gray * .35).linear_to_srgb().r, Color(.35, .35, .35).linear_to_srgb().r, overlay]
 for i in points.size():
  var actual := img.get_pixelv(camera.unproject_position(points[i])).r
  print("BACKEND_PIXEL ", i, " actual=", actual, " expected=", expected[i])
  check(absf(actual - expected[i]) < (.035 if i == 0 else .012), "Matched lighting/brightness/range pixel " + str(i))
