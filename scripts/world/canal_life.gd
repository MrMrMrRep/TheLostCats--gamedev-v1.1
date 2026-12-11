class_name WorldCanalLife
extends Node2D
## Life on the canal in town, in front of us on the water: canal tour boats
## (long, glass-roofed, lit at night), sloops with a few people and a flag,
## rowing boats, each with a wake (a V of foam spreading behind it); ducks and
## swans paddling, leaving ripple rings. Everything floats on the water
## (drawn over it, with its own soft reflection). Only drawn near the camera.
## Origin = the street line; `span` = the canal's world x range.
##
## Depth: each boat and flock keeps to a lane between the far and the near
## edge of the water (CanalConfig.lane_depth). The nearer, the lower on the
## screen and the bigger (CanalConfig.depth_scale); far ones are drawn first.
## Shapes are drawn at the band sprites' density: 1 unit = half a world px.

const WATER_Y := 36.0                       # the waterline, below the street line
const FOAM := Color(0.86, 0.93, 0.95, 0.55)
const RING := Color(0.8, 0.9, 0.95, 0.35)
const TOUR_LENGTH := 320.0                  # units
const SLOOP_LENGTH := 140.0
const ROWBOAT_LENGTH := 80.0

var span := Vector2(7092, 18706)
var _boats: Array = []                      # [kind, speed (px/s, sign = direction), lane (0 far .. 1 near), phase, colour]
var _birds: Array = []                      # [x, kind (0 duck, 1 swan), count, phase, lane]


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var hulls := [WorldPalette.B2, WorldPalette.R2, WorldPalette.G1, WorldPalette.W0, WorldPalette.T1]
	for i in 9:
		var kind := i % 3                   # 0 tour boat, 1 sloop, 2 rowing boat
		var speed := rng.randf_range(10.0, 18.0) if kind == 0 else (rng.randf_range(14.0, 24.0) if kind == 1 else rng.randf_range(5.0, 9.0))
		_boats.append([kind, speed * (1.0 if i % 2 == 0 else -1.0), rng.randf(), rng.randf(), hulls[i % hulls.size()]])
	var x := span.x + 200.0
	while x < span.y - 200.0:
		_birds.append([x, 1 if rng.randf() < 0.25 else 0, rng.randi_range(1, 4), rng.randf() * 10.0, rng.randf()])
		x += rng.randf_range(260.0, 620.0)


var _clock := [0.0]


func _process(delta: float) -> void:
	if ViewWindow.due(_clock, delta, 30.0):   # slow movers: 30 redraws a second is plenty
		queue_redraw()


## World y below the street line of a lane (0 far .. 1 near).
func lane_y(lane: float, cfg: CanalConfig) -> float:
	return WATER_Y + lerpf(cfg.lane_depth.x, cfg.lane_depth.y, lane)


## Everything on the water near the camera, far lanes first:
## [lane, kind ("boat"/"birds"), world x, the entry].
func visible_things(t: float) -> Array:
	var cfg := CanalConfig.current()
	var win := ViewWindow.range_for(self, 0.4)
	var length := span.y - span.x
	var out: Array = []
	for b: Array in _birds:
		var bx: float = b[0] + sin(t * 0.15 + b[3]) * 40.0
		if ViewWindow.overlaps(win, bx - 60.0, 160.0):
			out.append([b[4], "birds", bx, b])
	var reach := TOUR_LENGTH * 0.5 * cfg.boat_size * cfg.depth_scale.y + 60.0   # half a tour boat and its wake, world px
	for b: Array in _boats:
		var travel: float = fposmod(float(b[3]) * length + t * float(b[1]), length + 2.0 * reach) - reach
		var bx := span.x + travel
		if ViewWindow.overlaps(win, bx - reach, 2.0 * reach):
			out.append([b[2], "boat", bx, b])
	out.sort_custom(func(a: Array, c: Array) -> bool: return a[0] < c[0])
	return out


func _draw() -> void:
	var cfg := CanalConfig.current()
	var t := Time.get_ticks_msec() / 1000.0
	var night := WorldDayCycle.night_now
	for th: Array in visible_things(t):
		var lane: float = th[0]
		var x: float = th[2]
		var e: Array = th[3]
		var y := lane_y(lane, cfg)
		var depth := cfg.scale_at(y - WATER_Y)
		if th[1] == "birds":
			_paddlers(x, y, e, t, 0.5 * cfg.bird_size * depth)
			continue
		var dir := signf(e[1])
		var u := 0.5 * cfg.boat_size * depth          # world px per unit
		y += _bob(t, x) * (0.5 if int(e[0]) == 0 else 1.0)
		var crew := int(float(e[3]) * 997.0)       # this boat's own (fixed) passengers: who sits where, in what shirt
		draw_set_transform(Vector2(x, y), 0.0, Vector2(u * dir, u))   # bow towards +x
		match int(e[0]):
			0:
				_wake(TOUR_LENGTH, absf(e[1]), t)
				_tour_boat(e[4], night, crew)
			1:
				_wake(SLOOP_LENGTH, absf(e[1]), t)
				_sloop(e[4], t, crew)
			_:
				_wake(ROWBOAT_LENGTH, absf(e[1]), t)
				_rowboat(e[4], t, crew)
	draw_set_transform(Vector2.ZERO)


## A V of foam spreading behind the stern, and a ripple at the bow (units,
## the boat's centre on the waterline at 0, bow towards +x).
func _wake(length: float, speed: float, t: float) -> void:
	var tail := 70.0 + speed * 6.0
	for k in 8:
		var f := float(k) / 8.0
		var back := -length * 0.5 - 10.0 - f * tail
		var spread := 2.0 + f * 16.0
		var a := (1.0 - f) * 0.5 * (0.7 + 0.3 * sin(t * 5.0 + k))
		draw_rect(Rect2(back - 8.0, spread - 1.0, 16.0, 2.0), Color(FOAM, FOAM.a * a))
		draw_rect(Rect2(back - 8.0, -spread * 0.3, 16.0, 2.0), Color(FOAM, FOAM.a * a * 0.6))
	draw_rect(Rect2(length * 0.5 - 2.0, 0.0, 12.0, 2.0), Color(FOAM, 0.6))


func _bob(t: float, x: float) -> float:
	return sin(t * 1.8 + x * 0.07) * 0.6


## Soft mirror image of a shape standing on the waterline (units).
func _reflect(r: Rect2, c: Color) -> void:
	draw_rect(Rect2(r.position.x, -r.end.y + 2.0, r.size.x, r.size.y * 0.55), Color(c, 0.22))


func _prow(x: float, top: float, rake: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + rake, top),
		Vector2(x + rake * 0.35, 0.0), Vector2(x, 0.0)]), c)


## A seated person from the waist up (units): `x` their left edge, `seat` the
## height of the seat, a shirt colour; `look` picks hair.
func _person(x: float, seat: float, shirt: Color, look: int) -> void:
	var skin: Color = [WorldPalette.W3, WorldPalette.W3, WorldPalette.W2][look % 3]
	var hair: Color = [WorldPalette.W0, WorldPalette.T0, WorldPalette.O2, WorldPalette.W1][look % 4]
	draw_rect(Rect2(x, seat - 18, 12, 18), shirt)
	draw_rect(Rect2(x, seat - 18, 12, 2), shirt.lightened(0.2))
	draw_rect(Rect2(x + 2, seat - 28, 9, 10), skin)
	draw_rect(Rect2(x + 2, seat - 30, 9, 3), hair)
	draw_rect(Rect2(x + 9, seat - 25, 1, 1), WorldPalette.T0)                   # eye, looking ahead


## The long glass-roofed canal tour boat (rondvaartboot); lit at night.
## `crew`: a fixed number per boat, so the same people keep the same seats
## and shirts (never its x, which changes as it moves).
func _tour_boat(hull: Color, night: float, crew: int) -> void:
	var l := TOUR_LENGTH
	var x0 := -l * 0.5
	_reflect(Rect2(x0, -56, l, 56), hull)
	draw_rect(Rect2(x0 - 4, -16, 4, 14), hull.darkened(0.2))                  # flat stern
	draw_rect(Rect2(x0, -16, l, 16), hull)                                      # hull
	_prow(l * 0.5, -16, 16, hull)
	draw_rect(Rect2(x0, -4, l + 6, 4), hull.darkened(0.35))                     # wet at the waterline
	draw_rect(Rect2(x0, -11, l + 8, 2), WorldPalette.B2)                        # the line's stripe
	draw_rect(Rect2(x0, -18, l + 14, 2), WorldPalette.W5)                       # gunwale
	var cx := x0 + 18.0
	var cw := l - 52.0
	draw_rect(Rect2(cx, -50, cw, 32), WorldPalette.T1)                          # cabin frame
	var glass := WorldPalette.T6.lerp(WorldPalette.O3, night)                  # lit at night
	var n := int((cw - 8.0) / 22.0)
	for k in n:
		var px := cx + 6.0 + k * 22.0
		draw_rect(Rect2(px, -46, 18, 22), glass)
		draw_rect(Rect2(px, -46, 18, 4), glass.lightened(0.25))                 # the glare along the top
		var h := (k * 7 + crew) % 5
		if h < 3 and k > 0:                                                    # passengers looking out
			var shirt: Color = [WorldPalette.T3, WorldPalette.B2, WorldPalette.W4][h]
			draw_rect(Rect2(px + 3, -32, 12, 8), Color(shirt, 0.85))
			draw_rect(Rect2(px + 5, -40, 8, 8), Color(WorldPalette.W3, 0.85))
	draw_rect(Rect2(cx - 2, -56, cw + 4, 6), WorldPalette.T6.lerp(WorldPalette.W5, 0.5))   # glass roof
	draw_rect(Rect2(cx - 2, -56, cw + 4, 1), WorldPalette.W5)
	draw_colored_polygon(PackedVector2Array([Vector2(cx + cw + 2, -56), Vector2(cx + cw + 2, -18),
		Vector2(cx + cw + 18, -18)]), glass.darkened(0.15))                    # raked windscreen
	draw_rect(Rect2(x0 + 4, -24, 10, 6), WorldPalette.W5)                       # life ring at the stern
	draw_rect(Rect2(x0 + 7, -23, 4, 4), WorldPalette.B2)


## A sloop: a small open boat with a few people, a skipper and a flag.
func _sloop(hull: Color, t: float, crew: int) -> void:
	var l := SLOOP_LENGTH
	var x0 := -l * 0.5
	_reflect(Rect2(x0, -46, l, 46), hull)
	draw_rect(Rect2(x0, -14, l, 14), hull)
	_prow(l * 0.5, -14, 12, hull)
	draw_rect(Rect2(x0, -4, l + 4, 4), hull.darkened(0.35))
	var shirts := [WorldPalette.B2, WorldPalette.T3, WorldPalette.O1, WorldPalette.G2]
	for k in 4:
		_person(x0 + 30.0 + k * 24.0, -12.0, shirts[(k + crew) % 4], k + crew)
	draw_rect(Rect2(x0 + 70, -20, 10, 6), WorldPalette.B3)                      # a cool box
	draw_rect(Rect2(x0 + 8, -38, 12, 26), WorldPalette.B0)                      # the skipper, standing at the tiller
	draw_rect(Rect2(x0 + 10, -48, 9, 10), WorldPalette.W3)
	draw_rect(Rect2(x0 + 9, -50, 11, 3), WorldPalette.W5)                       # cap
	draw_rect(Rect2(x0, -16, l + 10, 2), WorldPalette.W4)                       # gunwale, over their legs
	draw_rect(Rect2(x0 - 2, -66, 2, 52), WorldPalette.T0)                       # flag pole at the stern
	var wave := sin(t * 6.0 + crew) * 1.5
	for r in 3:                                                                 # the Dutch flag streams out behind
		var c: Color = [WorldPalette.B2, WorldPalette.W5, WorldPalette.T2][r]   # red, white, blue
		draw_rect(Rect2(x0 - 18, -66 + r * 3 + wave * (0.5 + 0.25 * r), 16, 3), c)


func _rowboat(hull: Color, t: float, crew: int) -> void:
	var l := ROWBOAT_LENGTH
	_reflect(Rect2(-l * 0.5, -38, l, 38), hull)
	draw_rect(Rect2(-l * 0.5, -10, l, 10), hull)
	_prow(l * 0.5, -10, 8, hull)
	draw_rect(Rect2(-l * 0.5, -3, l + 3, 3), hull.darkened(0.35))
	_person(-6.0, -8.0, WorldPalette.G0, crew)                           # the rower, facing the stern
	draw_rect(Rect2(-l * 0.5, -12, l + 6, 2), hull.lightened(0.25))
	var oar := sin(t * 2.6 + crew)
	var tip := Vector2(-30.0 - oar * 8.0, 4.0 + oar * 2.0)
	draw_line(Vector2(0, -20), tip, WorldPalette.W1, 2.0)
	draw_rect(Rect2(tip.x - 4.0, tip.y - 2.0, 8, 3), WorldPalette.W1)           # the blade
	if oar > 0.7:                                                               # the oar's splash
		draw_rect(Rect2(tip.x - 8.0, 0.0, 14, 2), Color(FOAM, 0.75))


## Ducks or a swan paddling at (x, y), each leaving ripple rings; `u` = world
## px per unit.
func _paddlers(x: float, y: float, b: Array, t: float, u: float) -> void:
	var swan: bool = b[1] == 1
	var n: int = 1 if swan else b[2]
	for k in n:
		var dx := x + k * 24.0 * u
		var dy := y + k * 1.5 + _bob(t, dx)
		draw_set_transform(Vector2(dx, dy), 0.0, Vector2(u, u))
		for r in 2:                         # ripple rings, growing and fading
			var age := fposmod(t * 0.5 + float(k) * 0.3 + float(r) * 0.5, 1.0)
			_ring(Vector2(4.0, 2.0), 6.0 + age * 22.0, Color(RING, RING.a * (1.0 - age)))
		if swan:
			_swan()
		else:
			_duck(k % 2 == 0)
	draw_set_transform(Vector2.ZERO)


func _duck(drake: bool) -> void:
	var p := WorldPalette
	var body: Color = p.W2 if drake else p.W1
	_reflect(Rect2(-3, -16, 30, 16), body)
	draw_rect(Rect2(-3, -11, 5, 4), body.darkened(0.3))                         # tail
	draw_rect(Rect2(0, -9, 20, 9), body)
	draw_rect(Rect2(2, -9, 12, 2), body.lightened(0.15))
	draw_rect(Rect2(4, -6, 10, 3), body.darkened(0.2))                          # wing
	if drake:
		draw_rect(Rect2(14, -8, 6, 6), p.W1)                                    # brown breast
	draw_rect(Rect2(14, -16, 8, 7), p.G1 if drake else p.W1)                    # head
	if drake:
		draw_rect(Rect2(14, -9, 8, 1), p.W5)                                    # white collar
	draw_rect(Rect2(22, -13, 5, 3), p.O2)                                       # bill
	draw_rect(Rect2(19, -14, 1, 1), p.T0)


func _swan() -> void:
	var p := WorldPalette
	_reflect(Rect2(-4, -44, 48, 44), p.W5)
	draw_rect(Rect2(-4, -15, 7, 6), p.W5)                                       # tail
	draw_rect(Rect2(0, -13, 34, 13), p.W5)
	draw_rect(Rect2(4, -19, 24, 7), p.W5)                                       # raised wings
	draw_rect(Rect2(6, -15, 20, 2), p.W4)
	draw_rect(Rect2(28, -40, 5, 28), p.W5)                                      # neck
	draw_rect(Rect2(28, -44, 11, 6), p.W5)                                      # head
	draw_rect(Rect2(39, -42, 6, 3), p.O1)                                       # beak
	draw_rect(Rect2(36, -43, 3, 3), p.T0)                                       # the black knob


## A flat ripple ring (an ellipse outline) on the water.
func _ring(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := TAU * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * r, sin(a) * r * 0.22))
	draw_polyline(pts, col, 2.0)
