extends Control
## Artwork is a separate, unshaded layer. Foil only affects the printed field and rim.
const INK=Color("0a162b")
const GOLD=Color("ffda45")
const PAPER=Color("e6f1ff")
const FAMILIES={"circuit":"1354b7","shift":"eb4551","coast":"079fac","wave":"493ec8","lunar":"181947"}
const TIER={"Common":"72f6b6","Rare":"59d8ff","Epic":"e29cff","Legendary":"ffda4e"}
const Scenery=preload("res://card_scenery.gd")
const FILM = """
shader_type canvas_item;
uniform vec3 lamp = vec3(0.0);
uniform int grade = 0;
uniform float field_end = 550.0;

vec3 spectrum(float phase) {
	return 0.54 + 0.46 * cos(6.283185 * (phase + vec3(0.0,0.6667,0.3333)));
}

void fragment() {
	// Match the V1 die-cut corners. Two separate masks leave a dark keyline.
	vec2 xy = UV * vec2(630.0,880.0);
	vec2 q = abs(xy - vec2(315.0,440.0)) - vec2(285.0,410.0);
	float inset = 30.0 - length(max(q,vec2(0.0))) - min(max(q.x,q.y),0.0);
	float rim = smoothstep(20.0,22.0,inset) * (1.0 - smoothstep(25.0,27.0,inset));
	float field = smoothstep(26.0,31.0,inset) * (1.0 - smoothstep(field_end-4.0,field_end,xy.y));
	if (rim + field < 0.001) { discard; }

	float phase = lamp.z;
	float angle = dot(lamp.xy,vec2(0.37,0.19));
	float travel = sin(phase);
	float axis = UV.x + (0.42 + lamp.y*0.15)*UV.y;
	float offset = axis - 0.67 + angle - 0.79*travel;
	float beam = 1.0 - smoothstep(0.0,0.15,abs(offset));
	float glint = 1.0 - smoothstep(0.0,0.024,abs(offset+0.12));
	vec2 grid = xy / 84.0;
	vec2 tile = fract(grid);
	float seed = fract(sin(dot(floor(grid),vec2(21.3,17.4))) * 4571.3);
	float facet = fract(seed + step(tile.y,tile.x)*0.43);
	float shift = angle + 0.13*travel;
	float shine = 0.43*beam + 0.38*glint;
	vec3 pigment;
	float opacity;
	if (grade == 0) {
		// Brushed brass with a narrow polished ribbon.
		float roll = 0.5 + 0.5*cos(16.0*(axis+shift));
		pigment = mix(vec3(0.43,0.20,0.05),vec3(1.0,0.89,0.48),roll);
		pigment += vec3(0.10*sin(xy.y*0.56));
		opacity = 0.32;
	} else if (grade == 1) {
		// Holographic foil breaks the same lamp across neighboring facets.
		vec3 shard = spectrum(axis*1.05 + facet*0.48 + shift);
		pigment = mix(vec3(0.63,0.91,1.0),shard,0.64);
		shine += 0.23 * pow(abs(cos(facet*8.2 + shift*12.0)),10.0);
		opacity = 0.20 + 0.18*facet;
	} else if (grade == 2) {
		// Continuous diffraction bands, with a second diagonal groove.
		pigment = spectrum(axis*1.74 + 1.5*shift + 0.04*facet);
		shine += 0.22 * pow(abs(sin((UV.x-UV.y)*53.0+shift*12.0)),12.0);
		opacity = 0.51;
	} else {
		// Secret prints have a gilded eclipse behind the portrait.
		float radius = length((xy - vec2(315.0,302.0))/630.0 + lamp.xy*0.035);
		float etch = pow(abs(cos(84.0*radius + 4.0*shift)),12.0);
		vec3 night = mix(vec3(0.065,0.015,0.24),vec3(0.64,0.13,0.86),facet*0.64);
		pigment = mix(night,vec3(1.0,0.78,0.29),max(etch,rim));
		opacity = 0.54;
		shine *= 0.78;
	}
	if (grade > 0) {
		vec2 star = abs(tile - vec2(0.5));
		float spark = (1.0 - smoothstep(0.0,0.018,star.x*star.y)) * (1.0-smoothstep(0.03,0.36,length(star)));
		shine += spark * pow(max(0.0,cos(seed*35.0+phase*2.7+angle*8.0)),6.0);
	}
	float bevel = rim * (0.20 + 0.45*cos(inset*0.5+0.7));
	// Glints follow the edges. Keep the sky and foreground legible at rest.
	float border = smoothstep(0.20,0.49,abs(UV.x-0.5));
	float print_mask = mix(0.45,1.0,border) * smoothstep(58.0,126.0,xy.y);
	COLOR = vec4(pigment + vec3(shine+bevel),COLOR.a * min(1.0,rim+field*print_mask*(opacity+shine*0.36)));
}
"""
static var foil_shader: Shader

static func rarity_marks(host,parent,rarity,x,y,diameter,vertical=false):
	var count=TIER.keys().find(rarity)+1
	var color=Color(TIER[rarity])
	var marks=host.place(parent,Control.new(),x,y,0,0)
	marks.draw.connect(func():
		for i in count:
			var center=(Vector2.DOWN*i if vertical else Vector2.RIGHT*(i-(count-1)*.5))*diameter*1.14
			for scale_factor in [1.0,.62]:
				var r=diameter*.5*scale_factor
				marks.draw_colored_polygon([center+Vector2.UP*r,center+Vector2.RIGHT*r,center+Vector2.DOWN*r,center+Vector2.LEFT*r],INK if scale_factor==1 else color))

# The battle face and the printed card share a shader, but each copy has its own lamp.
static func foil_material(finish: String, full := false) -> ShaderMaterial:
	var grade := ["metallic","holographic","rainbow","secret"].find(finish)
	if grade < 0:
		return null
	if not foil_shader:
		foil_shader=Shader.new()
		foil_shader.code=FILM
	var material := ShaderMaterial.new()
	material.shader=foil_shader
	material.set_shader_parameter("grade",grade)
	material.set_shader_parameter("field_end",803.0 if full else 550.0)
	return material

var app
var stock: Control
var copy: Dictionary
var back=false
var film: ShaderMaterial
var hover=false
var tilt=Vector2.ZERO
var lift := 0.0
var shadow: Control
var portrait: Control
var border: Control
var scenery: Control
var art_origin: Vector2
var phase := 0.0
var lamp_elapsed := 0.0

func setup(host,c):
	app=host
	copy=c
	back=c.get("back",false)
	pivot_offset=size/2
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	render()
	# Sleeve thumbnails keep a static light. Only larger cards track the lamp.
	set_process(size.x > 140)

func _process(delta):
	if not is_visible_in_tree() or not get_window().has_focus(): return
	if app.data.reduced:
		if not hover and tilt == Vector2.ZERO and lift==0.0: return
		hover = false
		tilt = Vector2.ZERO
		lift = 0.0
		_apply_tilt()
		return
	var pos=get_local_mouse_position()/size
	var over=pos.x>0 and pos.y>0 and pos.x<1 and pos.y<1
	if film:
		lamp_elapsed += delta
		if lamp_elapsed >= 1.0/30.0:
			phase = fmod(phase + minf(lamp_elapsed,0.1)*0.87,TAU*10)
			lamp_elapsed = 0.0
			_update_lamp()
	if not over and not hover and tilt==Vector2.ZERO and lift==0.0: return
	hover=over
	var ease_in := 1.0-exp(-15.0*delta)
	lift=lerpf(lift,1.0 if over else 0.0,ease_in)
	if not over and lift<.001: lift=0.0
	tilt=tilt.lerp(pos*2-Vector2.ONE if over else Vector2.ZERO,ease_in)
	if not over and tilt.length_squared()<.00001: tilt=Vector2.ZERO
	_apply_tilt()

func _update_lamp():
	if film:
		film.set_shader_parameter("lamp",Vector3(tilt.x,tilt.y,phase))

func _apply_tilt():
	var yaw=tilt.x*.36
	var pitch=-tilt.y*.28
	var scale_factor=size.x/630.0*(1.0+.018*lift)
	stock.position.y=size.y*.5-stock.pivot_offset.y-7*lift
	stock.scale=Vector2(cos(yaw),cos(pitch))*scale_factor
	stock.rotation=sin(yaw)*sin(pitch)*0.32
	shadow.position=Vector2(3,14+lift*16)-tilt*24
	if is_instance_valid(portrait):
		var margin=maxf(0,art_origin.y-87)
		portrait.position=art_origin+tilt*Vector2(18,minf(18,margin))
	_update_lamp()

func flip_side():
	back=not back
	render()

func stamp(text,x,y,w,h,sz,tint=Color.WHITE):
	var label=app.txt(stock,text,x,y,w,h,sz,tint)
	label.autowrap_mode=TextServer.AUTOWRAP_OFF
	var width=app.heavy.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	label.add_theme_font_size_override("font_size",int(minf(sz,(w-12)*sz/maxf(1,width))))
	label.add_theme_color_override("font_outline_color",INK)
	label.add_theme_constant_override("outline_size",6)
	return label

# Draw only decorative ink here. Portraits and type stay above the foil.
func _frame(plate,rank,ink,base,full):
	var high=rank>=2
	var gold=rank==3
	var edge=ink.lightened(.5)
	var shade=ink.darkened(.56)
	if rank>0:
		for side in [0,1]:
			var x=12 if side==0 else 618
			plate.draw_line(Vector2(x,61),Vector2(x,818),edge if side==0 else shade,3,true)
			for y in [124,403]:
				var step=1 if side==0 else -1
				var p=Vector2(x+step*17,y)
				var a=Vector2(0,53 if high else 23)
				var b=Vector2(step*(25 if gold else 15),0)
				plate.draw_colored_polygon([p-a,p+b,p+a],ink)
				plate.draw_colored_polygon([p-a,p+b,p],edge)
				if high:
					plate.draw_colored_polygon([p-a*.48,p+b*.56,p+a*.48],base)
	if high:
		for x in [16,614]:
			for y in [17,863]:
				var a=Vector2(92 if x<315 else -92,0)
				var b=Vector2(0,92 if y<440 else -92)
				var p=Vector2(x,y)
				plate.draw_colored_polygon([p,p+a,p+a*.45+b*.19,p+a*.19+b*.45,p+b],ink)
				plate.draw_colored_polygon([p,p+a,p+a*.28+b*.09,p+b],edge)
				plate.draw_colored_polygon([p+a*.05+b*.05,p+a*.47+b*.05,p+a*.05+b*.47],shade)
		plate.draw_line(Vector2(82,792),Vector2(548,792),Color(ink,.55),2)
	# Bevels, inset rules and a gilded title panel distinguish the tiers in silhouette.
	if full: plate.draw_set_transform(Vector2(0,143),0,Vector2(1,.8))
	var shape=PackedVector2Array([Vector2(20,532),Vector2(50,507),Vector2(610,507),Vector2(610,582),Vector2(580,607),Vector2(20,607)])
	plate.draw_colored_polygon(shape,ink if gold else base)
	plate.draw_polyline(shape+PackedVector2Array([shape[0]]),ink if rank else Color("476183"),6 if high else 3,true)
	if gold:
		plate.draw_colored_polygon([Vector2(50,507),Vector2(610,507),Vector2(610,544),Vector2(24,566),Vector2(24,532)],Color("fff1a6"))
		plate.draw_line(Vector2(24,603),Vector2(576,603),shade,5,true)
	elif high:
		plate.draw_line(Vector2(59,515),Vector2(602,515),edge,2,true)
		plate.draw_line(Vector2(27,599),Vector2(574,599),edge,2,true)
	plate.draw_set_transform(Vector2.ZERO)
	var length=39 if full else 81
	for x in [53,577]:
		var dx=1 if x==53 else -1
		plate.draw_line(Vector2(x,824),Vector2(x+dx*length,824),Color(ink,.68),3)
		if high:
			var p=Vector2(x+dx*(length+13),824)
			plate.draw_colored_polygon([p+Vector2.UP*8,p+Vector2.RIGHT*8,p+Vector2.DOWN*8,p+Vector2.LEFT*8],edge)

func render():
	if is_instance_valid(stock): stock.queue_free()
	film=null
	portrait=null
	border=null
	scenery=null
	tilt=Vector2.ZERO
	lift=0.0
	hover=false
	stock=app.place(self,Control.new(),0,0,630,880)
	stock.scale=Vector2.ONE*size.x/630
	stock.pivot_offset=stock.size*.5
	stock.position=size*.5-stock.pivot_offset
	shadow=app.box(stock,3,14,630,880,Color("06102ca8"),33)
	if back:
		app.box(stock,0,6,630,880,Color("b1aac3"),30)
		app.box(stock,0,0,630,880,Color("fff7dc"),30)
		app.box(stock,6,6,618,868,INK,26)
		app.box(stock,17,17,596,846,GOLD,22)
		app.box(stock,22,22,586,836,Color("1543b8"),21)
		for y in range(10):
			for x in range(7):
				if (x+y)%2: app.box(stock,34+x*80,39+y*80,80,80,Color("09277a66"),1)
		app.picture(stock,"ui_star_medallion",43,167,545,545)
		stamp("POCKET",42,298,546,143,108)
		stamp("ARCADE",43,405,544,141,108,GOLD)
		stamp("B U D D Y    C A R D S",34,746,562,68,31)
		return
	var c=app.catalog[copy.id]
	# Old saves keep their edition ink. The subject always supplies the landscape.
	var family=copy.get("family",c.design.family)
	var special=copy.get("finish","standard")
	var full=copy.get("layout")=="full_art"
	var tint=Color(c.design.sky).lerp(Color(FAMILIES[family]),.22)
	if special=="secret": tint=tint.lerp(Color("350861"),.56)
	var rarity_color=Color(TIER[c.rarity])
	var rank=TIER.keys().find(c.rarity)
	var base=INK.lerp(tint,.25)
	var panel=INK.lerp(tint,.36)
	app.box(stock,0,6,630,880,rarity_color.darkened(.5),30)
	app.box(stock,0,0,630,880,INK,30)
	border=app.box(stock,4,4,622,872,rarity_color,27)
	var inset=[14,17,20,22][rank]
	app.box(stock,inset,inset,630-inset*2,880-inset*2,base,17)
	app.box(stock,28,28,574,824,panel,11)
	var window=app.box(stock,19 if full else 29,23 if full else 30,592 if full else 572,592 if full else 535,tint,10)
	window.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	scenery=app.place(window,Scenery.new(c),0,0,window.size.x,window.size.y)
	film=foil_material(special,full)
	if film:
		phase = sin(float(c.number)*1.6)*0.56
		_update_lamp()
		var sheen=app.place(stock,ColorRect.new(),0,0,630,880)
		sheen.material=film
		sheen.modulate.a=.84
	# Fit the actual crop between the serial and title even on tall Full Art prints.
	var width=526 if full else [380,404,420,444][rank]
	var height=456 if full else [369,389,402,409][rank]
	var ratio=float(c.crop[2])/c.crop[3]
	var art_size=Vector2(minf(width,height*ratio),minf(height,width/ratio))
	portrait=app.picture(stock,c.id,(630-art_size.x)*.5,(316 if full else 297)-art_size.y*.5,art_size.x,art_size.y)
	art_origin=portrait.position
	stamp("NO. %03d"%c.number,36,32,175,59,32)
	rarity_marks(app,stock,c.rarity,273,61,24)
	stamp(c.rarity.to_upper(),337,32,246,59,30,Color(TIER[c.rarity]))
	app.box(stock,29,567,572,236,Color(panel,.74 if full else 1.0),15)
	var plate=app.place(stock,Control.new(),0,0,630,880)
	plate.draw.connect(_frame.bind(plate,rank,rarity_color,base,full))
	var title=stamp(c.name.to_upper(),46,532 if full else 499,538,111,56 if full else 66,[PAPER,Color("c3f6ff"),Color("fae3ff"),INK][rank])
	if rank==3: title.add_theme_constant_override("outline_size",0)
	var stats=c.stats
	var baseline=673 if full else 655
	for i in 3:
		app.stat(stock,["energy","attack","health"][i],[stats.cost,stats.atk,stats.hp][i],112+i*174,baseline,72 if full else 80)
		app.txt(stock,["EN","ATK","HP"][i],155+i*174,baseline-29,85,58,30,GOLD,false)
	var ability=app.txt(stock,stats.ability+"   /   "+stats.text,49,705 if full else 692,532,83 if full else 96,29 if full else 30,PAPER)
	ability.add_theme_font_override("font",app.regular)
	stamp(app.finish_name(copy).to_upper(),122,794,386,59,28,rarity_color)
