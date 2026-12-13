class_name SignalShield
extends Node2D
## The Satellite Desk's shield (Chapter D, Basecamp): a dome of signal over the
## camp, Basecamp.shield_radius() each side of the Desk. Raiders stop at its
## edge and chew on it; it flickers when hit, thins as it weakens and is gone
## when it breaks (till dawn). Purely the look: the numbers are the camp's.
## A child of the camp at the Desk; origin = the Desk on the road.

const SEGMENTS := 48
const HEIGHT := 0.42                        # the dome's height, of its radius
const MAX_HEIGHT := 120.0

var camp: Basecamp
var _t := 0.0
var _hit := 0.0
var _r := 0.0                               # the radius as drawn (it grows smoothly)


func _ready() -> void:
	z_index = 5


func hit() -> void:
	_hit = 0.15


func _process(delta: float) -> void:
	_t += delta
	_hit = maxf(_hit - delta, 0.0)
	if camp:
		_r = move_toward(_r, camp.shield_radius(), 120.0 * delta) if _r > 0.0 else camp.shield_radius()
	queue_redraw()


func _draw() -> void:
	if camp == null or _r <= 0.0:
		return
	var h := minf(_r * HEIGHT, MAX_HEIGHT)
	var k := clampf(camp.shield_hp / maxf(camp.shield_max(), 1.0), 0.0, 1.0)
	if not camp.shield_up():
		# broken: a few sparks where the edge was
		for i in 6:
			var a := PI + PI * fposmod(i * 0.37 + _t * 0.05, 1.0)
			var p := Vector2(cos(a) * _r, sin(a) * h)
			if int(_t * 10.0 + i) % 3 == 0:
				draw_rect(Rect2(p, Vector2(2, 1)), Color(StaticPalette.MAGENTA, 0.6))
		return
	var pts := PackedVector2Array()
	for i in SEGMENTS + 1:
		var a := PI + PI * float(i) / SEGMENTS
		pts.append(Vector2(cos(a) * _r, sin(a) * h + 2.0))
	var night := camp.darkness()
	var glow := 0.05 + 0.06 * night + (0.12 if _hit > 0.0 else 0.0)
	var fill := pts.duplicate()
	draw_colored_polygon(fill, Color(StaticPalette.CYAN, glow * (0.5 + 0.5 * k)))
	var flick := 0.75 + 0.25 * sin(_t * 9.0)
	var rim := StaticPalette.HOT if _hit > 0.0 else StaticPalette.CYAN
	# the rim: whole when full, gaps open up as it weakens
	for i in SEGMENTS:
		if k < 0.99 and fposmod(i * 0.618, 1.0) > k + 0.15:
			continue
		draw_line(pts[i], pts[i + 1], Color(rim, (0.25 + 0.45 * night) * flick), 1.0)
	# scan lines drifting up inside it
	for j in 3:
		var y := -fposmod(_t * 14.0 + j * h / 3.0, h)
		var w := _r * sqrt(maxf(1.0 - pow(y / h, 2.0), 0.0))
		draw_line(Vector2(-w, y), Vector2(w, y), Color(StaticPalette.CYAN, 0.06 + 0.06 * night), 1.0)
	# the edges, on the road: where the raiders stop
	for sx in [-1.0, 1.0]:
		draw_rect(Rect2(sx * _r - 1.0, -6.0, 2.0, 6.0), Color(StaticPalette.CYAN, 0.5 * flick))
