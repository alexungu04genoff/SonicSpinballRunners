extends RefCounted
## A short sequence of opaque, camera-facing impact cels. All Badniks share
## one mesh per frame. Build them when binding the Act, never on a hit.
const COUNT := 17
static var frames: Array[ArrayMesh] = []
static var below_center := 0.0

static func prepare() -> void:
 if not frames.is_empty(): return
 var paint := StandardMaterial3D.new()
 paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 paint.vertex_color_use_as_albedo = true
 paint.vertex_color_is_srgb = true
 paint.cull_mode = BaseMaterial3D.CULL_DISABLED
 for i in COUNT:
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  surface.set_material(paint)
  _draw(surface, (i + .4) / COUNT)
  surface.index()
  var mesh := surface.commit()
  below_center = maxf(below_center, -mesh.get_aabb().position.y)
  frames.append(mesh)

static func frame(progress: float) -> ArrayMesh:
 return frames[clampi(int(progress * COUNT), 0, COUNT - 1)]

# Pointed stars, sparks and screws use the same gradient fan.
# Depth separates their overlapping edges without alpha sorting.
static func _fan(surface: SurfaceTool, at: Vector2, size: Vector2, depth: float,
    core: Color, rim: Color, angle: float, count: int, notch := 1.0) -> void:
 if size.x < .03 or size.y < .03: return
 var start := Vector3(at.x, at.y, depth)
 var previous := Vector2(size.x, 0).rotated(angle)
 for i in range(1, count + 1):
  var point := Vector2.from_angle(i * TAU / count) * size
  point = point.rotated(angle) * (notch if i % 2 else 1.0)
  surface.set_color(core)
  surface.add_vertex(start)
  surface.set_color(rim)
  surface.add_vertex(start + Vector3(point.x, point.y, 0))
  surface.add_vertex(start + Vector3(previous.x, previous.y, 0))
  previous = point

# An open winding key and four tumbling screws share the same opaque cel.
static func _key(surface: SurfaceTool, at: Vector2, angle: float, size: float) -> void:
 var gold := Color("ffb311")
 var bright := Color("ffe854")
 _fan(surface, at+Vector2(0,-6).rotated(angle)*size, Vector2(2.4,8)*size, 3.1, bright, gold, angle, 4)
 for side: float in [-1,1]:
  var center := at + Vector2(side*4.8,0).rotated(angle)*size
  for i in 8:
   var a := Vector2.from_angle(angle+i*TAU/8) * size
   var b := Vector2.from_angle(angle+(i+1)*TAU/8) * size
   surface.set_color(bright if a.y > .0 else gold)
   for point: Vector2 in [a*5.8, a*3.1, b*5.8, b*5.8, a*3.1, b*3.1]:
    surface.add_vertex(Vector3(center.x+point.x,center.y+point.y,3.2))

static func _draw(s: SurfaceTool, t: float) -> void:
 var flare := (13.0 + 29.0 * smoothstep(0,.2,t)) * (1.0 - smoothstep(.18,.73,t))
 _fan(s, Vector2.ZERO, Vector2(1.09,.92)*flare, 1, Color("ff7c20"), Color("f33535"), .23, 16, .43)
 _fan(s, Vector2.ZERO, Vector2.ONE*flare*.75, 2, Color.WHITE, Color("fff3a0"), .23, 16, .42)
 var travel := 1.0 - pow(1.0-t, 2.45)
 var size := 1.0 - smoothstep(.68,1.0,t)
 _key(s,Vector2(9*t,14 + travel*40 - 16*t*t),.37-t*1.14,size)
 for i in 4:
  var direction := Vector2.from_angle(i*PI*.5+.63)
  var at := direction * (10+travel*39) + Vector2(0,14*t-25*t*t)
  var angle := i + t * (8.5 if i%2 else -7.5)
  var radius := Vector2(5.3,4.6+.9*sin(angle)) * size
  _fan(s,at,radius,3.4,Color("729cd0"),Color("314676"),angle,6)
  _fan(s,at+Vector2(-.5,1.2)*size,radius*.92,3.5,Color("e9ffff"),Color("a7c7ed"),angle,6)
  _fan(s,at+Vector2(-.5,1.2)*size,Vector2(3.2,1.1)*size,3.6,Color("274267"),Color("39547c"),angle,4)
