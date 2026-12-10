class_name WorldCanalLife
extends Node2D
## Life on the canal in town, in front of us on the water: canal tour boats
## (long, glass-roofed, lit at night), sloops with a few people and a flag,
## rowing boats, each with a wake (a V of foam spreading behind it); ducks and
## swans paddling, leaving ripple rings. Everything floats on the water
## (drawn over it, with its own soft reflection). Only drawn near the camera.
## Origin = the street line; `span` = the canal's world x range.

const WATER_Y := 36.0                       # the waterline, below the street line
const FOAM := Color(0.86, 0.93, 0.95, 0.55)
const RING := Color(0.8, 0.9, 0.95, 0.35)

var span := Vector2(7092, 18706)
var _boats: Array = []                      # [kind, speed (px/s, sign = direction), y below the waterline, phase, colour]
var _birds: Array = []                      # [x, kind (0 duck, 1 swan), count, phase]


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var hulls := [WorldPalette.B2, WorldPalette.R2, WorldPalette.G1, WorldPalette.W0, WorldPalette.T1]
	for i in 9:
		var kind := i % 3                   # 0 tour boat, 1 sloop, 2 rowing boat
		var speed := rng.randf_range(10.0, 18.0) if kind == 0 else (rng.randf_range(14.0, 24.0) if kind == 1 else rng.randf_range(5.0, 9.0))
		_boats.append([kind, speed * (1.0 if i % 2 == 0 else -1.0), rng.randf_range(8.0, 22.0), rng.randf(), hulls[i % hulls.size()]])
	var x := span.x + 200.0
	while x < span.y - 200.0:
		_birds.append([x, 1 if rng.randf() < 0.25 else 0, rng.randi_range(1, 4), rng.randf() * 10.0])
		x += rng.randf_range(260.0, 620.0)


var _clock := [0.0]


func _process(delta: float) -> void:
	if ViewWindow.due(_clock, delta, 30.0):   # slow movers: 30 redraws a second is plenty
		queue_redraw()


func _draw() -> void:
	var win := ViewWindow.range_for(self, 0.4)
	var t := Time.get_ticks_msec() / 1000.0
	var night := WorldDayCycle.night_now
	var length := span.y - span.x
	for i in _birds.size():
		var b: Array = _birds[i]
		var bx: float = b[0] + sin(t * 0.15 + b[3]) * 40.0
		if ViewWindow.overlaps(win, bx - 40.0, 80.0):
			_paddlers(bx, b, t)
	for i in _boats.size():
		var b: Array = _boats[i]
		var travel: float = fposmod(float(b[3]) * length + t * float(b[1]), length + 400.0) - 200.0
		var bx := span.x + travel
		if not ViewWindow.overlaps(win, bx - 120.0, 240.0):
			continue
		var dir := signf(b[1])
		var y: float = WATER_Y + b[2]
		_wake(bx, y, dir, absf(b[1]), t)
		match int(b[0]):
			0: _tour_boat(bx, y, dir, b[4], night, t)
			1: _sloop(bx, y, dir, b[4], t)
			_: _rowboat(bx, y, dir, b[4], t)


## A V of foam spreading behind the stern, and a ripple at the bow.
func _wake(x: float, y: float, dir: float, speed: float, t: float) -> void:
	var len := 30.0 + speed * 2.5
	for k in 7:
		var f := float(k) / 7.0
		var back := x - dir * (12.0 + f * len)
		var spread := 1.0 + f * 7.0
		var a := (1.0 - f) * 0.5 * (0.7 + 0.3 * sin(t * 5.0 + k))
		draw_rect(Rect2(back - 3.0, y + spread - 1.0, 6.0, 1.0), Color(FOAM, FOAM.a * a))
		draw_rect(Rect2(back - 3.0, y - spread * 0.35, 6.0, 1.0), Color(FOAM, FOAM.a * a * 0.6))
	draw_rect(Rect2(x + dir * 14.0 - 2.0, y, 4.0, 1.0), Color(FOAM, 0.6))


func _bob(t: float, x: float) -> float:
	return sin(t * 1.8 + x * 0.07) * 0.6


func _reflect(r: Rect2, c: Color, y: float) -> void:
	draw_rect(Rect2(r.position.x, y + (y - r.end.y) + 1.0, r.size.x, r.size.y * 0.55), Color(c, 0.22))


## The long glass-roofed canal tour boat (rondvaartboot); lit at night.
func _tour_boat(x: float, y: float, dir: float, hull: Color, night: float, t: float) -> void:
	y += _bob(t, x) * 0.5
	var w := 76.0
	var x0 := x - w * 0.5
	_reflect(Rect2(x0, y - 15, w, 15), hull, y)
	draw_rect(Rect2(x0, y - 6, w, 6), hull)                                  # hull
	draw_rect(Rect2(x0 + 2, y - 2, w - 4, 2), hull.darkened(0.3))
	draw_rect(Rect2(x0, y - 7, w, 1), WorldPalette.W5)                       # gunwale
	draw_rect(Rect2(x0 + 6, y - 15, w - 14, 8), WorldPalette.T1)              # cabin
	var glass := WorldPalette.T6.lerp(WorldPalette.O3, night)               # lit at night
	for k in 9:
		draw_rect(Rect2(x0 + 8 + k * 6.6, y - 14, 5, 5), glass)
	draw_rect(Rect2(x0 + 6, y - 16, w - 14, 1), WorldPalette.T6.lerp(WorldPalette.W5, 0.5))
	var bow := x0 + w if dir > 0.0 else x0
	draw_rect(Rect2(bow - 3.0, y - 9, 6, 3), hull)


## A sloop: a small open boat with a few people and a flag at the stern.
func _sloop(x: float, y: float, dir: float, hull: Color, t: float) -> void:
	y += _bob(t, x)
	var w := 28.0
	var x0 := x - w * 0.5
	_reflect(Rect2(x0, y - 14, w, 14), hull, y)
	draw_rect(Rect2(x0, y - 5, w, 5), hull)
	draw_rect(Rect2(x0 + 2, y - 6, w - 4, 1), WorldPalette.W4)
	var people := [WorldPalette.R2, WorldPalette.B2, WorldPalette.O2]
	for k in 3:
		var px := x0 + 6 + k * 7
		draw_rect(Rect2(px, y - 11, 4, 5), people[k])
		draw_rect(Rect2(px, y - 14, 4, 3), WorldPalette.W3)
	var stern := x0 if dir > 0.0 else x0 + w
	draw_rect(Rect2(stern, y - 16, 1, 11), WorldPalette.T0)                  # flag pole
	var wave := sin(t * 6.0 + x) * 0.8
	var fx := stern - 6.0 if dir > 0.0 else stern + 1.0                      # the flag streams out behind
	draw_rect(Rect2(fx, y - 16 + wave, 6, 1), WorldPalette.B2)               # the Dutch flag
	draw_rect(Rect2(fx, y - 15 + wave, 6, 1), WorldPalette.W5)
	draw_rect(Rect2(fx, y - 14 + wave, 6, 1), WorldPalette.T2)


func _rowboat(x: float, y: float, dir: float, hull: Color, t: float) -> void:
	y += _bob(t, x)
	_reflect(Rect2(x - 10, y - 16, 20, 16), hull, y)
	draw_rect(Rect2(x - 10, y - 4, 20, 4), hull)
	draw_rect(Rect2(x - 2, y - 12, 4, 8), WorldPalette.G0)                    # rower
	draw_rect(Rect2(x - 2, y - 16, 4, 4), WorldPalette.W3)
	var oar := sin(t * 2.6 + x) * 3.0
	draw_line(Vector2(x, y - 8), Vector2(x - dir * 12.0, y + 1.0 + oar * 0.3), WorldPalette.W1, 1.0)
	if oar > 2.0:                           # the oar's splash
		draw_rect(Rect2(x - dir * 12.0 - 2.0, y, 4, 1), Color(FOAM, 0.7))


## Ducks or a swan paddling, each leaving ripple rings behind it.
func _paddlers(x: float, b: Array, t: float) -> void:
	var swan: bool = b[1] == 1
	var n: int = 1 if swan else b[2]
	for k in n:
		var dx := x + k * 10.0
		var y := WATER_Y + 14.0 + k * 1.5 + _bob(t, dx)
		for r in 2:                         # ripple rings, growing and fading
			var age := fposmod(t * 0.5 + float(k) * 0.3 + float(r) * 0.5, 1.0)
			var rad := 3.0 + age * 10.0
			_ring(Vector2(dx - 4.0, y + 1.0), rad, Color(RING, RING.a * (1.0 - age)))
		if swan:
			draw_rect(Rect2(dx, y - 5, 12, 5), WorldPalette.W5)
			draw_rect(Rect2(dx + 9, y - 13, 2, 9), WorldPalette.W5)
			draw_rect(Rect2(dx + 9, y - 14, 4, 2), WorldPalette.W5)
			draw_rect(Rect2(dx + 13, y - 13, 2, 1), WorldPalette.B3)
			_reflect(Rect2(dx, y - 14, 14, 14), WorldPalette.W5, y)
		else:
			var drake := k % 2 == 0
			draw_rect(Rect2(dx, y - 3, 6, 3), WorldPalette.W1 if not drake else WorldPalette.W2)
			draw_rect(Rect2(dx + 5, y - 6, 3, 3), WorldPalette.G1 if drake else WorldPalette.W1)
			draw_rect(Rect2(dx + 8, y - 5, 1, 1), WorldPalette.O2)
			_reflect(Rect2(dx, y - 6, 8, 6), WorldPalette.W1, y)


## A flat ripple ring (an ellipse outline) on the water.
func _ring(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := TAU * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.22))
	draw_polyline(pts, col, 1.0)
