class_name WorldBirds
extends Node2D
## Birds over (and on) the map, drawn in world space:
## - geese in loose V flocks over the countryside (`active`: the WorldMap
##   turns it on outside town and on the road),
## - gulls everywhere, one to three at a time, gliding with now and then a
##   few wing beats, more of them over the canal,
## - pigeons: scrappy flocks low over the roofs in town, and little groups
##   pecking on the pavement ahead of the band that fly up when it comes
##   close (`focus_x`: the band leader's x, set by the WorldMap).
## The numbers are the constants below.

enum Kind { GEESE, GULLS, PIGEONS }

const SPAWN_EVERY := Vector2(2.2, 5.5)      # seconds between flocks (random)
const SPEED := {Kind.GEESE: Vector2(28.0, 46.0), Kind.GULLS: Vector2(18.0, 34.0), Kind.PIGEONS: Vector2(40.0, 58.0)}
const GROUND_EVERY := Vector2(5.0, 11.0)    # seconds between pigeon groups on the pavement (town)
const GROUND_MAX := 3                       # groups at a time
const GROUND_Y := 290.0                     # world y of the pavement (the street line is 288)
const SCARE := 38.0                         # world px: the band this close, up they go
const GULL := Color(0.93, 0.93, 0.9)
const GULL_WING := Color(0.72, 0.75, 0.8)
const PIGEON := Color(0.55, 0.57, 0.64)
const PIGEON_HEAD := Color(0.36, 0.4, 0.5)
const PIGEON_NECK := Color(0.36, 0.55, 0.5)

var active := false                         # outside town: geese
var focus_x := NAN                          # the band leader's x (pigeons on the pavement)

var _flocks: Array = []                     # {kind, pos, vel, birds: [offset, phase]}
var _ground: Array = []                     # {x, birds: [[dx, phase, flip]], up: time since take-off or -1}
var _timer := 1.0
var _ground_timer := 2.0
var _rng := RandomNumberGenerator.new()
var _t := 0.0


func _ready() -> void:
	_rng.randomize()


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
