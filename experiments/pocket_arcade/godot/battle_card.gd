extends Control
## The outer control stays on its hit rectangle. Light and shadow give the card depth.
const PrintFace = preload("res://card.gd")
const INK := Color("0a162b")
const PAPER := Color("e6f1ff")
const AQUA := Color("70e1ff")
## Print the small illustration in the Buddy's own ink. Keeping the color
## mapping on vertices avoids a per-card viewport or a second set of images.
const TINT = """
shader_type canvas_item;
uniform vec3 ink;
void vertex() {
	float value = dot(COLOR.rgb, vec3(.26,.64,.10));
	COLOR.rgb = mix(ink*.73, mix(ink,vec3(1.),.36),value);
}
"""
static var ink_shader: Shader

var app
var face: Control
var backdrop: Control
var rim: Control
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
	shadow=app.box(self,1,5,146,204,Color("030d2399"),15)
	rim=app.box(self,-3,-3,152,210,PAPER,17)
	rim.modulate.a=0
	face=app.box(self,0,0,146,204,Color(PrintFace.TIER[buddy.rarity]),14)
	var tint=Color(buddy.accent)
	app.box(face,4,4,138,196,INK,10)
	backdrop=app.box(face,6,6,134,132,tint,8)
	backdrop.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	var scene=app.place(backdrop,PrintFace.Scenery.new(copy.family),0,0,134,132)
	if not ink_shader:
		ink_shader=Shader.new()
		ink_shader.code=TINT
	var ink=ShaderMaterial.new()
	ink.shader=ink_shader
	ink.set_shader_parameter("ink",Vector3(tint.r,tint.g,tint.b))
	scene.material=ink
	film=PrintFace.foil_material(copy.finish)
	if film:
		var sheen=app.place(face,ColorRect.new(),0,0,146,204)
		sheen.material=film
		phase=sin(float(buddy.number)*1.6)*.56
		film.set_shader_parameter("lamp",Vector3(0,0,phase))
	portrait=app.portrait(face,copy.id,12,9,122)
	app.box(face,4,131,138,69,INK,9)
	PrintFace.rarity_marks(app,face,buddy.rarity,132,27,10,true)
	app.txt(face,buddy.name,7,132,132,30,17,Color.WHITE)
	var status=stats.ability if in_hand else "READY" if lit else "SHIELD" if member.shield else "REST"
	app.txt(face,status,39,168,68,28,14,AQUA if lit else PAPER)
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
	# Pointer and hit testing use the same board space. Only the foil lamp follows it.
	if not film: return
	var local := get_transform().affine_inverse()*pointer_position
	target_tilt=(local/size*2-Vector2.ONE).clamp(-Vector2.ONE,Vector2.ONE)

func highlight(active: bool):
	if active==highlighted: return
	highlighted=active
	if not active: target_tilt=Vector2.ZERO
	modulate=Color.WHITE if active else resting_tint
	# Keep the selected print in front of overlapping cards in a large hand.
	z_index=(3 if in_hand else 1) if active else 0
	if app.data.reduced:
		rim.modulate.a=float(active)
	else:
		set_process(true)

func flash():
	# Give placement and hits a brief highlight without stretching the printed stats.
	face.self_modulate=Color(1.8,1.8,1.8)
	create_tween().tween_property(face,"self_modulate",Color.WHITE,.2)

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
	rim.modulate.a=lift
	shadow.position.y=5+lift*(8 if in_hand else 4)
	if film: film.set_shader_parameter("lamp",Vector3(tilt.x,tilt.y,phase))
