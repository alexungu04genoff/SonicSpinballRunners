extends RefCounted
## The aim preview and the moving ball sample the same path, in board coordinates.

const INK := Color("0a162b")
const ARC_HANDLE := 0.552285 # Cubic Bézier approximation of a quarter circle.

var curve := Curve2D.new()
var bank := false
var relay: Rect2
var bounce_at := 0.0
var across: Vector2
var forward: Vector2
var gutter: Vector2

func _init(source: Rect2, target: Rect2, defended: bool, shield_in_path: bool):
	var origin := source.get_center()
	var goal := target.get_center()
	forward = Vector2(0, signf(goal.y - origin.y))
	across = Vector2(signf(goal.x - origin.x), 0)
	bank = across != Vector2.ZERO
	# Approach the near edge of a defender. Leave the swords or tutorial Ring visible.
	var tip := goal - forward * (target.size.y * .5 + 2.0 if defended else 49.0)
	# Stay clear of the upper row's stats and the lower row's shield badges.
	var y := source.end.y + 18
	if forward.y < 0:
		y = source.position.y + (20 if bank else 2)
		if shield_in_path: y = source.position.y + 55
	var start := Vector2(origin.x, y) + across * 46
	curve.bake_interval = 3.0
	curve.add_point(start)
	if bank:
		relay = Rect2(Vector2(target.position.x, source.position.y), source.size)
		gutter = Vector2((origin.x + goal.x) * .5, y)
		var corner := Vector2(goal.x, y)
		var radius := minf(38, absf(tip.y - y) * .45)
		var entry := corner - across * radius
		var exit := corner + forward * radius
		curve.add_point(entry, Vector2.ZERO, across * radius * ARC_HANDLE)
		curve.add_point(exit, -forward * radius * ARC_HANDLE)
		curve.add_point(tip)
		bounce_at = curve.get_closest_offset(entry.lerp(exit,.5)) / curve.get_baked_length()
	else:
		curve.add_point(tip)

func point_at(fraction: float) -> Vector2:
	return curve.sample_baked(curve.get_baked_length() * clampf(fraction,0,1))

func draw_flight(canvas: Control, color: Color, progress: float):
	# The solid aim arrow gives way to a short wake on the same curve.
	# Sample by length so short straight shots stay as sharp as long banks.
	var length=curve.get_baked_length()
	var distance=progress*length
	var head=point_at(progress)
	var tint=color if not bank or progress>=bounce_at else Color("70e1ff")
	canvas.draw_polyline(curve.get_baked_points(),Color(INK,.56),7,true)
	canvas.draw_polyline(curve.get_baked_points(),Color(color,.7),3,true)
	var tail=minf(80.0,distance)
	if tail>0:
		for i in 12:
			var t=float(i+1)/12
			var at=curve.sample_baked(distance-tail*(1.0-t))
			canvas.draw_circle(at,2+11*t,Color(tint,.08+.74*t),true,-1,true)
	canvas.draw_circle(head,23,Color(tint,.23),true,-1,true)
	canvas.draw_circle(head,18,INK,true,-1,true)
	canvas.draw_circle(head,15,tint,true,-1,true)
	var spin=distance*.054
	canvas.draw_arc(head,10,spin,spin+3.9,24,Color.WHITE,4,true)
	canvas.draw_circle(head+Vector2(-3,-4),4,Color.WHITE,true,-1,true)

func draw(canvas: Control, color: Color):
	var line := curve.get_baked_points()
	if bank:
		var edge := StyleBoxFlat.new()
		edge.draw_center = false
		edge.set_corner_radius_all(18)
		edge.set_border_width_all(3)
		edge.border_color = color
		canvas.draw_style_box(edge, relay.grow(6))
	# Two passes keep the outline continuous where the arrows meet the shaft.
	for width in [14.0, 8.0]:
		var ink := INK if width > 8 else color
		canvas.draw_polyline(line, ink, width, true)
		if bank: _chevron(canvas, gutter + across * 6, across, 11, ink, width)
		_chevron(canvas, line[-1], forward, 16, ink, width)
		canvas.draw_circle(line[0], width * .5 + 4, ink, true, -1, true)

func _chevron(canvas: Control, tip: Vector2, direction: Vector2, span: float, ink: Color, width: float):
	var base := tip - direction * span
	var wing := direction.orthogonal() * span
	canvas.draw_polyline([base + wing, tip, base - wing], ink, width, true)
	for end in [base + wing, base - wing]:
		canvas.draw_circle(end, width * .5, ink, true, -1, true)
