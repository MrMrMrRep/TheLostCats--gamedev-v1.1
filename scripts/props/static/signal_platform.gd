@tool
class_name SignalPlatform
extends StaticBody2D
## Ground made of signal (Sync Signal, docs/level-sync-signal.md). The signal
## swings strong / weak (SyncSignalConfig strong_time / weak_time):
##   PHASE     a phase zone's floor: solid while the signal is strong, it
##             flickers `warn_time` before it goes, then it's pure static
##   WAVEFORM  a waveform platform: up only while the signal is weak (the
##             way across a phase zone while its floor is gone), bobbing
##   SCANLINE  Carrier Lock's scan lines: scanline_on solid, scanline_off gone
##   ALWAYS    plain signal ground; with `appear_flag` it isn't there until
##             that level flag is set (the staircase, the way out)
## `stable_flag`: once set, PHASE and SCANLINE stay solid and WAVEFORM stays
## up for good (a room's hack, a lever pair held once). `offset`: seconds into
## the cycle. `one_way`: jump up through it. Origin = top-left.

enum Mode { PHASE, WAVEFORM, SCANLINE, ALWAYS }

@export var mode := Mode.PHASE:
	set(value):
		mode = value
		queue_redraw()
@export var size := Vector2(72, 12):
	set(value):
		size = value
		_update_shape()
		queue_redraw()
@export var one_way := false
@export var offset := 0.0
@export var stable_flag: StringName
@export var appear_flag: StringName

var solid_now := true
var _t := 0.0
var _shape: CollisionShape2D
var _appear := 1.0                          # 0..1 fade-in after appear_flag


func _ready() -> void:
	collision_layer = (1 << 1) if one_way else (1 << 0)
	collision_mask = 0
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	_shape.one_way_collision = one_way
	add_child(_shape)
	_update_shape()
	_t = offset
	if not Engine.is_editor_hint():
		add_to_group(&"resettable")
		add_to_group(&"signal_platform")
		if appear_flag != &"":
			_appear = 0.0
		solid_now = _should_be_solid()
		_shape.disabled = not solid_now


func _update_shape() -> void:
	if _shape:
		(_shape.shape as RectangleShape2D).size = size
		_shape.position = size / 2.0


func _cfg() -> SyncSignalConfig:
	return SyncSignalConfig.get_default()


func _flag(f: StringName) -> bool:
	if f == &"" or not is_inside_tree():
		return false
	var level := Level.of(self)
	return level != null and level.flag(f)


## Where in the strong / weak swing it is: 0..strong+weak.
func phase_time() -> float:
	var c := _cfg()
	if mode == Mode.SCANLINE:
		return fmod(_t, c.scanline_on + c.scanline_off)
	return fmod(_t, c.strong_time + c.weak_time)


func is_stable() -> bool:
	return _flag(stable_flag)


## Strong signal right now (the phase floors are solid)?
func signal_strong() -> bool:
	return phase_time() < _cfg().strong_time


## About to change (the last warn_time of its solid spell): it flickers.
func warning() -> bool:
	if is_stable() or mode == Mode.ALWAYS:
		return false
	var c := _cfg()
	var p := phase_time()
	match mode:
		Mode.PHASE:
			return p < c.strong_time and p >= c.strong_time - c.warn_time
		Mode.WAVEFORM:
			return p >= c.strong_time + c.weak_time - c.warn_time
		Mode.SCANLINE:
			return p < c.scanline_on and p >= c.scanline_on - c.warn_time
	return false


func _should_be_solid() -> bool:
	if appear_flag != &"" and not _flag(appear_flag):
		return false
	if mode == Mode.ALWAYS or is_stable():
		return true
	match mode:
		Mode.PHASE:
			return signal_strong()
		Mode.WAVEFORM:
			return not signal_strong()
		Mode.SCANLINE:
			return phase_time() < _cfg().scanline_on
	return true


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if appear_flag != &"" and _flag(appear_flag):
		_appear = minf(_appear + delta / 0.6, 1.0)
	var s := _should_be_solid()
	if s != solid_now:
		solid_now = s
		_shape.set_deferred("disabled", not s)
	queue_redraw()


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	_t = offset


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var now := Time.get_ticks_msec() / 1000.0
	if Engine.is_editor_hint():
		draw_rect(r, Color(StaticPalette.CYAN, 0.35))
		draw_rect(r, StaticPalette.CYAN, false, 1.0)
		return
	if appear_flag != &"" and _appear <= 0.0:
		return
	var flick := warning() and int(now * 14.0) % 2 == 0
	var bob := 0.0
	if mode == Mode.WAVEFORM:
		bob = sin(now * 2.6 + offset * 3.0) * _cfg().waveform_bob_px
	if not solid_now:
		# pure static: a ghost outline and drifting dots where it will be
		draw_rect(Rect2(0, bob, size.x, 2), Color(StaticPalette.CYAN_DIM, 0.35))
		var seed_i := int(now * 8.0)
		for i in int(size.x / 6.0):
			var h := float((i * 73 + seed_i * 31) % 97) / 97.0
			if h > 0.6:
				draw_rect(Rect2(i * 6.0 + 2.0, bob + h * size.y, 1, 1), Color(StaticPalette.SCAN, 0.5))
		return
	var a := _appear
	match mode:
		Mode.WAVEFORM:
			var pts := PackedVector2Array()
			var n := int(size.x / 3.0)
			for i in n + 1:
				var x := i * size.x / n
				pts.append(Vector2(x, bob + 3.0 + sin(x * 0.35 + now * 6.0) * 2.0))
			draw_rect(Rect2(0, bob, size.x, size.y), Color(StaticPalette.CYAN_DEEP, 0.55 * a))
			draw_polyline(pts, Color(StaticPalette.CYAN if not flick else StaticPalette.SCAN, a), 1.5)
			draw_rect(Rect2(0, bob, size.x, 1), Color(StaticPalette.HOT, 0.6 * a))
		_:
			draw_rect(r, Color(StaticPalette.NIGHT, a))
			draw_rect(Rect2(0, 0, size.x, 2), Color(StaticPalette.CYAN if not flick else StaticPalette.MAGENTA, a))
			var y := 5.0
			while y < size.y:
				draw_rect(Rect2(1, y, size.x - 2, 1), Color(StaticPalette.CYAN_DEEP, 0.8 * a))
				y += 4.0
			if mode == Mode.SCANLINE:
				var sweep := fmod(now * 60.0, size.x)
				draw_rect(Rect2(sweep, 0, 3, size.y), Color(StaticPalette.CYAN, 0.5 * a))
			elif mode == Mode.PHASE and not is_stable():
				for i in int(size.x / 12.0):         # phase-zone hazard ticks
					draw_rect(Rect2(i * 12.0 + 4.0, size.y - 3.0, 4, 1), Color(StaticPalette.MAGENTA_DIM, a))
