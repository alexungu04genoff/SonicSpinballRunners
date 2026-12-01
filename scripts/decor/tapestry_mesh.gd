extends RefCounted
## Assemble opaque parts into one ArrayMesh with one surface per finish and vertex format.
var materials: Dictionary
var surfaces := {}

func _init(finishes: Dictionary) -> void:
	materials = finishes

func surface(id: String, handmade := false) -> SurfaceTool:
	var key := id + ("/cut" if handmade else "")
	if not surfaces.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(materials[id])
		surfaces[key] = st
	return surfaces[key]

func box(id: String, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var part := BoxMesh.new()
	part.size = size
	surface(id).append_from(part, 0, Transform3D(basis, at))

func rod(id: String, a: Vector3, b: Vector3, foot: float, top: float, sides := 8) -> void:
	var part := CylinderMesh.new()
	part.radial_segments = sides
	part.rings = 0
	part.bottom_radius = foot
	part.top_radius = top
	part.height = a.distance_to(b)
	surface(id).append_from(part, 0, Transform3D(Basis(Quaternion(Vector3.UP, (b-a).normalized())), (a+b)*0.5))

func triangle(id: String, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
	var st := surface(id, true)
	var normal := (c-a).cross(b-a).normalized()
	for pair: Array in [[a,ua], [b,ub], [c,uc]]:
		st.set_normal(normal)
		st.set_uv(pair[1])
		st.add_vertex(pair[0])

## Corners follow the textile clockwise from its upper left.
func sheet(id: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv := Rect2(0,0,1,1)) -> void:
	var tr := Vector2(uv.end.x, uv.position.y)
	var bl := Vector2(uv.position.x, uv.end.y)
	triangle(id,a,b,c,uv.position,tr,uv.end)
	triangle(id,a,c,d,uv.position,uv.end,bl)

func finish(label: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.resource_name = "Tapestry Heights " + label
	for st: SurfaceTool in surfaces.values():
		st.commit(mesh)
	return mesh
