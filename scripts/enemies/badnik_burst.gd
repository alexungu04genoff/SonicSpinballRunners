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

# Pointed stars, tapered sparks and smoke lobes use the same gradient fan.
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

static func _draw(s: SurfaceTool, t: float) -> void:
 var warm := Color("fff7a4")
 var fire := Color("ff9826")
 var red := Color("dc3820")
 var hot := 1.0 - smoothstep(.19, .68, t)
 var flare := (11.0 + 26.0 * smoothstep(0, .23, t)) * hot
 # Stagger the puffs and leave an open center as the smoke rises.
 for i in 6:
  var a := i * TAU / 6 + .18 + .19 * sin(4*i)
  var age := clampf((t - .06 - .034 * (i % 3)) / (.75 + .09 * (i % 2)), 0, 1)
  var life := sin(PI * age)
  var p := Vector2.from_angle(a) * (10 + (18 + 5*cos(3*i)) * age) + Vector2(0,16) * age * age
  var size := Vector2.ONE * (13 + 3 * (i % 2)) * life
  var smoke := smoothstep(.32, .64, age)
  var shade := red.lerp(Color("323045"), smoke)
  var light := warm.lerp(Color("aea0a1"), smoke)
  _fan(s, p, size, i * .24, fire.lerp(Color("64596d"), smoke), shade, a, 9)
  _fan(s, p + size * Vector2(-.14,.18), size * .72, i * .24 + .12, light, fire.lerp(Color("766c82"), smoke), a, 8)
  _fan(s, p + size * Vector2(.42,.54), size * .46, i * .24 + .18, light, shade, a, 7)
 # Hot impact and a short secondary flash.
 _fan(s, Vector2.ZERO, Vector2(1.08,.94)*flare, 2, fire, red, .25, 16, .43)
 _fan(s, Vector2.ZERO, Vector2.ONE*flare*.81, 2.2, Color.WHITE, Color("ffcd24"), .25, 16, .39)
 _fan(s, Vector2.ZERO, Vector2(.48,.65)*flare, 2.4, Color.WHITE, warm, -.18, 8, .36)
 # Sparks travel beyond the fireball. The last glints disappear individually.
 for i in 9:
  var a := i * TAU / 9 + .09 * (i % 3)
  var axis := Vector2.from_angle(a)
  var distance := (38 + (i*7)%17) * (1.0 - pow(1.0-t, 3))
  var travel := axis * distance - Vector2(0,16) * t * t
  var trail := smoothstep(.0,.11,t) * (1.0 - smoothstep(.19,.62,t))
  _fan(s, travel, Vector2(12,2.1)*trail, 3, warm, fire, a, 4)
  var glint := sin(PI*clampf((t-.18-.034*(i%4))/.74,0,1))
  _fan(s, travel, Vector2(3.2,5.1)*glint, 3.2, Color.WHITE, Color("ffd455"), t*2.7+a, 8, .23)
  if i % 2 == 0:
   var chip := travel.rotated(.25) * .81 - Vector2(0, 9) * t*t
   _fan(s, chip, Vector2(3.1, 4.9)*glint, 3.4, Color("b8e4ed"), Color("292b46"), a+t*8, 5)
