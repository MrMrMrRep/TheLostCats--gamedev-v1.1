class_name Lift
extends AnimatableBody2D
## A platform that moves along `stops` (local px offsets from its start; the
## first is 0,0). Map `L`. Modes:
##   LOOP           start -> ... -> last -> start, pausing `pause` s at each stop
##   PING_PONG      back and forth over the stops
##   WHILE_PRESSED  rises to the last stop while its plate is down (on_plate),
##                  sinks back when released (R2's freight lift, R7's truss B)
##   ON_SIGNAL      trigger() sends it to the next stop and back (a hack)
## `running` false: parked until a hack panel calls trigger() (the gondola).
## freeze(t): stops where it is for t seconds (R7's truss A). One-way on top.
## Origin = top-left of the walking surface.

enum Mode { LOOP, PING_PONG, WHILE_PRESSED, ON_SIGNAL }

@export var mode := Mode.PING_PONG
@export var stops: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(0, -96)])
@export var speed := 60.0
@export var pause := 1.0
@export var size := Vector2(48, 8)
@export var running := true
@export var one_way := true
@export var label := ""

var pressed := false
var _start := Vector2.ZERO
var _i := 0                                  # the stop it's heading for
var _dir := 1
var _wait := 0.0
var _frozen := 0.0
var _offset := Vector2.ZERO


func _ready() -> void:
	sync_to_physics = false
	collision_layer = (1 << 1) if one_way else (1 << 0)
	collision_mask = 0
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	col.shape = r
	col.position = size / 2.0
	col.one_way_collision = one_way
	add_child(col)
	_start = position
	_i = 1 if stops.size() > 1 else 0
	add_to_group(&"lift")


func on_plate(down: bool) -> void:
	pressed = down


## A hack panel: start it, or (ON_SIGNAL) send it on to the next stop.
func trigger() -> void:
	if not running:
		running = true
		return
	if mode == Mode.ON_SIGNAL:
		_i = (_i + 1) % stops.size()


func freeze(seconds: float) -> void:
	_frozen = seconds


func at_stop(i: int) -> bool:
	return _offset.distance_to(stops[i]) < 1.0


func _physics_process(delta: float) -> void:
	queue_redraw()
	if _frozen > 0.0:
		_frozen -= delta
		return
	if not running or stops.size() < 2:
		return
	var target: Vector2
	match mode:
		Mode.WHILE_PRESSED:
			target = stops[stops.size() - 1] if pressed else stops[0]
		Mode.ON_SIGNAL:
			target = stops[_i]
		_:
			if _wait > 0.0:
				_wait -= delta
				return
			target = stops[_i]
			if _offset.distance_to(target) < 0.5:
				_wait = pause
				if mode == Mode.LOOP:
					_i = (_i + 1) % stops.size()
				else:
					if _i + _dir >= stops.size() or _i + _dir < 0:
						_dir = -_dir
					_i += _dir
				return
	_offset = _offset.move_toward(target, speed * delta)
	position = _start + _offset


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("6b7a8f"))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 3)), Color("a7b4c6"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("2e3a4c"), false, 1.0)
	if not running:
		draw_rect(Rect2(size.x / 2.0 - 2, size.y + 1, 4, 3), Color("c84a4a"))
	if label != "":
		draw_string(ThemeDB.fallback_font, Vector2(2, size.y + 8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(1, 1, 1, 0.6))
