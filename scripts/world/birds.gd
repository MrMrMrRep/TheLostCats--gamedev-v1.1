class_name WorldBirds
extends Node2D
## Birds over (and on) the map, drawn in world space:
## - geese in loose V flocks over the countryside (`active`: the WorldMap
##   turns it on outside town and on the road),
## - gulls everywhere, one to three at a time, gliding with now and then a
##   few wing beats, more of them over the canal,
## - pigeons: scrappy flocks low over the roofs in town, and little groups
##   pecking on the pavement ahead of the band that fly up when it comes
##   close (`focus_x`: the band leader's x, set by the WorldMap),
## - gulls standing on the quay coping, pecking and preening, and gulls and a
##   heron on the canal water (they fly off when the band comes near).
## The numbers are the constants below.

enum Kind { GEESE, GULLS, PIGEONS }

const SPAWN_EVERY := Vector2(2.2, 5.5)      # seconds between flocks (random)
const SPEED := {Kind.GEESE: Vector2(28.0, 46.0), Kind.GULLS: Vector2(18.0, 34.0), Kind.PIGEONS: Vector2(40.0, 58.0)}
const GROUND_EVERY := Vector2(5.0, 11.0)    # seconds between pigeon groups on the pavement (town)
const GROUND_MAX := 3                       # groups at a time
const GROUND_Y := 290.0                     # world y of the pavement (the street line is 288)
const SCARE := 38.0                         # world px: the band this close, up they go
const WATER_Y := 324.0                      # the canal's waterline (the street line is 288)
const QUAY_Y := 311.0                       # the quay coping, where the gulls stand (street.gd KIT_COPING)
const WATER_EVERY := Vector2(6.0, 13.0)     # seconds between attempts to put a bird on the water
const WATER_MAX := 3                        # water birds at a time
const WATER_SCARE := 96.0                  # world px: the band this close, the water birds take off
const GULL := Color(0.93, 0.93, 0.9)
const GULL_WING := Color(0.72, 0.75, 0.8)
const PIGEON := Color(0.55, 0.57, 0.64)
const PIGEON_HEAD := Color(0.36, 0.4, 0.5)
const PIGEON_NECK := Color(0.36, 0.55, 0.5)

var active := false                         # outside town: geese
var focus_x := NAN                          # the band leader's x (pigeons on the pavement)
var quay := Vector2(-INF, INF)               # the canal's world x range: quay gulls only stand on its coping

var _flocks: Array = []                     # {kind, pos, vel, birds: [offset, phase]}
var _ground: Array = []                     # {x, birds: [[dx, phase, flip]], up: time since take-off or -1}
var _water: Array = []                      # {kind ("heron"/"gull"/"quay"), x, y, phase, up: time since take-off or -1, dir}
var _timer := 1.0
var _ground_timer := 2.0
var _water_timer := 5.0
var _rng := RandomNumberGenerator.new()
var _t := 0.0


func _ready() -> void:
	_rng.randomize()
	z_index = 4                             # the water birds stand in front of the canal, not behind it
	var canal := get_parent().get_node_or_null("Water/Canal") as ColorRect
	if canal:
		quay = Vector2(canal.global_position.x, canal.global_position.x + canal.size.x)


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var view := get_viewport_rect().size / cam.zoom
	var center := cam.get_screen_center_position()
	_timer -= delta
	if _timer <= 0.0:
		_timer = _rng.randf_range(SPAWN_EVERY.x, SPAWN_EVERY.y)
		var r := _rng.randf()
		var kind := Kind.GULLS
		if active:
			kind = Kind.GEESE if r < 0.6 else Kind.GULLS
		elif r < 0.45:
			kind = Kind.PIGEONS
		_spawn(kind, center, view)
	for f in _flocks:
		f.pos += f.vel * delta
		if f.kind == Kind.GULLS:            # a lazy rise and fall
			f.pos.y += sin(_t * 0.7 + f.vel.x) * 3.0 * delta
	_flocks = _flocks.filter(func(f): return absf(f.pos.x - center.x) < view.x)
	_update_ground(delta, center, view)
	_update_water(delta, center, view)
	queue_redraw()


func _spawn(kind: Kind, center: Vector2, view: Vector2) -> void:
	var dir := -1.0 if _rng.randf() < 0.5 else 1.0
	var high: Vector2 = {Kind.GEESE: Vector2(0.25, 0.42), Kind.GULLS: Vector2(0.12, 0.38), Kind.PIGEONS: Vector2(0.05, 0.2)}[kind]
	var start := Vector2(center.x - dir * view.x * 0.6, center.y - view.y * _rng.randf_range(high.x, high.y))
	var birds := []
	match kind:
		Kind.GEESE:
			for i in _rng.randi_range(4, 9):
				var row := (i + 1) / 2
				var side := 1 if i % 2 == 0 else -1
				birds.append([Vector2(-dir * row * 7.0, side * row * 4.0 + _rng.randf_range(-1, 1)), _rng.randf() * TAU])
		Kind.GULLS:
			for i in _rng.randi_range(1, 3):
				birds.append([Vector2(_rng.randf_range(-30, 30) * i, _rng.randf_range(-12, 12) * i), _rng.randf() * TAU])
		Kind.PIGEONS:
			for i in _rng.randi_range(5, 11):
				birds.append([Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-6, 6)), _rng.randf() * TAU])
	var sp: Vector2 = SPEED[kind]
	_flocks.append({"kind": kind, "pos": start, "vel": Vector2(dir * _rng.randf_range(sp.x, sp.y), _rng.randf_range(-2, 2)), "birds": birds})


## Pigeons on the pavement in town: a few groups ahead of the band.
func _update_ground(delta: float, center: Vector2, view: Vector2) -> void:
	for g in _ground:
		if g.up >= 0.0:
			g.up += delta
		elif not is_nan(focus_x) and absf(focus_x - g.x) < SCARE:
			g.up = 0.0
			g.dir = signf(g.x - focus_x) if g.x != focus_x else 1.0
	_ground = _ground.filter(func(g): return g.up < 3.0 and absf(g.x - center.x) < view.x * 1.2)
	if active or is_nan(focus_x):
		return
	_ground_timer -= delta
	if _ground_timer > 0.0 or _ground.size() >= GROUND_MAX:
		return
	_ground_timer = _rng.randf_range(GROUND_EVERY.x, GROUND_EVERY.y)
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var x := center.x + side * _rng.randf_range(view.x * 0.25, view.x * 0.55)
	if absf(x - focus_x) < SCARE * 2.0:
		return
	var birds := []
	for i in _rng.randi_range(2, 5):
		birds.append([_rng.randf_range(-12, 12), _rng.randf() * 10.0, _rng.randf() < 0.5])
	_ground.append({"x": x, "birds": birds, "up": -1.0, "dir": 1.0})


## A heron (or a gull) standing on the canal: it pecks or paddles, and flies off
## when the band comes close, then another turns up further on.
func _update_water(delta: float, center: Vector2, view: Vector2) -> void:
	for w in _water:
		if w.up >= 0.0:
			w.up += delta
		elif not is_nan(focus_x) and absf(focus_x - w.x) < WATER_SCARE:
			w.up = 0.0
			w.dir = signf(w.x - focus_x) if w.x != focus_x else 1.0
	_water = _water.filter(func(w): return w.up < 3.0 and absf(w.x - center.x) < view.x * 1.2)
	_water_timer -= delta
	if _water_timer > 0.0 or _water.size() >= WATER_MAX or is_nan(focus_x):
		return
	_water_timer = _rng.randf_range(WATER_EVERY.x, WATER_EVERY.y)
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var x := focus_x + side * _rng.randf_range(view.x * 0.2, view.x * 0.5)
	if absf(x - focus_x) < WATER_SCARE * 1.5:
		return
	var r := _rng.randf()
	var on_quay := r >= 0.3 and r < 0.6 and x >= quay.x and x <= quay.y
	var kind: StringName = &"heron" if r < 0.3 else (&"quay" if on_quay else &"gull")
	var y := WATER_Y + 7.0 if kind == &"heron" else (QUAY_Y if kind == &"quay" else WATER_Y + _rng.randf_range(12.0, 44.0))
	_water.append({"kind": kind, "x": x, "y": y,
		"phase": _rng.randf() * 10.0, "up": -1.0, "dir": 1.0})



func _draw() -> void:
	var c := WorldPalette.NAVY.lerp(WorldPalette.HAZE, 0.25)
	for f in _flocks:
		for b in f.birds:
			var p: Vector2 = (f.pos + b[0]).round()
			match f.kind:
				Kind.GEESE:
					_far_bird(p, int(_t * 6.0 + b[1]) % 2 == 0, c)
				Kind.GULLS:
					_gull(p, b[1], signf(f.vel.x))
				Kind.PIGEONS:
					_far_bird(p, int(_t * 9.0 + b[1]) % 2 == 0, PIGEON.darkened(0.25))
	for g in _ground:
		for b in g.birds:
			var x: float = g.x + b[0]
			if g.up < 0.0:
				_pigeon(Vector2(roundf(x), GROUND_Y), b[1], b[2])
			else:                           # off they go: up and away, flapping
				var k: float = g.up
				var p := Vector2(x + g.dir * k * (40.0 + b[0] * 2.0), GROUND_Y - 4.0 - k * k * 26.0 - k * 20.0).round()
				_far_bird(p, int(_t * 12.0 + b[1]) % 2 == 0, PIGEON.darkened(0.2))
	for w in _water:
		var p := Vector2(roundf(w.x), roundf(w.y))
		if w.up < 0.0:
			if w.kind == &"heron":
				_heron(p, w.phase)
			elif w.kind == &"quay":
				_quay_gull(p, w.phase)
			else:
				_swimming_gull(p, w.phase)
		else:                               # up and away from the water
			var k: float = w.up
			var fp := (p + Vector2(w.dir * k * 40.0, -k * 26.0 - k * k * 18.0)).round()
			_flying_water_bird(fp, int(_t * (8.0 if w.kind == &"heron" else 12.0) + w.phase) % 2 == 0,
				w.kind == &"heron")


## A small far bird: two frames of a wing beat.
func _far_bird(p: Vector2, up: bool, c: Color) -> void:
	if up:
		draw_rect(Rect2(p.x - 2, p.y - 1, 1, 1), c)
		draw_rect(Rect2(p.x + 2, p.y - 1, 1, 1), c)
		draw_rect(Rect2(p.x - 1, p.y, 3, 1), c)
	else:
		draw_rect(Rect2(p.x - 2, p.y, 5, 1), c)
		draw_rect(Rect2(p.x, p.y + 1, 1, 1), c)


## A gull: mostly gliding on long wings, now and then a few beats.
func _gull(p: Vector2, phase: float, dir: float) -> void:
	var beat := fposmod(_t * 0.4 + phase, 1.0) < 0.25
	var w := 0
	if beat:
		w = [1, 0, -1, 0][int(_t * 10.0 + phase) % 4]
	draw_rect(Rect2(p.x - 1, p.y, 4, 1), GULL)                         # body
	draw_rect(Rect2(p.x + (2 if dir > 0 else -2), p.y - 1 if dir > 0 else p.y - 1, 1, 1), GULL)   # head
	for s in [-1, 1]:
		var tip := p + Vector2(s * 5 + 1, -w - 1)
		draw_line(p + Vector2(1, 0), tip, GULL_WING, 1.0)
		draw_rect(Rect2(tip.x - (1 if s < 0 else 0), tip.y, 1, 1), WorldPalette.NAVY)   # dark wing tips


## A pigeon on the pavement, pecking now and then.
func _pigeon(p: Vector2, phase: float, flip: bool) -> void:
	var s := -1.0 if flip else 1.0
	var peck := fposmod(_t * 0.9 + phase, 1.0) < 0.3
	draw_rect(Rect2(p.x - 2, p.y - 3, 4, 2), PIGEON)                    # body
	draw_rect(Rect2(p.x - 2 - s, p.y - 3, 1, 1), PIGEON.darkened(0.3))  # tail
	var head := p + Vector2(s * 2, -2 if peck else -4)
	draw_rect(Rect2(head.x - (1 if s < 0 else 0), head.y, 2, 2), PIGEON_HEAD)
	draw_rect(Rect2(p.x + s, p.y - 3, 1, 1), PIGEON_NECK)
	draw_rect(Rect2(p.x - 1, p.y - 1, 1, 1), Color(0.75, 0.45, 0.4))  # legs
	draw_rect(Rect2(p.x + 1, p.y - 1, 1, 1), Color(0.75, 0.45, 0.4))


## A heron at the water's edge, fishing: long legs, a hunched body, an S neck
## and a dagger beak that dips for a fish now and then.
func _heron(p: Vector2, phase: float) -> void:
	var c := WorldPalette
	var dip := fposmod(_t * 0.5 + phase, 1.0) < 0.2
	draw_rect(Rect2(p.x - 2, p.y - 6, 1, 6), c.O2)                  # legs
	draw_rect(Rect2(p.x + 1, p.y - 6, 1, 6), c.O1)
	draw_rect(Rect2(p.x - 6, p.y - 11, 8, 4), c.T3)                 # body
	draw_rect(Rect2(p.x - 6, p.y - 12, 7, 1), c.T4)                 # lit back
	draw_rect(Rect2(p.x - 7, p.y - 10, 2, 2), c.T2)                 # tail
	draw_rect(Rect2(p.x + 1, p.y - 14, 1, 4), c.W5)                 # neck, up from the shoulders
	draw_rect(Rect2(p.x + 2, p.y - 15, 1, 3), c.W5)
	var h := Vector2(p.x + 2, p.y - 16) if not dip else Vector2(p.x + 4, p.y - 12)
	draw_rect(Rect2(h.x, h.y, 2, 2), c.W5)                          # head
	draw_rect(Rect2(h.x + 2, h.y + 1, 3 if not dip else 2, 1), c.O2)  # beak
	if dip:
		draw_rect(Rect2(h.x + 4, h.y + 2, 1, 1), c.T5)              # a ring where it hits the water


## A gull standing on the quay coping, preening, now and then dipping for
## something between the stones.
func _quay_gull(p: Vector2, phase: float) -> void:
	var q := Vector2(p.x, p.y + roundf(sin(_t * 1.4 + phase) * 0.5))
	var peck := fposmod(_t * 0.45 + phase, 1.0) < 0.22
	draw_rect(Rect2(q.x - 4, q.y - 5, 8, 4), GULL)                 # body
	draw_rect(Rect2(q.x - 4, q.y - 2, 8, 1), GULL_WING)            # its shade
	draw_rect(Rect2(q.x - 5, q.y - 7, 3, 3), GULL_WING)            # folded wing
	draw_rect(Rect2(q.x - 1, q.y - 1, 1, 1), WorldPalette.O2)      # legs
	draw_rect(Rect2(q.x + 2, q.y - 1, 1, 1), WorldPalette.O1)
	if peck:
		draw_rect(Rect2(q.x + 3, q.y - 3, 2, 2), GULL)             # head down
		draw_rect(Rect2(q.x + 5, q.y - 2, 2, 1), WorldPalette.O2)  # beak
	else:
		draw_rect(Rect2(q.x + 3, q.y - 10, 3, 4), GULL)            # head up
		draw_rect(Rect2(q.x + 3, q.y - 11, 2, 1), GULL_WING)
		draw_rect(Rect2(q.x + 6, q.y - 9, 2, 1), WorldPalette.O2)  # beak
		draw_rect(Rect2(q.x + 4, q.y - 9, 1, 1), WorldPalette.T0)  # eye


## A gull sitting on the water, bobbing and paddling.
func _swimming_gull(p: Vector2, phase: float) -> void:
	var q := Vector2(p.x, p.y + roundf(sin(_t * 1.6 + phase) * 0.8))
	draw_rect(Rect2(q.x - 3, q.y - 2, 6, 2), GULL)                  # body
	draw_rect(Rect2(q.x - 3, q.y - 1, 6, 1), GULL_WING)             # the waterline's shade
	draw_rect(Rect2(q.x - 4, q.y - 4, 1, 2), GULL_WING)             # folded wing tip
	draw_rect(Rect2(q.x + 2, q.y - 4, 2, 2), GULL)                  # head
	draw_rect(Rect2(q.x + 4, q.y - 3, 1, 1), WorldPalette.O2)       # beak
	draw_rect(Rect2(q.x - 2, q.y, 5, 1), Color(WorldPalette.T2, 0.35))   # its reflection


## A water bird rising off the water: a flapping silhouette, larger for the
## heron, which trails its long legs.
func _flying_water_bird(p: Vector2, up: bool, heron: bool) -> void:
	var c := WorldPalette.T2 if heron else PIGEON.darkened(0.2)
	var span := 6 if heron else 4
	if up:
		for s in [-1, 1]:
			draw_line(p, p + Vector2(s * span, -2), c, 1.0)
			draw_rect(Rect2(p.x + s * span - (1 if s < 0 else 0), p.y - 3, 1, 1), c)
		draw_rect(Rect2(p.x, p.y - 1, 3, 1), c)
	else:
		draw_rect(Rect2(p.x - span, p.y, span * 2 + 1, 1), c)
		draw_rect(Rect2(p.x, p.y + 1, 1, 1), c)
	if heron:
		draw_rect(Rect2(p.x - 2, p.y + 1, 1, 2), WorldPalette.O2)   # the legs trail
		draw_rect(Rect2(p.x, p.y + 1, 1, 2), WorldPalette.O2)
