@tool
class_name StaticVan
extends Node2D
## The band van in the Static: the tour sheet's van (public/assets/vehicles/band_van.png)
## in the Static's cold light, its headlights the only warm light around.
## Parked (Split Frequency's start), or in the Static map's arrival
## (StaticArrival): it drives (`speed`, the wheels turn), the band in the
## windows (`riders`, Geordy at the wheel), it sputters (`sputter` 0..1: it
## shakes, the lights stutter, black coughs from the exhaust), and once it has
## `broken` down smoke and steam pour out from under the bonnet for good.
## Purely visual. Origin = between the tyres, on the ground.

const SHEET := preload("res://public/assets/vehicles/band_van.png")
const FRAME := Vector2(112, 56)
const FRAMES := 4                           # the wheels turn through the sheet's frames
const GROUND := 50.0
const SCALE := 0.75
const BONNET := Vector2(36, -22)            # where the engine smokes (facing right)
const EXHAUST := Vector2(-40, -6)
const SMOKE_LIFE := 2.6

@export var facing := 1.0:
	set(value):
		facing = value
		queue_redraw()
@export var broken := false                 ## smoke from the bonnet, the lights out
@export var lights := true                  ## the headlights (off once it has died)
@export var bonnet_open := false:           ## the bonnet up (Chapter D: someone was fixing it at the camp)
	set(value):
		bonnet_open = value
		queue_redraw()

var speed := 0.0                            # px/s the wheels turn at (the arrival moves it)
var sputter := 0.0                          # 0..1: the engine coughing
var riders: Array[SpriteFrames] = []        # in the back (BACK_SEATS), the leader first
var driver: SpriteFrames                    # at the wheel

var _t := 0.0
var _odometer := 0.0
var _shake := Vector2.ZERO
var _smoke: Array = []                      # [local pos, age, size, drift, dark]
var _smoke_timer := 0.0
var _sparks: Array = []                     # [local pos, velocity, age]


func _process(delta: float) -> void:
	_t += delta
	_odometer += absf(speed) * delta
	_shake = Vector2.ZERO
	if sputter > 0.0:
		var jolt := sin(_t * 31.0) * sin(_t * 7.3)
		_shake = Vector2(0, roundf(jolt * 1.4 * sputter))
	_emit(delta)
	for p in _smoke:
		p[1] += delta
		p[0] += p[3] * delta
		p[3].y -= 4.0 * delta               # it rises faster as it goes
	_smoke = _smoke.filter(func(p: Array) -> bool: return p[1] < SMOKE_LIFE)
	for s in _sparks:
		s[2] += delta
		s[0] += s[1] * delta
		s[1].y += 160.0 * delta
	_sparks = _sparks.filter(func(s: Array) -> bool: return s[2] < 0.5)
	queue_redraw()


func _emit(delta: float) -> void:
	var f := _f()
	_smoke_timer -= delta
	if _smoke_timer > 0.0:
		return
	if broken:                              # a steady column from under the bonnet
		_smoke_timer = 0.16
		_smoke.append([Vector2(BONNET.x * f + randf_range(-5, 5), BONNET.y), 0.0, randf_range(3.0, 5.0),
			Vector2(randf_range(-4, 4) - 3.0 * f, randf_range(-16, -10)), randf() < 0.45])
	elif sputter > 0.0:                     # coughs: black from the exhaust, grey from the bonnet
		_smoke_timer = randf_range(0.08, 0.35) / maxf(sputter, 0.2)
		_smoke.append([Vector2(EXHAUST.x * f, EXHAUST.y), 0.0, randf_range(2.0, 4.0),
			Vector2(-f * randf_range(10, 20), randf_range(-8, -3)), true])
		if randf() < sputter:
			_smoke.append([Vector2(BONNET.x * f, BONNET.y), 0.0, randf_range(2.0, 3.5),
				Vector2(randf_range(-4, 4), randf_range(-14, -8)), false])
		if randf() < sputter * 0.5:
			for i in 4:
				_sparks.append([Vector2(BONNET.x * f, BONNET.y + 6), Vector2(randf_range(-40, 40), randf_range(-70, -20)), 0.0])
	else:
		_smoke_timer = 0.5


func _f() -> float:
	return signf(facing) if facing != 0.0 else 1.0


## The headlights now: steady, stuttering while it coughs, out once it died.
func lamp_on() -> float:
	if not lights:
		return 0.0
	if sputter > 0.0 and fmod(_t * 13.0, 1.0) < sputter * 0.55:
		return 0.15
	return 0.85 + 0.15 * sin(_t * 23.0) * (1.0 if int(_t * 3.0) % 5 == 0 else 0.0)


func _draw() -> void:
	var f := _f()
	# the headlight beam into the static
	var lamp := Vector2(f * 41.0, -12.0) + _shake
	var flick := lamp_on()
	if flick > 0.0:
		draw_colored_polygon(PackedVector2Array([lamp, lamp + Vector2(f * 150.0, -26.0), lamp + Vector2(f * 150.0, 30.0)]),
			Color(StaticPalette.WARM, 0.10 * flick))
		draw_circle(lamp, 4.0, Color(StaticPalette.WARM, 0.5 * flick))
	# a soft shadow, then the van
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, FRAME.x * SCALE * 0.48, Color(StaticPalette.VOID, 0.6))
	draw_set_transform(_shake, 0.0, Vector2(f * SCALE, SCALE))
	var src := Rect2(Vector2((int(_odometer / 3.0) % FRAMES) * FRAME.x, 0), FRAME)
	draw_texture_rect_region(SHEET, Rect2(Vector2(-FRAME.x / 2.0, -GROUND), FRAME), src,
		Color(0.72, 0.74, 0.92))                # the Static's cold light on it
	if driver or not riders.is_empty():
		_draw_riders(src.position)
	if bonnet_open:                         # propped up over the engine, a lamp hung inside
		var hinge := Vector2(BONNET.x / SCALE - 12.0, -GROUND + 18.0)
		var lid := PackedVector2Array([hinge, hinge + Vector2(22, -20), hinge + Vector2(26, -16), hinge + Vector2(5, 3)])
		draw_colored_polygon(lid, StaticPalette.RUST_DARK)
		draw_polyline(PackedVector2Array([hinge, hinge + Vector2(22, -20)]), StaticPalette.SALMON, 1.0)
		draw_line(hinge + Vector2(20, 6), hinge + Vector2(22, -17), StaticPalette.SCAN_DARK, 1.0)   # the prop rod
		draw_rect(Rect2(hinge + Vector2(4, 4), Vector2(22, 5)), StaticPalette.NIGHT)             # the engine bay
		draw_rect(Rect2(hinge + Vector2(10, 3), Vector2(3, 2)), Color(StaticPalette.WARM, 0.6 + 0.3 * sin(_t * 3.0)))
	draw_set_transform(Vector2.ZERO)
	# static crawling over the bodywork
	for i in 4:
		var y := -fposmod(_t * 23.0 + i * 9.0, 36.0) - 4.0
		draw_rect(Rect2(-FRAME.x * SCALE * 0.45 + sin(_t * 7.0 + i) * 6.0, y, FRAME.x * SCALE * 0.6, 1), Color(StaticPalette.CYAN, 0.12))
	# smoke and sparks over it
	for p in _smoke:
		var k: float = p[1] / SMOKE_LIFE
		var r: float = p[2] + k * 9.0
		var c := StaticPalette.VOID if p[4] else StaticPalette.SCAN
		draw_circle(p[0], r, Color(c, (0.75 if p[4] else 0.5) * (1.0 - k)))
	for s in _sparks:
		draw_rect(Rect2(s[0], Vector2(1, 1)), Color(StaticPalette.WARM, 1.0 - s[2] / 0.5))


## Who's inside, through the windows: Geordy in the cab, the band two to a
## rear window (the city van's seats, Vehicle.BACK_SEATS), then the glass over them.
func _draw_riders(frame_at: Vector2) -> void:
	var origin := Vector2(-FRAME.x / 2.0, -GROUND)
	if driver:
		_draw_head(driver, Vehicle.VAN_SEATS[0], Vehicle.DRIVER_HEAD, 0, Color.WHITE, origin)
	for i in mini(riders.size(), Vehicle.BACK_SEATS.size()):
		var shade := Color(0.7, 0.72, 0.85) if i in [1, 3] else Color(0.86, 0.88, 0.96)
		_draw_head(riders[i], Vehicle.BACK_SEATS[i], Vehicle.HEAD, i + 1, shade, origin)
	for w: Rect2 in Vehicle.VAN_WINDOWS:
		draw_texture_rect_region(SHEET, Rect2(origin + w.position, w.size), Rect2(frame_at + w.position, w.size), Color(1, 1, 1, 0.3))


func _draw_head(frames: SpriteFrames, seat: Vector2, head: Vector2, phase: int, shade: Color, origin: Vector2) -> void:
	if frames == null or not frames.has_animation(&"idle_breathing"):
		return
	var n := frames.get_frame_count(&"idle_breathing")
	var tex := frames.get_frame_texture(&"idle_breathing", int(_t * 6.0 + phase * 3) % n) as AtlasTexture
	if tex == null:
		return
	var clip: Rect2 = Vehicle.VAN_WINDOWS[int(seat.y)]
	var at := Vector2(seat.x, Vehicle.HEAD_TOP) - head * Vehicle.HEAD_SCALE
	var cell := Rect2(at, Vector2(96, 96) * Vehicle.HEAD_SCALE)
	var dest := clip.intersection(cell)
	if dest.size.x <= 0.0:
		return
	var from := Rect2((dest.position - at) / Vehicle.HEAD_SCALE, dest.size / Vehicle.HEAD_SCALE)
	draw_texture_rect_region(tex.atlas, Rect2(origin + dest.position, dest.size),
		Rect2(tex.region.position + from.position, from.size), shade)


## Where someone in the van talks from (world): the cab, or a rear window.
func seat_position(rider: int) -> Vector2:
	var seat: Vector2 = Vehicle.VAN_SEATS[0] if rider < 0 else Vehicle.BACK_SEATS[clampi(rider, 0, 4)]
	return global_position + Vector2((seat.x - FRAME.x / 2.0) * SCALE * _f(), -GROUND * SCALE)
