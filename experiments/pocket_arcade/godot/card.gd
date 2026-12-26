extends Control
## Artwork is a separate, unshaded layer. Foil only affects the printed field.
const INK=Color("0c1842")
const GOLD=Color("ffcf34")
const PAPER=Color("fff7df")
const FAMILIES={"circuit":"1354b7","shift":"eb4551","coast":"079fac","wave":"493ec8","lunar":"181947"}
const TIER={"Common":"72f6b6","Rare":"59d8ff","Epic":"e29cff","Legendary":"ffda4e"}
const FILM = """
shader_type canvas_item;
uniform float angle = 0.0;
uniform float power = 0.45;
uniform float spectral = 1.0;
uniform float grade = 0.0;
void fragment() {
	vec2 cell=floor(UV*vec2(11.,13.));
	float facet=fract(sin(dot(cell,vec2(21.3,17.4)))*4571.3);
	float d=UV.x+.43*UV.y+.05*facet+angle;
	vec3 prism=.53+.47*cos(6.283*(d*1.52+vec3(0.,.666,.333)));
	float light=pow(abs(cos(3.14*(d-.44))),12.);
	vec3 material=mix(vec3(1.,.86,.51),prism,spectral);
	if (grade == 1.) {
		float bands=.5+.5*cos(24.*(UV.x+.7*UV.y+angle*.4));
		material=mix(vec3(.58,.8,1.),prism,.15+.42*bands);
	}
	if (grade == 2.) {
		material=.54+.5*cos(6.283*(d*1.82+vec3(0.,.666,.333)));
		light+=.2*pow(abs(sin((UV.x-UV.y)*80.)),24.);
	}
	if (grade == 3.) {
		float orbit=length((UV-vec2(.5,.4))*vec2(1.,1.4));
		float engraving=pow(abs(cos(74.*orbit+angle*3.)),14.);
		material=mix(vec3(.1,.04,.3),vec3(.99,.74,.24),engraving);
		light*=.65;
	}
	COLOR=vec4(material+light*.64,power*(.54+.23*facet+light*.42));
}
"""
static var foil_shader: Shader
var app
var stock: Control
var copy: Dictionary
var back=false
var film: ShaderMaterial
var hover=false
var tilt=Vector2.ZERO
var shadow: Control
var portrait: Control
var art_origin: Vector2
var base_scale: Vector2
var start_angle=0.0

func setup(host,c):
	app=host
	copy=c
	back=c.get("back",false)
	pivot_offset=size/2
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	render()
	set_process(not app.data.reduced and size.x>140)

func _process(delta):
	if not is_visible_in_tree() or not get_window().has_focus(): return
	var pos=get_local_mouse_position()/size
	var over=pos.x>0 and pos.y>0 and pos.x<1 and pos.y<1
	if not over and not hover and tilt==Vector2.ZERO: return
	hover=over
	tilt=tilt.lerp(pos*2-Vector2.ONE if over else Vector2.ZERO,1.0-exp(-15.0*delta))
	if not over and tilt.length_squared()<.00001: tilt=Vector2.ZERO
	var yaw=tilt.x*.36
	var pitch=-tilt.y*.28
	var scale_factor=size.x/630.0
	stock.scale=Vector2(cos(yaw),cos(pitch))*scale_factor
	stock.skew=-atan2(sin(yaw)*sin(pitch),cos(pitch))
	shadow.position=Vector2(3,14)-tilt*24
	if is_instance_valid(portrait): portrait.position=art_origin+tilt*21
	if is_instance_valid(film): film.set_shader_parameter("angle",tilt.dot(Vector2(.4,.16)))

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

func render():
	if is_instance_valid(stock): stock.queue_free()
	film=null
	stock=app.place(self,Control.new(),0,0,630,880)
	stock.scale=Vector2.ONE*size.x/630
	stock.pivot_offset=stock.size*.5
	stock.position=size*.5-stock.pivot_offset
	shadow=app.box(stock,3,14,630,880,Color("06102ca8"),33)
	app.box(stock,0,6,630,880,Color("b1aac3"),30)
	app.box(stock,0,0,630,880,Color("fff7dc"),30)
	app.box(stock,6,6,618,868,INK,26)
	if back:
		app.box(stock,17,17,596,846,GOLD,22)
		app.box(stock,22,22,586,836,Color("1543b8"),21)
		for y in range(10):
			for x in range(7):
				if (x+y)%2: app.box(stock,34+x*80,39+y*80,80,80,Color("09277a66"),1)
		app.picture(stock,"ui_star_medallion",43,167,545,545)
		app.picture(stock,"ui_ring",165,288,300,300)
		stamp("POCKET",42,298,546,143,108)
		stamp("ARCADE",43,405,544,141,108,GOLD)
		stamp("B U D D Y    C A R D S",34,746,562,68,31)
		return
	var c=app.catalog[copy.id]
	var family=copy.get("family","circuit")
	var special=copy.get("finish","standard")
	var full=copy.get("layout")=="full_art"
	var tint=Color(FAMILIES.get(family,"1252b2"))
	if special=="secret": tint=Color("240e49")
	app.box(stock,16,16,598,848,GOLD if special=="metallic" else tint,21)
	app.box(stock,23,23,584,834,tint,16)
	var bg=app.box(stock,29,30,572,793 if full else 535,tint,16)
	bg.clip_contents=true
	if family=="coast": app.picture(bg,"ui_sky",0,0,572,570,true)
	app.picture(bg,"ui_result_pattern",-10,82,700,221,true).modulate=Color(1,1,1,.48)
	var emblem=app.picture(bg,"ui_star_medallion",18,46,536,536)
	emblem.modulate=Color(1,1,1,.55)
	if special!="standard":
		if not foil_shader:
			foil_shader=Shader.new()
			foil_shader.code=FILM
		film=ShaderMaterial.new()
		film.shader=foil_shader
		film.set_shader_parameter("power",.86 if special in ["rainbow","secret"] else .42 if special=="metallic" else .65)
		film.set_shader_parameter("grade",float(["metallic","holographic","rainbow","secret"].find(special)))
		film.set_shader_parameter("spectral",0.0 if special=="metallic" else 1.0)
		var sheen=app.place(bg,ColorRect.new(),0,0,572,bg.size.y)
		sheen.material=film
	var art_size=503 if full else 412
	portrait=app.portrait(stock,c.id,(630-art_size)*.5,72 if full else 104,art_size)
	art_origin=portrait.position
	stamp("NO. %03d"%c.number,36,32,175,59,32)
	stamp(c.rarity.to_upper(),337,32,246,59,30,Color(TIER[c.rarity]))
	app.box(stock,29,553,572,250,Color("0b153edb") if full else PAPER,15)
	app.box(stock,44,509,542,102,INK,20).rotation_degrees=-2
	stamp(c.name.to_upper(),53,496,524,109,66,GOLD).rotation_degrees=-2
	var stats=c.stats
	app.txt(stock,"%d EN   •   %d ATK   •   %d HP"%[stats.cost,stats.atk,stats.hp],50,615,530,61,34,GOLD if full else INK)
	app.txt(stock,stats.ability+"   /   "+stats.text,55,680,520,98,28,PAPER if full else INK)
	stamp(app.finish_name(copy).to_upper(),35,800,560,55,28)
