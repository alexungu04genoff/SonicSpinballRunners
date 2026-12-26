extends Control
## Artwork is keyed by the catalogue entry, including on previously saved prints.
## Draw in one 572 x 535 window for the binder, booster, inspector and table.
const GOLD := Color("ffdb6b")
const PEARL := Color("fff7db")
const CENTER := Vector2(286,263)
var design: Dictionary
var tier: String
var sky: Color
var light: Color
var dark: Color
var mid: Color
var accent: Color

func _init(buddy: Dictionary):
	design=buddy.design
	tier=buddy.rarity
	sky=Color(design.sky)
	light=Color(design.horizon)
	accent=Color(buddy.accent)
	dark=sky.lerp(Color("060b27"),.67)
	mid=sky.lerp(light,.36)
	mouse_filter=MOUSE_FILTER_IGNORE

func _draw():
	draw_set_transform(Vector2.ZERO,0,size/Vector2(572,535))
	_fade(0,350,sky,light)
	_fade(350,535,light,mid)
	if tier=="Legendary" or tier=="Epic":
		_rays(CENTER,Color(light.lightened(.5),.17),24 if tier=="Legendary" else 14)
	if design.setting in ["orbit","castle","ruins","temple","cathedral","grid","grotto","foundry"]:
		_stars()
	_sky_detail()
	match design.setting:
		"orbit": _orbit()
		"meadow","forest","pond": _garden()
		"sky","airfield": _flight()
		"coast","harbor": _waterfront()
		"city","factory","bridge","foundry": _skyline()
		"castle","citadel","palace": _castle()
		"grotto","dunes","ruins","temple": _antiquity()
		"grid","track": _arcade()
		"stage","parade": _stage()
		"cathedral": _cathedral()
		_: push_error("Unknown Buddy setting: "+design.setting)
	_foreground()
	_fade(0,114,Color(dark,.88),Color(dark,0))
	_fade(388,506,Color(dark,0),Color(dark,.75))

func _fade(y1,y2,top,bottom):
	draw_polygon([Vector2(0,y1),Vector2(572,y1),Vector2(572,y2),Vector2(0,y2)],[top,top,bottom,bottom])

func _poly(coords,ink):
	var points=PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(points,ink)

func _bar(x,y,w,h,ink):
	draw_rect(Rect2(x,y,w,h),ink)

func _line(x,y,xx,yy,ink,w=3):
	draw_line(Vector2(x,y),Vector2(xx,yy),ink,w,true)

func _disc(x,y,r,ink):
	draw_circle(Vector2(x,y),r,ink,true,-1,true)

func _ring(pos,r,ink,w=3):
	draw_arc(pos,r,0,TAU,72,ink,w,true)

func _rays(pos,ink,count):
	for i in count:
		var step=TAU/count
		var point=Vector2.from_angle(i*step-.18)*690
		draw_colored_polygon([pos,pos+point,pos+point.rotated(step*.38)],ink)

func _star(x,y,r,ink=PEARL):
	var at=Vector2(x,y)
	var points=PackedVector2Array()
	for i in 8:
		points.append(at+Vector2.from_angle(PI*i/4)*(r if i%2==0 else r*.26))
	draw_colored_polygon(points,ink)

func _stars():
	for i in 31:
		_disc((i*137)%556+8,(i*i*31)%251+60,1.3+i%3,Color(PEARL,.78))
	for s in [[64,122,12],[509,210,14],[441,88,7],[135,257,8],[33,324,9]]:
		_star(s[0],s[1],s[2])

func _cloud(x,y,r,ink):
	_disc(x,y,r,ink)
	_disc(x+r,y+r*.38,r*.62,ink)
	_disc(x-r,y+r*.55,r*.45,ink)
	_bar(x-r*1.45,y+r*.55,r*3.1,r*.48,ink)

func _sun(x,y,r):
	_disc(x,y,r*1.43,Color(PEARL,.09))
	_disc(x,y,r*1.18,Color(PEARL,.17))
	_disc(x,y,r,PEARL)
	_disc(x,y,r*.89,GOLD)

func _moon(x,y,r):
	_disc(x,y,r*1.25,Color(PEARL,.13))
	_disc(x,y,r,PEARL)
	_disc(x+r*.34,y-r*.19,r*.84,mid)
	_star(x+7,y-14,16)

func _sky_detail():
	match design.motif:
		"sun": _sun(448,155,64)
		"moon": _moon(109,172,78)
		"clouds","birds","flowers","leaves":
			_cloud(48,170,49,light.lightened(.6))
			_cloud(491,139,32,PEARL)
			if design.motif=="birds":
				for p in [Vector2(72,113),Vector2(122,145),Vector2(457,220)]:
					draw_polyline([p+Vector2(-20,-8),p,p+Vector2(19,-12)],dark,5,true)
		"comets","speed":
			for i in 7:
				var y=114+i*64
				_line(-5,y,577,y-(287 if design.motif=="comets" else 168),Color(PEARL,.55),2+(i%3)*3)
			if design.motif=="comets":
				_star(105,190,23)
				_star(481,131,18)
		"planet","eclipse":
			var at=Vector2(437,181)
			_disc(at.x,at.y,99,Color(PEARL,.15))
			_disc(at.x,at.y,82,PEARL)
			if design.motif=="eclipse":
				_disc(at.x+3,at.y-6,79,dark)
				_star(475,253,27)
			else:
				_disc(at.x-9,at.y+6,76,mid)
				_line(319,245,565,125,PEARL,11)
				_line(349,242,556,143,GOLD,4)
		"rays","dawn":
			_rays(Vector2(130,191),Color(PEARL,.28),18)
			_sun(130,191,82)
		"spell":
			_moon(458,152,86)
			_rays(Vector2(458,152),Color(PEARL,.09),16)
		"rainbow":
			for i in 5:
				draw_arc(Vector2(286,348),290-14*i,PI,TAU,64,Color(["ff6378","ffb851","fff79a","86efbe","a898fa"][i]),15,true)
			_cloud(50,220,43,Color("fff3dc"))
			_cloud(510,236,55,Color("fffafa"))
		"signal","rings":
			var center=Vector2(480,165) if design.motif=="signal" else CENTER
			for i in 4:
				_ring(center,38+i*42 if design.motif=="signal" else 178+i*32,Color(PEARL,.54),3+(i%2)*4)
			_star(center.x,center.y,24)
		"pixels","checks":
			for i in 16:
				for j in 3:
					if (i+j)%2==0:
						var y=191-i*6+j*38 if design.motif=="checks" else 87+(i*91+j*121)%249
						_bar(i*38,y,38,38,Color(PEARL,.2+j*.065))
		"aurora":
			for i in 6:
				_poly([i*89,0,i*89+54,0,i*97-70,246+i*17,i*96-114,194+i*11],Color(light,.42))
		"flags":
			for i in 10:
				var x=i*59
				_poly([x,91,x+54,91,x+26,142],GOLD if i%2 else PEARL)
		"balloon":
			_disc(471,151,62,Color("e92f57"))
			for radius in [38,18]:
				var points=PackedVector2Array()
				for i in 32: points.append(Vector2(471,151)+Vector2.from_angle(TAU*i/32)*Vector2(radius,62))
				draw_colored_polygon(points,GOLD if radius==38 else Color("ff4b64"))
			for x in [455,487]: _line(x,209,x,227,dark,4)
			_bar(451,225,40,28,dark)
		"stars","notes","snow","embers","gears","crown","crystals":
			if design.motif in ["stars","snow"]: _stars()
			elif design.motif=="crown": _sun(286,206,171)
			else: _rays(CENTER,Color(light,.16),13)
		_: push_error("Unknown Buddy motif: "+design.motif)

func _orbit():
	_disc(238,1152,817,Color(light,.56))
	_disc(238,1152,805,PEARL)
	_disc(238,1152,799,mid)
	_disc(216,1165,784,dark)
	_line(19,396,76,372,PEARL,4)
	_star(77,372,14)

func _hills(y,ink):
	_poly([-8,y+7,68,y-57,161,y-11,218,y-46,308,y+29,451,y-45,485,y-21,576,y-68,576,536,-8,536],ink)

func _garden():
	var green=mid.lerp(Color("49b861"),.69)
	if design.motif in ["snow","eclipse","moon","leaves"]: green=mid
	_hills(312,light.lerp(green,.6))
	_disc(17,543,238,green)
	_disc(536,545,223,green)
	_disc(86,548,184,green.darkened(.27))
	_disc(412,580,207,green.darkened(.32))
	if design.setting=="forest":
		for x in [19,102,466,551]:
			var y=165 if x==19 or x==551 else 254
			_bar(x-8,y,16,244,dark)
			for i in 3:
				var r=79-i*12
				var h=y+112-52*i
				_poly([x-r,h+69,x,h-53,x+r,h+69],dark.lerp(green,.3+i*.16))
				if design.motif=="snow": _poly([x-r*.65,h+23,x,h-53,x+r*.65,h+23],PEARL)
	if design.setting=="pond" or design.motif=="rainbow":
		_fade(380,535,light,sky)
		for i in 8:
			_bar((i*157)%451,389+i*13,91-i*5,4,Color(PEARL,.72))
		if design.setting=="pond":
			for x in [52,113,488,525]:
				_line(x,450,x+9,327+x%46,dark,5)
				_line(x+8,346+x%46,x+11,311+x%46,Color("864537"),13)
		else:
			_cloud(18,328,53,PEARL)
			_cloud(550,340,65,light.lightened(.8))

func _flight():
	for p in [[10,208,55],[142,243,29],[484,249,50],[571,206,29]]:
		_cloud(p[0],p[1],p[2],light.lightened(.62))
	if design.setting=="sky":
		_cloud(30,436,121,light)
		_cloud(523,403,92,light)
		_cloud(56,449,82,PEARL)
		_cloud(571,479,114,PEARL)
		return
	_hills(346,mid)
	# Tower, glazed observation deck and a runway with approach lights.
	_bar(67,235,41,173,dark)
	_bar(94,235,14,173,sky)
	_line(87,208,87,122,dark,5)
	_disc(87,122,7,Color("ff5042"))
	_poly([26,191,150,191,124,254,51,254],dark)
	_poly([38,201,138,201,124,229,50,229],light)
	for x in [68,104]: _line(x,200,x,230,dark,5)
	_bar(22,183,131,9,PEARL)
	_bar(0,386,572,149,sky)
	_poly([3,479,510,367,570,367,175,499],dark)
	for i in 5: _line(51+i*103,387,51+i*103,389,GOLD,9)
	_line(0,465,501,366,PEARL,5)

func _waterfront():
	_hills(305,mid)
	_fade(305,535,Color("119ead").lerp(light,.25),dark)
	for i in 12:
		_bar((i*177)%498,316+i*12,103-i*4,4,Color(PEARL,.67))
	if design.setting=="coast":
		_poly([-12,494,23,254,88,121,52,264,28,494],dark)
		for angle in [-2.84,-1.74,-.64,.15,.91,2.77]:
			var crown=Vector2(78,135)
			var tip=Vector2.from_angle(angle)*110
			var side=tip.orthogonal()*.22
			draw_colored_polygon([crown,crown+tip*.46+side,crown+tip+Vector2(0,23),crown+tip*.42-side*.53],dark)
		_poly([0,386,160,441,370,451,572,381,572,535,0,535],PEARL)
		_poly([0,400,160,455,370,463,572,395,572,535,0,535],GOLD)
	else:
		# A listing galleon and the closer rigging on the opposite edge.
		_poly([5,295,164,309,134,342,36,334],dark)
		_line(87,136,77,316,dark,7)
		_poly([88,137,156,165,86,174],dark)
		_poly([80,176,68,282,13,276],PEARL)
		_poly([95,195,149,283,88,287],PEARL)
		_line(555,23,529,455,dark,19)
		for i in 4: _line(541,190+i*41,432,414+i*22,dark,4)
		_poly([426,438,572,370,572,535,393,535],dark)

func _skyline():
	for row in 2:
		for i in 13:
			var x=i*49-12-row*13
			var y=149+(i*79+row*34)%113+row*104
			var col=mid.lerp(dark,.28+row*.54)
			_bar(x,y,47,502-y,col)
			_bar(x,y,11,490-y,col.lightened(.13))
			for j in 4:
				_bar(x+17,y+12+j*23,22,6,Color(light,.65))
			if design.setting in ["factory","foundry"] and i%2==0:
				_bar(x+14,y-67,22,68,col)
				_bar(x+11,y-67,28,8,light)
				_bar(x+14,y-49,22,7,sky)
	if design.setting=="bridge":
		for x in [57,468]:
			for offset in [0,36]:
				_bar(x+offset,96,17,334,dark)
				_bar(x+offset,96,5,334,Color("f05235"))
				_disc(x+offset+6,91,5,PEARL)
			for i in 5: _bar(x,121+i*59,49,12,dark)
			for i in 6: _line(x+8,137+i*29,x+176,374+i*7,GOLD,3)
		_poly([0,305,572,401,572,535,0,535],dark)
		_line(0,334,572,414,GOLD,9)
		_line(0,399,572,433,PEARL,5)
	elif design.setting=="foundry":
		for pos in [Vector2(74,203),Vector2(492,370),Vector2(31,426),Vector2(552,93)]:
			var r=92 if pos.x>50 and pos.x<540 else 54
			for i in 12:
				var p=Vector2.from_angle(PI*i/6)
				draw_line(pos+p*r*.77,pos+p*r*1.14,GOLD,round(r*.24),true)
			_ring(pos,r*.78,GOLD,r*.24)
			_ring(pos,r*.65,dark,r*.09)
			for i in 6: draw_line(pos,pos+Vector2.from_angle(PI*i/3)*r*.69,GOLD,8,true)
			_ring(pos,r*.23,PEARL,8)
	else:
		_poly([0,432,572,350,572,535,0,535],dark)
		_line(0,432,572,350,light,9)
		for i in 11: _bar(i*57,444-i*8,33,8,mid)

func _castle():
	var palace=design.setting=="palace"
	var empire=design.setting=="citadel"
	_hills(275,mid)
	for info in [[11,194,41],[144,237,51],[398,212,59],[549,168,42],[71,116,69],[494,193,78]]:
		var x=info[0]
		var y=info[1]
		var w=info[2]
		var col=dark if w>60 else dark.lerp(mid,.53)
		_bar(x-w*.5,y+85,w,386-y,col)
		_bar(x+6,y+85,w*.5-6,356-y,col.lightened(.11))
		if palace:
			_disc(x,y+81,w*.68,col)
			_poly([x-w*.64,y+69,x,y+11,x+w*.64,y+69],col)
			_disc(x,y+6,7,GOLD)
		else:
			_poly([x-w*.65,y+97,x,y-4,x+w*.65,y+97],col)
			_poly([x,y-4,x+w*.6,y+91,x+9,y+91],col.lerp(light,.44))
		_bar(x-w*.66,y+95,w*1.32,10,col)
		_bar(x-w*.66,y+98,w*1.32,3,light)
		for k in 3:
			for dx in [-.27,.05]:
				_bar(x+w*dx,y+117+k*42,w*.14,21,GOLD if empire or k%2==0 else PEARL)
		if empire or design.motif in ["flags","dawn"]:
			_line(x,y-38,x,y+12,dark,5)
			_poly([x,y-38,x+54,y-30,x+37,y-21,x+50,y-10,x,y-18],GOLD if empire else Color("de2256"))
	_bar(0,403,572,132,dark)
	for i in 12: _bar(i*49,379,28,26,dark)
	_bar(0,411,572,6,light)
	if empire:
		for x in [41,469]:
			_poly([x,142,x+64,142,x+64,327,x+32,368,x,327],Color("bd1836"))
			_poly([x+32,174,x+53,230,x+32,285,x+11,230],GOLD)

func _antiquity():
	_hills(266,mid)
	_hills(356,mid.darkened(.22))
	if design.setting=="dunes":
		_poly([0,359,97,177,223,352],sky)
		_poly([97,177,125,347,223,352],light)
		_poly([0,333,299,424,572,304,572,535,0,535],light)
		_poly([0,414,362,363,572,415,572,535,0,535],mid)
	elif design.setting=="grotto":
		for x in [0,77,431,524]:
			var y=142+x%135
			_poly([x-17,0,x+60,0,x+6,y],dark)
			_poly([x-34,500,x+19,217+x%128,x+69,500],dark)
		_poly([0,391,260,478,572,396,572,535,0,535],dark)
	else:
		var temple=design.setting=="temple"
		for info in [[104,246],[434,218],[11,130],[497,159]]:
			var x=info[0]
			var y=info[1]
			var stone=PEARL if temple else dark
			_bar(x,y,60,510-y,stone)
			_bar(x+37,y,23,510-y,stone.lerp(mid,.5))
			_bar(x-8,y,76,15,stone)
			_bar(x-4,y+19,68,6,GOLD if temple else mid)
			_bar(x+9,y+39,7,250,stone.lerp(mid,.56))
			if not temple:
				_poly([x+25,y+58,x+43,y+89,x+25,y+120,x+7,y+89],light)
		if temple:
			_cloud(28,424,91,PEARL)
			_cloud(533,443,77,PEARL)
		else:
			for i in 3: _bar(i*81,403+i*13,572,12,mid)

func _arcade():
	if design.setting=="grid":
		_fade(302,535,dark,mid)
		for i in range(-9,10): _line(286+i*31,302,286+i*104,535,light,3)
		for y in [302,315,335,365,407,470]: _bar(0,y,572,3,light)
		for x in [0,458]:
			for i in 4: _bar(x,188+i*17,114-i*14,7,Color(PEARL,.68))
	else:
		for i in 15:
			var y=262+(i*39)%87
			_bar(i*39,y,36,456-y,sky.darkened(.32))
			_bar(i*39+6,y+9,13,6,light)
		draw_arc(CENTER,211,PI,TAU,92,GOLD,14,true)
		draw_arc(CENTER,219,PI,TAU,92,PEARL,4,true)
		_poly([0,374,572,277,572,535,0,535],dark)
		_line(0,376,572,279,light,7)
		for i in 16:
			_bar(i*38,389-i*6.45,19,19,PEARL)
			_bar(i*38+19,405-i*6.45,19,19,PEARL)
		_line(0,444,572,347,GOLD,9)

func _stage():
	var parade=design.setting=="parade"
	for x in [0,420]:
		_poly([x,2,x+152,2,377,479,181,479],Color(PEARL,.18))
	for i in 6:
		var x=[0,39,78,450,489,528][i]
		var y=205 if i in [2,3] else 119
		_poly([x,0,x+45,0,x+45,y,x+22,y+34,x,y],Color("c42644") if i%2 else dark)
		_poly([x,y-12,x+22,y+20,x+45,y-12,x+45,y,x+22,y+34,x,y],GOLD)
		_star(x+22,y-45,17)
	if parade:
		for i in 5: _line(0,304+i*16,572,239+i*16,PEARL,3)
	_bar(0,415,572,120,dark)
	_bar(0,415,572,7,GOLD)
	for i in 19: _disc(3+i*32,439,7,PEARL)

func _cathedral():
	for i in 24:
		var angle=TAU*i/24
		var point=Vector2.from_angle(angle)*311
		var ink=[Color("0c3fd5"),Color("53f7fc"),PEARL,Color("0690f8")][i%4]
		draw_colored_polygon([CENTER,CENTER+point,CENTER+point.rotated(TAU/24)],Color(ink,.52))
		draw_line(CENTER,CENTER+point,GOLD,4,true)
	for r in [159,240,278]: _ring(CENTER,r,GOLD,6)
	for i in 12:
		var p=CENTER+Vector2.from_angle(TAU*(i+.5)/12)*199
		_ring(p,42,PEARL,4)
		_star(p.x,p.y,25)
	for x in [0,530]:
		_bar(x,0,42,535,dark)
		_bar(x+17,0,7,535,GOLD)

func _foreground():
	match design.motif:
		"flowers","leaves":
			for i in 9:
				var x=[12,51,80,113,139,446,475,512,553][i]
				var y=361+(i*32)%67
				if design.motif=="flowers":
					for j in 5:
						var p=Vector2(x,y)+Vector2.from_angle(TAU*j/5)*13
						_disc(p.x,p.y,11,PEARL)
					_disc(x,y,10,GOLD)
				else:
					_poly([x-21,y+12,x-8,y-9,x+19,y-17,x+7,y+6],GOLD)
		"notes":
			for p in [Vector2(70,314),Vector2(494,246),Vector2(530,378),Vector2(132,157)]:
				_disc(p.x,p.y,17,dark)
				_disc(p.x,p.y,12,GOLD)
				_line(p.x+10,p.y,p.x+10,p.y-52,GOLD,8)
				_line(p.x+10,p.y-52,p.x+31,p.y-40,GOLD,8)
		"crystals":
			for x in [9,71,134,446,485,563]:
				var y=215+x%97
				_poly([x-36,y+59,x,y,x+41,y+48,x+16,463,x-30,473],light)
				_poly([x,y,x+41,y+48,x+16,463],accent)
				_poly([x,y,x-36,y+59,x-30,473],Color(PEARL,.65))
		"snow","embers":
			for i in 31:
				var x=(i*173)%572
				var y=(i*113)%402+81
				if design.motif=="snow": _disc(x,y,3+i%5,PEARL)
				else: _poly([x,y,x+14,y-23,x+8,y+5,x-7,y+14],GOLD)
		"spell":
			# Concentric runes and loose pages above the towers.
			_ring(CENTER,211,Color("fff1a1"),5)
			_ring(CENTER,224,Color("ffbace"),3)
			for i in 32:
				var p=Vector2.from_angle(TAU*i/32)
				draw_line(CENTER+p*199,CENTER+p*218,GOLD,3,true)
				if i%4==0:
					_star(286+p.x*222,263+p.y*222,18)
			for at in [Vector2(102,325),Vector2(493,380),Vector2(40,138)]:
				var x=at.x
				var y=at.y
				_poly([x-23,y-16,x+10,y-31,x+23,y+16,x-10,y+31],PEARL)
				for k in 3: _line(x-13,y-8+k*9,x+5,y-16+k*9,sky,2)
		"crown":
			for x in [32,452]:
				_poly([x,199,x+24,233,x+43,176,x+68,233,x+90,199,x+74,269,x+16,269],GOLD)
				_star(x+44,240,16,dark)
	if tier=="Common": return
	var gold=tier=="Legendary"
	var ink=GOLD if gold else Color("f6cbff") if tier=="Epic" else Color("a9fbff")
	if tier in ["Epic","Legendary"]:
		if not design.motif in ["spell","rings"]:
			_ring(CENTER,215,Color(ink,.55),5)
			_ring(CENTER,206,Color(PEARL,.75),2)
		for p in [Vector2(38,254),Vector2(531,151),Vector2(111,389),Vector2(468,394)]:
			_star(p.x,p.y,22,ink)
			_star(p.x,p.y,11)
	_star(124,125,14,ink)
	_star(498,314,16,ink)
