extends RefCounted
## Assemble the three shared landmark roles at authored cell scale. Only the
## outer anchor receives slot yaw and mirroring. The source prop stays uniform,
## so the same model can still be used full size in a background district.

static func place(parent: Node3D, prop: Node3D, size: float, at: Vector3) -> void:
 prop.position = at
 prop.scale *= size
 parent.add_child(prop)

static func mount(prop: Node3D, size: float, material: Material = null, circular := false, offset := Vector3.ZERO) -> Node3D:
 var anchor := Node3D.new()
 anchor.name = prop.name
 if material != null:
  var base := MeshInstance3D.new()
  base.name = "Foundation"
  if circular:
   var drum := CylinderMesh.new()
   drum.radial_segments = 12
   drum.rings = 0
   drum.bottom_radius = .82
   drum.top_radius = .77
   drum.height = .10
   base.mesh = drum
  else:
   var slab := BoxMesh.new()
   slab.size = Vector3(3.0,.10,.95)
   base.mesh = slab
  base.material_override = material
  base.position.y = .05
  anchor.add_child(base)
  offset.y += .096
 place(anchor, prop, size, offset)
 return anchor
