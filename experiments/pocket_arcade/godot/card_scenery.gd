extends Control
## Five printed illustrations. Geometry lives in the same 572-unit window on
## hand cards, album thumbnails and full-size prints. No animation or RNG.
var family: String

func _init(design: String):
	family=design
	mouse_filter=MOUSE_FILTER_IGNORE

func _draw():
	draw_set_transform(Vector2.ZERO,0,Vector2(size.x/572.0,size.y/535.0))
	match family:
		"shift": _shift()
		"coast": _coast()
		"wave": _wave()
		"lunar": _lunar()
		_: _circuit()

func _fade(y1,y2,top,bottom):
	var a=Color(top)
	var b=Color(bottom)
	draw_polygon([Vector2(0,y1),Vector2(572,y1),Vector2(572,y2),Vector2(0,y2)],[a,a,b,b])

func _star(x,y,r,color):
	var points=PackedVector2Array()
	for i in 8:
		points.append(Vector2(x,y)+Vector2.from_angle(PI*i/4)*(r if i%2==0 else r*.31))
	draw_colored_polygon(points,Color(color))

func _cloud(x,y,r,color):
	var ink=Color(color)
	draw_circle(Vector2(x,y),r,ink,true,-1,true)
	draw_circle(Vector2(x+r,y+r*.38),r*.62,ink,true,-1,true)
	draw_circle(Vector2(x-r,y+r*.55),r*.45,ink,true,-1,true)
	draw_rect(Rect2(x-r*1.45,y+r*.55,r*3.1,r*.48),ink)

func _circuit():
	_fade(0,535,"14288a","129df8")
	# Floodlit skyline and a banked, checked racing stripe.
	for i in 16:
		var x=i*38-10
		var y=[214,171,241,199,258,208][i%6]
		draw_rect(Rect2(x,y,36,240),Color("1555bd"))
		draw_rect(Rect2(x+3,y,23,240),Color("103ca0"))
		for j in 3: draw_rect(Rect2(x+6,y+9+j*14,13,5),Color("38aff8"))
	var center=Vector2(289,306)
	draw_circle(center,230,Color("1768db"),true,-1,true)
	for arc in [[245,3.32,6.12,5,"77edff"],[226,3.61,5.97,18,"ffad20"],[221,3.61,5.97,9,"ffed68"],[221,3.23,3.54,10,"bbfcff"]]:
		draw_arc(center,arc[0],arc[1],arc[2],100,Color(arc[4]),arc[3],true)
	_star(122,130,24,"fffbd2")
	_star(475,104,12,"9bffff")
	_star(506,134,19,"ffffff")
	_star(60,79,10,"59dfff")
	draw_set_transform(Vector2(0,size.y*391/535),-.18,Vector2(size.x/572.0,size.y/535.0))
	draw_rect(Rect2(-40,-14,700,245),Color("102875"))
	draw_rect(Rect2(-40,-14,700,7),Color("45edff"))
	for i in range(-1,15):
		draw_rect(Rect2(i*44,6,22,22),Color("318beb"))
		draw_rect(Rect2(i*44+22,28,22,22),Color("318beb"))
	draw_rect(Rect2(-40,59,700,12),Color("ffbf23"))

func _shift():
	_fade(0,307,"9f154b","ff8954")
	var sun=Vector2(156,213)
	draw_circle(sun,130,Color("ffe881"),true,-1,true)
	for j in 6: draw_rect(Rect2(24,181+j*21,264,4+j*2),Color("ff7754"))
	for i in 24:
		var y=[234,216,190,204,258,281,258,235,220,248,256,281][i%12]
		draw_rect(Rect2(i*24,y,24,124),Color("d93458"))
		draw_rect(Rect2(i*24,y,24,7),Color("ffb050"))
	_fade(307,535,"621445","c62c56")
	for i in range(-7,8):
		draw_line(Vector2(286+43*i,307),Vector2(286+173*i,535),Color("ff6266"),4,true)
	for y in [307,321,345,381,435,514]: draw_rect(Rect2(0,y,572,4),Color("ff7b5b"))
	for pos in [Vector2(449,114),Vector2(505,173),Vector2(38,99)]:
		draw_rect(Rect2(pos-Vector2(17,5),Vector2(34,10)),Color("fff3b1"))
		draw_rect(Rect2(pos-Vector2(5,17),Vector2(10,34)),Color("fff3b1"))

func _coast():
	_fade(0,291,"057aba","78f7ed")
	draw_circle(Vector2(446,161),74,Color("fff6ad"),true,-1,true)
	draw_circle(Vector2(446,161),62,Color("ffd05c"),true,-1,true)
	_cloud(48,180,51,"dbfffa")
	_cloud(530,177,30,"f3fffb")
	draw_colored_polygon([Vector2(300,293),Vector2(471,239),Vector2(503,247),Vector2(546,219),Vector2(593,239),Vector2(593,293)],Color("239ea6"))
	_fade(291,535,"0676ac","00eac5")
	for i in 10:
		var x=[459,421,454,396,432][i%5]
		draw_rect(Rect2(x,294+12*i,85-i*4,5),Color("aefff0"))
	# A leaning palm on the edge keeps the center clear for the Buddy.
	draw_colored_polygon([Vector2(-12,504),Vector2(23,254),Vector2(88,121),Vector2(52,264),Vector2(28,504)],Color("085570"))
	var crown=Vector2(78,135)
	for angle in [-2.84,-1.74,-.64,.15,.91,2.77]:
		var tip=Vector2.from_angle(angle)*110
		var side=tip.orthogonal()*.22
		draw_colored_polygon([crown,crown+tip*.46+side,crown+tip+Vector2(0,23),crown+tip*.42-side*.53],Color("076e77"))
	draw_colored_polygon([Vector2(0,420),Vector2(160,455),Vector2(370,451),Vector2(572,397),Vector2(572,535),Vector2(0,535)],Color("dffff3"))
	draw_colored_polygon([Vector2(0,431),Vector2(160,469),Vector2(370,464),Vector2(572,409),Vector2(572,535),Vector2(0,535)],Color("efbb60"))

func _wave():
	_fade(0,455,"392ab2","fd98ca")
	for y in [226,245]:
		draw_line(Vector2(-4,y),Vector2(490,y-270),Color("c4e7ff"),5,true)
	_cloud(15,351,95,"baa6fe")
	_cloud(502,315,120,"beaaff")
	_cloud(66,364,71,"ffe2f2")
	_cloud(536,368,73,"ffddf7")
	draw_rect(Rect2(0,438,572,97),Color("ffddf7"))
	# Hot-air balloon with a striped envelope and a hanging basket.
	var center=Vector2(481,149)
	draw_line(center+Vector2(-21,45),center+Vector2(-8,77),Color("431e79"),4,true)
	draw_line(center+Vector2(21,45),center+Vector2(8,77),Color("431e79"),4,true)
	draw_rect(Rect2(469,224,24,17),Color("5c318b"))
	draw_circle(center,56,Color("ff607e"),true,-1,true)
	for band in [32,15]:
		var points=PackedVector2Array()
		for i in 36: points.append(center+Vector2.from_angle(TAU*i/36)*Vector2(band,56))
		draw_colored_polygon(points,Color("ffe69a" if band==32 else "ff607e"))
	_star(48,132,22,"ffffed")
	_star(106,82,12,"ffffed")
	_star(540,249,14,"ffe6ec")

func _lunar():
	_fade(0,395,"0b1546","7448bc")
	for i in 31:
		draw_circle(Vector2((i*137)%562+5,(i*i*31)%257+58),2+i%3,Color("bedaff"),true,-1,true)
	var moon=Vector2(132,168)
	draw_circle(moon,102,Color("8564df"),true,-1,true)
	draw_circle(moon,91,Color("e2dafe"),true,-1,true)
	draw_circle(moon+Vector2(32,-9),78,Color("a793f2"),true,-1,true)
	_star(481,121,25,"fff5c8")
	_star(534,186,14,"d4ffff")
	_star(53,278,18,"ffffff")
	_fade(386,535,"9f6be9","392a8d")
	for i in 10:
		var x=i*63-12
		var y=[323,276,360,350,375,290,245,325,242,202][i]
		draw_rect(Rect2(x,y,46,412-y),Color("25205c"))
		draw_rect(Rect2(x+31,y,15,412-y),Color("433086"))
		draw_rect(Rect2(x-5,y,56,13),Color("8261cc"))
		draw_rect(Rect2(x-5,y,56,4),Color("f1bdff"))
		draw_rect(Rect2(x+9,y+29,6,30),Color("ffcc80"))
