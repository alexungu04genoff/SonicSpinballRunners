extends Control
## The outer control stays on its hit rectangle. Only the artwork floats.
const PrintFace = preload("res://card.gd")
const INK := Color("0a162b")
const PAPER := Color("e6f1ff")
const AQUA := Color("70e1ff")
const GOLD := Color("ffda45")

var app
var face: Control
var shadow: Control
var portrait: Control
var film: ShaderMaterial
var finish_name: String
var resting_tint := Color.WHITE
var in_hand := false
var highlighted := false
var lift := 0.0
var tilt := Vector2.ZERO
var target_tilt := Vector2.ZERO
var phase := 0.0

func setup(host, copy: Dictionary, member, lit: bool):
	app=host
	var buddy=app.catalog[copy.id]
	var stats=buddy.stats
	finish_name=app.finish_name(copy)
	in_hand=member==null
	if in_hand and not lit:
		resting_tint=Color(.62,.67,.79)
		modulate=resting_tint
	pivot_offset=size*.5
	shadow=app.box(self,1,6,146,204,Color("030d2399"),15)
	face=app.box(self,0,0,146,204,INK,14)
	face.pivot_offset=pivot_offset
	if lit:
		var edge=app.style(AQUA,14)
		edge.shadow_color=Color(AQUA,.5)
		edge.shadow_size=9
		face.add_theme_stylebox_override("panel",edge)
	app.box(face,3,3,140,198,PAPER if not lit else Color.WHITE,11)
	var tint=Color(buddy.accent)
	app.box(face,6,6,134,144,tint,10)
	app.box(face,12,10,122,122,tint.lightened(.27),61)
	app.box(face,16,14,114,114,tint.darkened(.13),57)
	app.box(face,19,17,108,108,tint.lightened(.14),54)
	film=PrintFace.foil_material(copy.finish)
	if film:
		var sheen=app.place(face,ColorRect.new(),0,0,146,204)
		sheen.material=film
		phase=sin(float(buddy.number)*1.6)*.56
		film.set_shader_parameter("lamp",Vector3(0,0,phase))
	portrait=app.portrait(face,copy.id,12,9,122)
	app.box(face,5,131,136,68,INK,9)
	app.box(face,39,164,68,2,Color("365479"),1)
	app.txt(face,buddy.name,7,132,132,30,17,Color.WHITE)
	var status=stats.ability if in_hand else "READY" if lit else "SHIELD" if member.shield else "REST"
	app.txt(face,status,39,168,68,28,14,AQUA if lit else GOLD)
	if in_hand:
		if lit and app.scenario!="tutorial":
			app.box(face,47,-8,81,27,INK,12)
			app.txt(face,"PLAY",47,-8,81,27,16,AQUA)
		app.stat(face,"energy",stats.cost,17,17,55)
	elif member.shield:
		app.picture(face,"ui_shield",-6,-6,48,48)
	app.stat(face,"attack",stats.atk,17,185,54)
	app.stat(face,"health",stats.hp if in_hand else member.hp,129,186,52)
	set_process(film!=null and not app.data.reduced)

func track(pointer_position: Vector2):
	# Pointer and hit testing use the same board space. Keyboard picks stay level.
	var local := get_transform().affine_inverse()*pointer_position
	target_tilt=(local/size*2-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)

func highlight(active: bool):
	if active==highlighted: return
	highlighted=active
	if not active: target_tilt=Vector2.ZERO
	modulate=Color.WHITE if active else resting_tint
	# Raised hands cover the selection outline. The aiming path stays above the board.
	z_index=(3 if in_hand else 1) if active else 0
	if not app.data.reduced: set_process(true)

func _process(delta):
	if app.data.reduced or is_instance_valid(app.overlay) or not get_window().has_focus():
		lift=0.0
		tilt=Vector2.ZERO
		if app.data.reduced: set_process(false)
	else:
		var ease_in := 1.0-exp(-17.0*delta)
		tilt=tilt.lerp(target_tilt if highlighted else Vector2.ZERO,ease_in)
		lift=lerpf(lift,1.0 if highlighted else 0.0,ease_in)
		if not highlighted and lift<.001:
			lift=0.0
			tilt=Vector2.ZERO
			if not film: set_process(false)
		phase=fmod(phase+delta*(.85+lift),TAU*10)
	var rise=lift*((16.0 if in_hand else 5.0)+1.4*sin(phase*2))
	face.position.y=-rise
	face.rotation=tilt.x*.045
	face.scale=Vector2(cos(.21*tilt.x),cos(.17*tilt.y))*(1.0+lift*(.08 if in_hand else .035))
	portrait.position=Vector2(12,9)+tilt*4
	shadow.position=Vector2(1,6+rise*.35)-tilt*4
	if film: film.set_shader_parameter("lamp",Vector3(tilt.x,tilt.y,phase))
