extends SceneTree
## Loop and terrain-ramp materials must participate in the existing global ranges.
const Themes := preload("res://scripts/themes/theme_registry.gd")
const Bindings := preload("res://scripts/atmosphere/material_bindings.gd")
var failures := 0
var checks := 0

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(label)

func run() -> void:
 var theme := Themes.create("rooftop_run")
 var style: Dictionary = theme.terrain_track_style()
 var scene := Node3D.new()
 root.add_child(scene)
 var meshes: Array[MeshInstance3D] = []
 for role: String in ["track","crown","wall"]:
  var mesh := MeshInstance3D.new()
  mesh.mesh = BoxMesh.new()
  mesh.material_override = style[role]
  scene.add_child(mesh)
  meshes.append(mesh)
 var bindings := Bindings.new()
 bindings.collect(scene,"rooftop_run")
 bindings.apply_palette({"ranges/enabled":true,"ranges/red/saturation":0.0,
  "ranges/red/brightness":0.5},null,false)
 for index in meshes.size():
  var material: ShaderMaterial = meshes[index].material_override
  check(material != style[["track","crown","wall"][index]],"Controls use a private material copy")
  check(material.get_shader_parameter("atmosphere_ranges_enabled") == true,"Global ranges reach track surface")
  check(material.get_shader_parameter("atmosphere_range_red") == Vector3(0,0,0.5),"Global red desaturation reaches the shader")
 check(meshes[0].material_override == meshes[1].material_override,"Track and crown retain shared material ownership")
 bindings.apply_palette({},null,false)
 check(meshes[0].material_override.get_shader_parameter("atmosphere_ranges_enabled") == false,"Default restores neutral range processing")
 bindings.restore()
 check(meshes[0].material_override == style.track,"Restoring releases the edited material")
 scene.free()
 print("ROOFTOP_TRACK: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
