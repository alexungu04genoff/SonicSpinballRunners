extends Control

# The icons share a 100-unit square. The two printed backgrounds fill any size.
const INK := Color("0a162b")
const BLUE := Color("124bc3")
const CYAN := Color("70e1ff")
const GOLD := Color("ffda45")
const AMBER := Color("ff9c18")
const WHITE := Color.WHITE

var key: String:
	set(value):
		key = value
		queue_redraw()

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw():
	var unit := minf(size.x,size.y)/100.0
	if unit <= 0:
		return
	draw_set_transform(size*0.5,0,Vector2.ONE*unit)
	match key:
		"ui_ring": _track(38,15)
		"ui_score": draw_arc(Vector2.ZERO,37,0,TAU,64,GOLD,14,true)
		"ui_star_medallion": _halo(unit)
		"ui_gift": _cards(unit)
		"ui_trophy": _cup()
		"ui_result_pattern": _checks()
		"ui_sky": _sky()
		"ui_energy": _crystal()
		"ui_attack": _spin()
		"ui_health": _heart()
		"ui_shield": _shield()
		"ui_target": _blades()
		"ui_add":
			draw_colored_polygon([Vector2(-9,-42),Vector2(9,-42),Vector2(9,-9),Vector2(42,-9),
				Vector2(42,9),Vector2(9,9),Vector2(9,42),Vector2(-9,42),
				Vector2(-9,9),Vector2(-42,9),Vector2(-42,-9),Vector2(-9,-9)],WHITE)

# Keep the three stat silhouettes distinct even with the numerals covered.
func _outline(points: PackedVector2Array, width := 6.0):
	points.append(points[0])
	draw_polyline(points,INK,width,true)

func _crystal():
	var rim := PackedVector2Array([Vector2(0,-47),Vector2(45,0),Vector2(0,47),Vector2(-45,0)])
	draw_colored_polygon(rim,CYAN)
	_outline(rim)

func _spin():
	# Three swept quills curl around a solid center for the attack number.
	var rim := PackedVector2Array()
	var tip := Vector2(-24,-43)
	var root := Vector2(0,-29)
	for i in 3:
		var turn := TAU*i/3.0
		for j in 8:
			var point := root.bezier_interpolate(Vector2(-4,-37),Vector2(-14,-42),tip,j/8.0)
			rim.append(point.rotated(turn))
		for j in 20:
			var point := tip.bezier_interpolate(Vector2(18,-52),Vector2(53,-15),root.rotated(TAU/3.0),j/20.0)
			rim.append(point.rotated(turn))
	draw_colored_polygon(rim,CYAN)
	_outline(rim,5)

func _heart():
	var rim := PackedVector2Array([Vector2(0,-25),Vector2(10,-35),Vector2(22,-38),
		Vector2(33,-35),Vector2(42,-27),Vector2(46,-15),Vector2(45,-5),Vector2(39,7),
		Vector2(0,45),Vector2(-39,7),Vector2(-45,-5),Vector2(-46,-15),Vector2(-42,-27),
		Vector2(-33,-35),Vector2(-22,-38),Vector2(-10,-35)])
	draw_colored_polygon(rim,Color("ff7181"))
	_outline(rim)

func _shield():
	var rim := PackedVector2Array([Vector2(0,-44),Vector2(41,-29),Vector2(36,12),
		Vector2(24,30),Vector2(0,45),Vector2(-24,30),Vector2(-36,12),Vector2(-41,-29)])
	draw_colored_polygon(rim,CYAN)
	_outline(rim)
	draw_polyline([Vector2(-20,-3),Vector2(-5,12),Vector2(20,-15)],INK,9,true)

func _blades():
	# One silhouette keeps the crossing the same opacity as the blades.
	var half := PackedVector2Array([Vector2(27,-41),Vector2(42,-44),Vector2(39,-29),
		Vector2(12,-2),Vector2(23,9),Vector2(31,1),Vector2(38,8),Vector2(26,20),
		Vector2(41,35),Vector2(32,44),Vector2(17,29),Vector2(8,38),Vector2(1,31),Vector2(9,23)])
	var edge := PackedVector2Array([Vector2(0,-14)])
	edge.append_array(half)
	edge.append(Vector2(0,14))
	half.reverse()
	for p in half: edge.append(Vector2(-p.x,p.y))
	draw_colored_polygon(edge,WHITE)

func _track(radius: float, width: float, unit := 1.0):
	radius *= unit
	width *= unit
	var steps := 192 if unit>1 else 96
	draw_arc(Vector2.ZERO,radius,PI*.5,PI*2.5,steps,INK,width+4*unit,true)
	draw_arc(Vector2.ZERO,radius,-0.56,4.1,steps,AMBER,width,true)
	draw_arc(Vector2.ZERO,radius+width*0.13,-0.56,4.1,steps,GOLD,width*0.72,true)
	draw_arc(Vector2.ZERO,radius+width*0.35,2.7,3.98,48,Color("fff9b7"),width*0.18,true)
	draw_arc(Vector2.ZERO,radius,4.24,4.89,32,CYAN,width*0.84,true)
	var ball := Vector2.from_angle(5.35)*radius
	draw_circle(ball,width*0.65+unit,INK,true,-1,true)
	draw_circle(ball,width*0.64,CYAN,true,-1,true)
	draw_circle(ball-Vector2.ONE*width*0.09,width*0.53,WHITE,true,-1,true)

func _halo(unit: float):
	# Scale the geometry, not the antialias fringe of the small menu icon.
	draw_set_transform(size*.5)
	draw_circle(Vector2.ZERO,46*unit,BLUE,true,-1,true)
	draw_circle(Vector2.ZERO,39*unit,Color("1975ef"),true,-1,true)
	for i in 12:
		var ray := Vector2.from_angle(TAU*i/12.0)*40*unit
		draw_colored_polygon([Vector2.ZERO,ray,ray.rotated(0.21)],Color(1,1,1,0.12))
	draw_arc(Vector2.ZERO,39*unit,PI*.5,PI*2.5,192,CYAN,1.3*unit,true)
	_track(45,5,unit)

func _cards(unit: float):
	for side in [-1,1,0]:
		var center := Vector2(17*side,abs(side)*3-2)
		draw_set_transform(size*0.5+center*unit,side*0.32,Vector2.ONE*unit)
		for i in 4:
			var shape := StyleBoxFlat.new()
			shape.bg_color = [INK,WHITE,BLUE,Color("1975ef")][i]
			shape.set_corner_radius_all(5-i)
			draw_style_box(shape,Rect2(-23,-32,46,64).grow(-2*i))
		for sign_y in [-1,1]:
			draw_line(Vector2(-12,21*sign_y),Vector2(12,21*sign_y),CYAN,2,true)
		_track(11,3.8)

func _cup():
	for side in [-1,1]:
		var center := Vector2(28*side,-17)
		var start: float = -PI*0.5*side
		draw_arc(center,16,start,start+PI,32,INK,10,true)
		draw_arc(center,16,start,start+PI,32,GOLD,5,true)
	draw_rect(Rect2(-7,10,14,24),AMBER)
	draw_rect(Rect2(-5,10,6,24),GOLD)
	var bowl := PackedVector2Array([Vector2(-30,-37),Vector2(30,-37),Vector2(23,-1),
		Vector2(9,13),Vector2(-9,13),Vector2(-23,-1)])
	draw_polygon(bowl,PackedColorArray([WHITE,GOLD,AMBER,AMBER,GOLD,GOLD]))
	draw_rect(Rect2(-34,-43,68,9),GOLD)
	draw_rect(Rect2(-34,-43,68,3),WHITE)
	draw_rect(Rect2(-22,29,44,6),GOLD)
	draw_rect(Rect2(-29,35,58,12),INK)
	draw_rect(Rect2(-17,38,34,6),CYAN)
	var star := PackedVector2Array()
	for i in 10:
		star.append(Vector2(0,-14)+Vector2.UP.rotated(PI*i/5.0)*(7 if i%2 else 15))
	draw_colored_polygon(star,BLUE)

func _checks():
	draw_set_transform(Vector2.ZERO)
	var tile := size.y/6
	for y in 6:
		for x in range(y%2,ceili(size.x/tile),2):
			var at := Vector2(x,y)*tile
			draw_rect(Rect2(at,Vector2(minf(tile,size.x-at.x),tile)),Color(1,1,1,0.26))

func _sky():
	draw_set_transform(Vector2.ZERO)
	var top := Vector2(size.x*0.78,0)
	var bottom := Vector2(size.x*0.29,size.y)
	draw_polygon([Vector2.ZERO,top,bottom,Vector2(0,size.y)],PackedColorArray([BLUE,Color("127af9"),CYAN,Color("127af9")]))
	draw_polygon([top,Vector2(size.x,0),size,bottom],PackedColorArray([Color("127af9"),Color("102663"),BLUE,CYAN]))
	draw_line(top,bottom,Color(1,1,1,0.38),size.x*0.011,true)
