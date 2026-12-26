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
		"ui_star_medallion": _halo()
		"ui_gift": _cards(unit)
		"ui_trophy": _cup()
		"ui_result_pattern": _checks()
		"ui_sky": _sky()
		"ui_energy": _crystal()
		"ui_attack": _impact()
		"ui_health": _heart()
		"ui_shield": _shield()
		"ui_target": _blades(unit)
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
	var inset := PackedVector2Array([Vector2(0,-31),Vector2(29,0),Vector2(0,31),Vector2(-29,0)])
	var facets := [CYAN,Color("1774dc"),Color("1154ba"),Color("caffff")]
	draw_colored_polygon(rim,Color("309dff"))
	for i in 4:
		draw_colored_polygon([rim[i-1],rim[i],inset[i],inset[i-1]],facets[i])
	_outline(rim)

func _impact():
	var burst := PackedVector2Array()
	for i in 20:
		burst.append(Vector2.UP.rotated(PI*i/10.0)*(33 if i%2 else 49))
	draw_colored_polygon(burst,Color("ff741a"))
	draw_circle(Vector2.ZERO,31,AMBER,true,-1,true)
	for i in range(0,20,2):
		draw_colored_polygon([burst[i-1],burst[i],burst[i+1]],GOLD)
	_outline(burst,5)

func _heart():
	var rim := PackedVector2Array([Vector2(0,-25),Vector2(10,-35),Vector2(22,-38),
		Vector2(33,-35),Vector2(42,-27),Vector2(46,-15),Vector2(45,-5),Vector2(39,7),
		Vector2(0,45),Vector2(-39,7),Vector2(-45,-5),Vector2(-46,-15),Vector2(-42,-27),
		Vector2(-33,-35),Vector2(-22,-38),Vector2(-10,-35)])
	draw_colored_polygon(rim,Color("d81c47"))
	rim[8]=Vector2(0,30)
	draw_colored_polygon(rim,Color("ff5362"))
	rim[8]=Vector2(0,45)
	_outline(rim)
	draw_arc(Vector2(-22,-14),13,3.3,4.87,10,Color("ffd4cc"),6,true)

func _shield():
	var rim := PackedVector2Array([Vector2(0,-44),Vector2(41,-29),Vector2(36,12),
		Vector2(24,30),Vector2(0,45),Vector2(-24,30),Vector2(-36,12),Vector2(-41,-29)])
	draw_colored_polygon(rim,WHITE)
	_outline(rim)
	draw_set_transform(size*.5,0,Vector2.ONE*size.x*.0072)
	draw_colored_polygon(rim,Color("1682cd"))
	draw_colored_polygon(rim.slice(0,5),CYAN)
	draw_polyline([Vector2(-20,-3),Vector2(-5,12),Vector2(20,-15)],INK,10,true)

func _blades(unit: float):
	for side in [-1,1]:
		draw_set_transform(size*.5,side*PI/4,Vector2.ONE*unit)
		var blade := PackedVector2Array([Vector2(0,-57),Vector2(11,-40),Vector2(9,24),
			Vector2(-9,24),Vector2(-11,-40)])
		draw_colored_polygon(blade,GOLD)
		draw_colored_polygon([blade[0],blade[4],blade[3],Vector2(0,24)],Color("fff6bb"))
		_outline(blade,5)
		draw_line(Vector2(0,26),Vector2(0,52),INK,19,true)
		draw_line(Vector2(0,26),Vector2(0,52),CYAN,10,true)
		draw_line(Vector2(-23,26),Vector2(23,26),INK,17,true)
		draw_line(Vector2(-20,26),Vector2(20,26),AMBER,9,true)

func _track(radius: float, width: float):
	draw_arc(Vector2.ZERO,radius,0,TAU,96,INK,width+4,true)
	draw_arc(Vector2.ZERO,radius,-0.56,4.1,84,AMBER,width,true)
	draw_arc(Vector2.ZERO,radius+width*0.13,-0.56,4.1,84,GOLD,width*0.72,true)
	draw_arc(Vector2.ZERO,radius+width*0.35,2.7,3.98,24,Color("fff9b7"),width*0.18,true)
	draw_arc(Vector2.ZERO,radius,4.24,4.89,20,CYAN,width*0.84,true)
	var ball := Vector2.from_angle(5.35)*radius
	draw_circle(ball,width*0.65+1,INK,true,-1,true)
	draw_circle(ball,width*0.64,CYAN,true,-1,true)
	draw_circle(ball-Vector2.ONE*width*0.09,width*0.53,WHITE,true,-1,true)

func _halo():
	draw_circle(Vector2.ZERO,46,BLUE,true,-1,true)
	draw_circle(Vector2.ZERO,39,Color("1975ef"),true,-1,true)
	for i in 12:
		var ray := Vector2.from_angle(TAU*i/12.0)
		draw_colored_polygon([Vector2.ZERO,ray*40,ray.rotated(0.21)*40],Color(1,1,1,0.12))
	draw_arc(Vector2.ZERO,39,0,TAU,96,CYAN,1.3,true)
	_track(45,5)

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
