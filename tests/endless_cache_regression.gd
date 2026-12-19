extends SceneTree
const Bake = preload("res://scripts/endless/geometry_bake.gd")
const Assets = preload("res://scripts/endless/bake_assets.gd")
const Recipe = preload("res://scripts/endless/visual_recipe.gd")
const Library = preload("res://scripts/endless/template_library.gd")
const Manifest = preload("res://scripts/endless/warm_manifest.gd")
const Flicky = preload("res://scripts/decor/island_flicky.gd")
var checks := 0
var failures := 0

class StreamingHost extends Node:
 var started := true

class WarmLibrary extends Library:
 var submissions := 0
 func _draw_frames(_count := 2) -> void:
  submissions += 1
  await get_tree().process_frame

class MissingBakeLibrary extends Library:
 func _fingerprint(_theme_id: String) -> String:
  return "missing-fixture"
 func _load_bake(_path: String) -> Resource:
  return null

func _initialize() -> void:
 call_deferred("run")

func check(value: bool, label: String) -> void:
 checks += 1
 if not value:
  failures += 1
  push_error("FAIL | " + label)

func run() -> void:
 DirAccess.make_dir_recursive_absolute("res://test-results")
 var bird := Flicky.new()
 bird.phase = 0.2
 bird.pose = Node3D.new()
 bird.add_child(bird.pose)
 var marker := Node3D.new()
 bird.pose.add_child(marker)
 var recipe := Recipe.new()
 recipe.capture(bird)
 recipe.finish()
 var bake := Bake.new()
 bake.visual_recipe = recipe
 bake.kind = "theme"
 bake.theme_id = "green_hill"
 bake.pipeline_fingerprint = "fixture"
 bake.environment = Environment.new()
 bake.light = {"color": Color.WHITE, "energy": 1.0}
 var path := "res://test-results/endless-recipe-test.res"
 check(ResourceSaver.save(bake, path, ResourceSaver.FLAG_COMPRESS) == OK, "Complete visual bake saves")
 var loaded: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
 check(loaded.matches_pipeline("green_hill", "fixture"), "Theme metadata survives disk serialization")
 check(not loaded.matches_pipeline("green_hill", "changed"), "Stale visual recipes are rejected")
 check(loaded.visual_recipe.records.size() == recipe.records.size(), "Every node survives recipe serialization")
 var root_node := Node3D.new()
 var nodes: Array[Node] = []
 for i in loaded.visual_recipe.records.size(): loaded.visual_recipe.instantiate_one(i, nodes, root_node)
 loaded.visual_recipe.bind_animations(nodes, null)
 var restored: Node = nodes[0]
 check(restored.pose == nodes[1] and restored.pose.get_child(0) == nodes[2], "Baked perch binds to the restored hierarchy")
 var encoded: Array = recipe._encode([bird.pose, marker])
 check(loaded.visual_recipe._decode(encoded, nodes, null) == [nodes[1], nodes[2]], "Node arrays resolve to their own restored instance")
 restored.set_animation_time(0.1)
 check(is_equal_approx(restored.animation_time, 0.1) and is_zero_approx(bird.animation_time), "Loaded animation updates independently")
 check(loaded.environment != null and loaded.light.energy == 1.0, "Shared environment and lighting survive saving")
 var pixels := Image.create(2, 2, false, Image.FORMAT_RGBA8)
 pixels.fill(Color(0.125, 0.25, 0.5))
 pixels.resource_path = "res://test-results/source-image.png"
 var first := ImageTexture.create_from_image(pixels)
 var second := ImageTexture.create_from_image(pixels)
 var assets := Assets.new()
 var shared: Array = assets.share([first, second])
 check(assets.error.is_empty(), "Procedural textures save to the shared asset bank")
 check(shared[0] == shared[1] and FileAccess.file_exists(shared[0].resource_path), "Identical textures use one disk asset")
 check(load(shared[0].resource_path) == load(shared[1].resource_path), "ResourceLoader reuses the shared texture")
 check(shared[0].get_image().resource_path.is_empty(), "Shared textures embed pixels without editor-only Image paths")
 var rgb := Image.create(2, 2, false, Image.FORMAT_RGB8)
 rgb.fill(pixels.get_pixel(0, 0))
 var opaque: ImageTexture = assets.share(ImageTexture.create_from_image(rgb))
 check(opaque.get_image().get_format() == Image.FORMAT_RGBA8 and opaque.get_image().get_data() == pixels.get_data(), "Opaque RGB bakes preserve the color and supply an opaque alpha channel")
 check(opaque == shared[0], "Equivalent RGB and opaque RGBA textures share a disk asset")
 var library := Library.new()
 root.add_child(library)
 library._start_bake_read(path)
 var read: Thread = library._bake_jobs[path]
 library._start_bake_read(path)
 check(library._bake_jobs.size() == 1 and library._bake_jobs[path] == read, "Duplicate requests share the same in-flight read")
 var background: Resource = await library._load_bake(path)
 check(background is Bake and background.matches_pipeline("green_hill", "fixture"), "A primed bake is collected intact")
 check(not read.is_started() and library._bake_jobs.is_empty(), "Collection joins and releases the worker")
 var pending := Library.new()
 root.add_child(pending)
 pending._start_bake_read(path)
 var unused: Thread = pending._bake_jobs[path]
 pending.free()
 check(not unused.is_started(), "Closing the library joins an unused preload")
 var mesh := MeshInstance3D.new()
 mesh.mesh = BoxMesh.new()
 var red := StandardMaterial3D.new()
 red.albedo_color = Color.RED
 mesh.material_override = red
 var red_signature: Array = library._shader_signatures(mesh)
 var instanced := MultiMeshInstance3D.new()
 instanced.material_override = red
 check(library._shader_signatures(instanced) != red_signature, "Instanced draws warm a distinct graphics path")
 instanced.free()
 var blue := StandardMaterial3D.new()
 blue.albedo_color = Color.BLUE
 mesh.material_override = blue
 check(library._shader_signatures(mesh) == red_signature, "Different uniform colors share a warm-up shader signature")
 check(Manifest.new().material_probe_key(red) == Manifest.new().material_probe_key(blue), "Repeated uniform colors need one theme probe")
 blue.albedo_texture = first
 check(Manifest.new().material_probe_key(red) != Manifest.new().material_probe_key(blue), "Distinct texture bindings keep separate theme probes")
 blue.albedo_texture = null
 blue.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 check(library._shader_signatures(mesh) != red_signature, "Different shader features keep distinct warm-up signatures")
 blue.albedo_texture = first
 var scene := PackedScene.new()
 scene.pack(mesh)
 assets.share(scene)
 var scene_path := "res://test-results/endless-shared-texture-test.res"
 check(ResourceSaver.save(scene, scene_path, ResourceSaver.FLAG_COMPRESS) == OK, "Recipe scene with shared texture saves")
 var loaded_scene: PackedScene = ResourceLoader.load(scene_path, "", ResourceLoader.CACHE_MODE_IGNORE)
 var loaded_mesh: MeshInstance3D = loaded_scene.instantiate()
 check(loaded_mesh.material_override.albedo_texture == shared[0], "Saved scene references the shared external texture")
 loaded_mesh.free()
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_material(blue)
 for vertex: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD]: surface.add_vertex(vertex)
 var triangle := surface.commit()
 var vertices: PackedVector3Array = triangle.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 assets.share(triangle)
 check(triangle.get_surface_count() == 1 and triangle.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == vertices, "Texture sharing preserves ArrayMesh surfaces and vertices")
 var cube := BoxMesh.new()
 var other_cube := BoxMesh.new()
 var shared_meshes: Array = assets.share([cube, other_cube])
 check(shared_meshes[0] is ArrayMesh, "Primitive mesh geometry is calculated offline")
 check(shared_meshes[0] == shared_meshes[1], "Identical primitive meshes share one disk resource")
 check(shared_meshes[0].surface_get_arrays(0) == cube.get_mesh_arrays(), "Baked primitive keeps vertices, normals, UVs and indices")
 var missing := MissingBakeLibrary.new()
 root.add_child(missing)
 missing.paths = ["res://missing-act.tres"]
 missing.request("green_hill", 0)
 while missing.busy: await process_frame
 check(missing.error.contains("Bake Endless.cmd"), "Missing bakes explain the offline authoring action")
 check(missing.fallback_builds == 0 and missing.runtimes.is_empty() and missing.visuals.is_empty(), "Normal startup never silently rebuilds missing bakes")
 missing.free()
 var host := StreamingHost.new()
 var warmer := WarmLibrary.new()
 root.add_child(warmer)
 warmer._game = host
 var renderables: Array[Node] = []
 for i in 3:
  var probe := MeshInstance3D.new()
  probe.mesh = BoxMesh.new()
  var material := StandardMaterial3D.new()
  if i == 1: material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
  if i == 2: material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
  probe.material_override = material
  warmer.add_child(probe)
  renderables.append(probe)
 var warmed := {}
 await warmer._warm_pass(renderables, null, warmed)
 check(warmer.submissions == 3, "Each cold shader feature gets a separate warm-up submission")
 warmer.submissions = 0
 await warmer._warm_pass(renderables, null, warmed)
 check(warmer.submissions == 1 and warmed.size() == 3, "Subsequent recipes reuse warmed features while still drawing every mesh")
 check(renderables.all(func(node: GeometryInstance3D): return node.visible and node.layers == 1 and node.extra_cull_margin == 0.0), "Warm-up restores original visibility, layers and cull margins")
 warmer.free()
 host.free()
 mesh.free()
 library.free()
 root_node.free()
 bird.free()
 print("ENDLESS_CACHE_REGRESSION | checks=%d failures=%d" % [checks, failures])
 quit(1 if failures else 0)
