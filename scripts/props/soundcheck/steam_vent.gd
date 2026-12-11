class_name SteamVent
extends Area2D
## A steam vent (map `v`): a jet `height` px up, on for `on_time`, off for
## `off_time` (`offset` shifts its cycle). 1 dmg while on. Origin = the nozzle.

@export var height := 48.0
@export var on_time := 2.0
@export var off_time := 2.0
@export var offset := 0.0

var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2
	monitorable = false
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14, height)
	col.shape = r
	col.position = Vector2(0, -height / 2.0)
	add_child(col)
	_t = offset


func is_on() -> bool:
	return fmod(_t, on_time + off_time) < on_time


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not is_on():
		return
	for b in get_overlapping_bodies():
		if b is BandMember and not b.is_dead:
			b.hurt(1, global_position + Vector2(0, 4))


func _draw() -> void:
	draw_rect(Rect2(-6, -3, 12, 3), Color("5a6070"))
	if not is_on():
		return
	for i in 6:
		var y := -fmod(_t * 90.0 + i * height / 6.0, height)
		draw_circle(Vector2(sin(i * 1.7 + _t * 6.0) * 3.0, y), 3.0 + i * 0.4, Color(0.92, 0.94, 1.0, 0.55))
