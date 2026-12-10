class_name SoftShadow
extends Node2D
## A soft shadow on the ground under someone (a band member): a flat ellipse
## with a darker core, fainter at night (the light comes from the lamps then)
## and when they're in the air. Add it as the first child, so it draws behind
## their sprite. `follow`: copy that node's y (the map lowers the sprite to
## the pavement). Also draws shadows for others (ellipse(), for pedestrians,
## NPCs and vehicles, inside their own _draw).

const DAY_ALPHA := 0.42
const NIGHT_ALPHA := 0.18
const SEGMENTS := 14

@export var width := 16.0                   ## world px across
var follow: Node2D
var body: CharacterBody2D                   # in the air: fainter

var _alpha := -1.0


## Strength of a shadow right now (day / night).
static func strength() -> float:
	return lerpf(DAY_ALPHA, NIGHT_ALPHA, WorldDayCycle.night_now)


## Draw a soft shadow `w` wide centred on `at` into `ci` (its own coordinates).
static func ellipse(ci: CanvasItem, at: Vector2, w: float, alpha := -1.0) -> void:
	var a := strength() if alpha < 0.0 else alpha
	if a <= 0.01:
		return
	_disc(ci, at, w * 0.5, w * 0.11, Color(0.05, 0.06, 0.1, a * 0.55))
	_disc(ci, at, w * 0.34, w * 0.07, Color(0.05, 0.06, 0.1, a * 0.7))


static func _disc(ci: CanvasItem, at: Vector2, rx: float, ry: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in SEGMENTS:
		var t := TAU * float(i) / float(SEGMENTS)
		pts.append(at + Vector2(cos(t) * rx, sin(t) * ry))
	ci.draw_colored_polygon(pts, c)


func _process(_delta: float) -> void:
	if follow:
		position.y = follow.position.y
	var a := strength()
	if body and not body.is_on_floor():
		a *= 0.45
	if body and not body.visible:
		a = 0.0
	if absf(a - _alpha) > 0.005:
		_alpha = a
		queue_redraw()


func _draw() -> void:
	if _alpha > 0.0:
		ellipse(self, Vector2(0, 1), width, _alpha)
