class_name CrumbleBlock
extends StaticBody2D
## A landing that gives way (map `!`): `delay` s after someone stands on it
## it falls, and it's back `respawn` s later. One-way on top. Origin = top-left.

@export var size := Vector2(24, 8)
@export var delay := 1.0
@export var respawn := 3.0

var _t := -1.0                               # >= 0: counting down to the fall
var _gone := 0.0
var _col: CollisionShape2D


func _ready() -> void:
	collision_layer = 1 << 1
	collision_mask = 0
	_col = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_col.shape = r
	_col.position = size / 2.0
	_col.one_way_collision = true
	add_child(_col)


func _physics_process(delta: float) -> void:
	if _gone > 0.0:
		_gone -= delta
		if _gone <= 0.0:
			_col.disabled = false
			visible = true
		return
	if _t < 0.0 and _stood_on():
		_t = delay
	if _t >= 0.0:
		_t -= delta
		queue_redraw()
		if _t < 0.0:
			_col.disabled = true
			visible = false
			_gone = respawn
			Audio.sfx(&"break")


func _stood_on() -> bool:
	var level := Level.of(self)
	if level == null:
		return false
	var top := Rect2(global_position + Vector2(-4, -4), Vector2(size.x + 8, 6))
	for m in level.band.members:
		if m.is_on_floor() and top.has_point(m.global_position):
			return true
	return false


func _draw() -> void:
	var shake := Vector2(randf_range(-1, 1), 0) if _t >= 0.0 else Vector2.ZERO
	draw_rect(Rect2(shake, size), Color("8a6a4a"))
	draw_line(shake + Vector2(size.x * 0.3, 0), shake + Vector2(size.x * 0.45, size.y), Color("3a2a1a"), 1.0)
	draw_line(shake + Vector2(size.x * 0.7, 0), shake + Vector2(size.x * 0.6, size.y), Color("3a2a1a"), 1.0)
