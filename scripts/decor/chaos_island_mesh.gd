extends RefCounted
## Flat-shaded volcanic strata and cut stonework, grouped by shared finish.
var finishes: Dictionary
var surfaces := {}

func _init(palette: Dictionary) -> void:
 finishes = palette

func triangle(key: String, a: Vector3, b: Vector3, c: Vector3, outward: Vector3, uva: Vector2, uvb: Vector2, uvc: Vector2) -> void:
 var normal := (c-a).cross(b-a).normalized()
 if normal.is_zero_approx(): return
 if not surfaces.has(key):
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  surface.set_material(finishes[key])
  surfaces[key] = surface
 var s: SurfaceTool = surfaces[key]
 if normal.dot(outward) < 0:
  var swap := c
  c = b
  b = swap
  var swap_uv := uvc
  uvc = uvb
  uvb = swap_uv
  normal = -normal
 for i in 3:
  s.set_normal(normal)
  s.set_uv([uva,uvb,uvc][i])
  s.add_vertex([a,b,c][i])

func face(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
 triangle(key,a,b,c,outward,Vector2(0,1),Vector2(1,1),Vector2(1,0))
 triangle(key,a,c,d,outward,Vector2(0,1),Vector2(1,0),Vector2(0,0))

func join_rings(key: String, lower: PackedVector3Array, upper: PackedVector3Array, center: Vector3, cap_normal: Vector3, caps := true) -> void:
 var roof := Vector3.ZERO
 var foot := Vector3.ZERO
 for i in upper.size():
  roof += upper[i]/upper.size()
  foot += lower[i]/lower.size()
 for i in lower.size():
  var j := (i+1)%lower.size()
  var outside := (lower[i]+upper[j])*.5-center
  face(key,lower[i],lower[j],upper[j],upper[i],outside)
  if caps:
   triangle(key,roof,upper[i],upper[j],cap_normal,Vector2(.5,.5),Vector2(0,1),Vector2(1,1))
   triangle(key,foot,lower[j],lower[i],-cap_normal,Vector2(.5,.5),Vector2(1,0),Vector2(0,0))

func block(key: String, center: Vector3, size: Vector3, rotation := Basis.IDENTITY, crown := .94) -> void:
 # Unequal clipped corners are characteristic of the Ancients' masonry.
 var outline := [Vector2(-.39,-.5),Vector2(.38,-.5),Vector2(.5,-.35),Vector2(.5,.34),
  Vector2(.35,.5),Vector2(-.42,.5),Vector2(-.5,.40),Vector2(-.5,-.31)]
 var lower := PackedVector3Array()
 var upper := PackedVector3Array()
 for point: Vector2 in outline:
  var p := Vector3(point.x*size.x,0,point.y*size.z)
  lower.append(center+rotation*(p-Vector3.UP*size.y*.5))
  upper.append(center+rotation*(p*crown+Vector3.UP*size.y*.5))
 join_rings(key,lower,upper,center,rotation.y)

func cylinder(key: String, a: Vector3, b: Vector3, bottom: float, top: float, sides := 8, ratio := 1.0, phase := 0.0) -> void:
 var axis := (b-a).normalized()
 var x := Vector3.RIGHT.slide(axis)
 if x.length_squared() < .001: x = Vector3.BACK.slide(axis)
 x = x.normalized()
 var z := x.cross(axis).normalized()
 var lower := PackedVector3Array()
 var upper := PackedVector3Array()
 for i in sides:
  var angle := TAU*i/sides+phase
  var offset := x*cos(angle)+z*sin(angle)*ratio
  lower.append(a+bottom*offset)
  upper.append(b+top*offset)
 join_rings(key,lower,upper,(a+b)*.5,axis)

func beam(key: String, a: Vector3, b: Vector3, width: float, depth: float) -> void:
 block(key,(a+b)*.5,Vector3(width,a.distance_to(b),depth),Basis(Quaternion(Vector3.UP,(b-a).normalized())),1.)

func band(key: String, center: Vector3, outer: float, inner: float, depth: float, rotation := Basis.IDENTITY, sides := 16) -> void:
 # Annular portal or pool rim. The opening is real at every viewing angle.
 for i in sides:
  var u := Vector3(cos(TAU*i/sides),sin(TAU*i/sides),0)
  var v := Vector3(cos(TAU*(i+1)/sides),sin(TAU*(i+1)/sides),0)
  var front := Vector3.BACK*depth*.5
  var p := PackedVector3Array()
  for point: Vector3 in [u*outer+front,v*outer+front,v*inner+front,u*inner+front,
    u*outer-front,v*outer-front,v*inner-front,u*inner-front]:
   p.append(center+rotation*point)
  face(key,p[0],p[1],p[2],p[3],rotation.z)
  face(key,p[4],p[5],p[6],p[7],-rotation.z)
  face(key,p[0],p[1],p[5],p[4],rotation*(u+v))
  face(key,p[3],p[2],p[6],p[7],-(rotation*(u+v)))

func finish(label: String) -> ArrayMesh:
 var mesh := ArrayMesh.new()
 for s: SurfaceTool in surfaces.values():
  s.index()
  s.commit(mesh)
 mesh.resource_name = "Chaos Island " + label
 return mesh
