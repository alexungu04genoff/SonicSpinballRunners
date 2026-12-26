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
