@tool
class_name CarrierLaser
extends Node2D
## A carrier laser (Phase Gauntlet, the finale): a 1-tile beam between two
## emitters that moves on a slow cycle (`period` seconds, `phase` 0..1 into it):
##   SWEEP_Y  a horizontal beam `length` long, rising and falling `travel` px
##   SWEEP_X  a vertical beam `length` long, sliding `travel` px right and back
##   ROTATE   a beam `length` long from this point, swinging from `angle_deg`
##            by `sweep_deg` and back (a diagonal)
##   FIXED    it stays put
## Touching it hurts (laser_damage_every). suppress(seconds) switches it off
## for a while (a dual hold's safe corridor, Geoff's voice node); `weaken_flag`
## (the room's hack) leaves it thin and blinking for good (laser_weak_*);
## `off_flag` shuts it for good (the Master Switch). Origin = the beam's start.

enum Mode { SWEEP_Y, SWEEP_X, ROTATE, FIXED }

@export var mode := Mode.SWEEP_Y:
	set(value):
		mode = value
		queue_redraw()
@export var length := 144.0:
	set(value):
		length = value
		queue_redraw()
@export var travel := 72.0
@export var period := 4.0
@export var phase := 0.0
@export var angle_deg := 30.0
@export var sweep_deg := 60.0
@export var weaken_flag: StringName
@export var off_flag: StringName

var suppressed_left := 0.0
var _t := 0.0
var _hit := {}                              # BandMember -> seconds to the next hit


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group(&"carrier_laser")
		add_to_group(&"resettable")


func _cfg() -> SyncSignalConfig:
	return SyncSignalConfig.get_default()


func _flag(f: StringName) -> bool:
	if f == &"" or not is_inside_tree() or Engine.is_editor_hint():
		return false
	var level := Level.of(self)
	return level != null and level.flag(f)


func is_weak() -> bool:
	return _flag(weaken_flag)


## Where the beam is (local): [a, b].
func segment() -> PackedVector2Array:
	var k := 0.5 - 0.5 * cos(TAU * (_t / maxf(period, 0.1) + phase))   # 0..1..0, eased
	match mode:
		Mode.SWEEP_Y:
			var y := travel * k
			return PackedVector2Array([Vector2(0, y), Vector2(length, y)])
		Mode.SWEEP_X:
			var x := travel * k
			return PackedVector2Array([Vector2(x, 0), Vector2(x, length)])
		Mode.ROTATE:
			var a := deg_to_rad(angle_deg + sweep_deg * k)
			return PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * length])
	return PackedVector2Array([Vector2.ZERO, Vector2(length, 0)])


## Hurting right now?
func is_on() -> bool:
	if _flag(off_flag) or suppressed_left > 0.0:
		return false
	if is_weak():
		var c := _cfg()
		return fmod(_t, c.laser_weak_on + c.laser_weak_off) < c.laser_weak_on
	return true


func width() -> float:
	var w := SyncSignalConfig.px(_cfg().laser_width_tiles)
	return w * _cfg().laser_weak_width if is_weak() else w


## Switch it off for `seconds` (it comes back on its own).
func suppress(seconds: float) -> void:
	suppressed_left = maxf(suppressed_left, seconds)
	queue_redraw()


## Does the beam touch `point` (world) right now?
func touches(point: Vector2, margin := 0.0) -> bool:
	if not is_on():
		return false
	var s := segment()
	var a := to_global(s[0])
	var b := to_global(s[1])
	var p := Geometry2D.get_closest_point_to_segment(point, a, b)
	return p.distance_to(point) <= width() / 2.0 + margin


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	suppressed_left = maxf(suppressed_left - delta, 0.0)
	for k in _hit.keys():
		_hit[k] -= delta
	if is_on():
		var level := Level.of(self)
		if level:
			for m in level.band.members:
				if m.is_dead or _hit.get(m, 0.0) > 0.0:
					continue
				# the member's body: a short column from the feet up
				if touches(m.global_position + Vector2(0, -6), 5.0) or touches(m.global_position + Vector2(0, -20), 5.0):
					_hit[m] = _cfg().laser_damage_every
					if m.hurt(1, m.global_position + Vector2(-m.facing * 8.0, 0)):
						Audio.sfx(&"laser_hit", 0.0)
	queue_redraw()


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	_t = 0.0
	suppressed_left = 0.0
	_hit.clear()


func _draw() -> void:
	var s := segment()
	var a := s[0]
	var b := s[1]
	var dirv := (b - a).normalized()
	var n := Vector2(-dirv.y, dirv.x)
	# the emitters (rust housings, cyan lens)
	for p in [a, b]:
		if mode == Mode.ROTATE and p == b:
			continue
		draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), StaticPalette.RUST_DARK)
		draw_rect(Rect2(p - Vector2(5, 5), Vector2(10, 10)), StaticPalette.RUST, false, 1.0)
		draw_circle(p, 2.5, StaticPalette.CYAN_DIM)
	# the track it moves along
	if mode == Mode.SWEEP_Y:
		draw_line(Vector2(-6, 0), Vector2(-6, travel), Color(StaticPalette.SCAN_DARK, 0.5), 1.0)
		draw_line(Vector2(length + 6, 0), Vector2(length + 6, travel), Color(StaticPalette.SCAN_DARK, 0.5), 1.0)
	elif mode == Mode.SWEEP_X:
		draw_line(Vector2(0, -6), Vector2(travel, -6), Color(StaticPalette.SCAN_DARK, 0.5), 1.0)
		draw_line(Vector2(0, length + 6), Vector2(travel, length + 6), Color(StaticPalette.SCAN_DARK, 0.5), 1.0)
	if Engine.is_editor_hint():
		draw_line(a, b, StaticPalette.RED, 2.0)
		return
	if not is_on():
		var off := _flag(off_flag)
		var dash := 0.0
		var L := a.distance_to(b)
		while dash < L:                     # a dashed ghost: it's coming back
			draw_line(a + dirv * dash, a + dirv * minf(dash + 4.0, L), Color(StaticPalette.GREEN if off else StaticPalette.SCAN_DARK, 0.5), 1.0)
			dash += 10.0
		if suppressed_left > 0.0 and not off:
			draw_string(ThemeDB.fallback_font, a + Vector2(4, -6), "%.0f" % ceil(suppressed_left), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, StaticPalette.GREEN)
		return
	var w := width()
	var t := Time.get_ticks_msec() / 1000.0
	draw_line(a, b, Color(StaticPalette.RED, 0.08), w + 4.0)                 # the danger width, faint
	draw_line(a, b, Color(StaticPalette.MAGENTA, 0.22), w * 0.55)
	draw_line(a, b, StaticPalette.RED, maxf(w * 0.18, 1.5))
	draw_line(a, b, Color(StaticPalette.HOT, 0.85), 1.0)
	var L2 := a.distance_to(b)
	var d := fmod(t * 120.0, 24.0)
	while d < L2:                           # carrier ripples along it
		draw_line(a + dirv * d - n * w * 0.3, a + dirv * d + n * w * 0.3, Color(StaticPalette.HOT, 0.3), 1.0)
		d += 24.0
