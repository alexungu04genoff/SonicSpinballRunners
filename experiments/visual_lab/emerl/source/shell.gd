extends RefCounted
## Each joint carries one mesh. Profiles run from bottom to top in local space.
## A row gives height, half-width, half-depth and optional forward offset.
const PALE := Color("fbd17a")
const GOLD := Color("f88e07")
const HONEY := Color("d37812")
const BONE := Color("fff3d3")
const LINK := Color("786733")
const DARK := Color("443425")
const SEAM := Color("302328")
const GLASS := Color("36caff")
const BEVEL := Color("ffbd39")

var tool := SurfaceTool.new()

func _init() -> void:
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(parent: Node3D, label: String, origin := Vector3.ZERO) -> MeshInstance3D:
 var part := MeshInstance3D.new()
 part.name = label
 tool.index()
 part.mesh = tool.commit()
 parent.add_child(part)
 part.position = origin
 tool.clear()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 return part

func _vertex(point: Vector3, normal: Vector3, color: Color) -> void:
 tool.set_color(color)
 tool.set_normal(normal)
 tool.add_vertex(point)

# Closed rings are clocked from +Z around Y. Smooth vertex normals give the
# silhouette a continuous ink edge even when the light catches individual faces.
func skin(rows: Array, colors: Array, closed := true) -> void:
 var count: int = rows[0].size()
 var normals := []
 for j in rows.size():
  var row := PackedVector3Array()
  for i in count:
   var left := (i + count - 1) % count if closed else maxi(i - 1, 0)
   var right := (i + 1) % count if closed else mini(i + 1, count - 1)
   var across: Vector3 = rows[j][right] - rows[j][left]
   var along: Vector3 = rows[mini(j+1,rows.size()-1)][i] - rows[maxi(0,j-1)][i]
   row.append(across.cross(along).normalized())
  normals.append(row)
 for j in rows.size() - 1:
  var color: Color = colors[mini(j, colors.size()-1)]
  for i in (count if closed else count-1):
   var k := (i + 1) % count
   _vertex(rows[j][i], normals[j][i], color)
   _vertex(rows[j+1][i], normals[j+1][i], color)
   _vertex(rows[j+1][k], normals[j+1][k], color)
   _vertex(rows[j][i], normals[j][i], color)
   _vertex(rows[j+1][k], normals[j+1][k], color)
   _vertex(rows[j][k], normals[j][k], color)

func loft(profile: Array, colors: Array, sides := 12, at := Vector3.ZERO,
          axes := Basis.IDENTITY, squareness := 1.0) -> void:
 var rows := []
 for ring: Array in profile:
  var row := PackedVector3Array()
  var offset := float(ring[3]) if ring.size() > 3 else 0.0
  for i in sides:
   var theta := TAU * i / sides
   var x := sin(theta)
   var z := cos(theta)
   var p := Vector3(signf(x)*pow(absf(x),squareness)*ring[1], ring[0],
       signf(z)*pow(absf(z),squareness)*ring[2] + offset)
   row.append(at + axes * p)
  rows.append(row)
 skin(rows, colors)
 for end in [0, -1]:
  var edge: PackedVector3Array = rows[end]
  var normal := axes.y * (-1 if end == 0 else 1)
  var color: Color = colors[0] if end == 0 else colors[mini(profile.size()-2, colors.size()-1)]
  for i in range(1, sides-1):
   _vertex(edge[0], normal, color)
   _vertex(edge[i if end == 0 else i+1], normal, color)
   _vertex(edge[i+1 if end == 0 else i], normal, color)

func bearing(at: Vector3, radius: float, color := GOLD, sides := 8) -> void:
 loft([[-.90,.43,.43],[-.36,.96,.96],[.35,.96,.96],[.90,.43,.43]], [color], sides, at, Basis.IDENTITY.scaled(Vector3.ONE*radius))

func disc(at: Vector3, normal: Vector3, radius: float, depth: float, color: Color,
          sides := 12) -> void:
 var axes := Basis(Quaternion(Vector3.UP,normal.normalized()))
 loft([[-.35,.86,.86],[.1,1,1],[.63,1,1],[1,.85,.85]], [SEAM, DARK, color],
     sides, at, axes * Basis.from_scale(Vector3(radius,depth,radius)))
