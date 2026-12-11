class_name WindZone
extends Area2D
## Gusts (R5b's roof): every `on_time + off_time` seconds a gust of `force`
## px/s for `on_time`, in `dir`. Light members get pushed more (force / the
## member's weight mult). Origin = top-left; `size` px.

@export var size := Vector2(240, 72)
@export var force := 40.0
@export var on_time := 1.5
@export var off_time := 2.5
@export var dir := 1.0

var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2
	monitorable = false
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	col.shape = r
	col.position = size / 2.0
	add_child(col)


func blowing() -> bool:
	return fmod(_t, on_time + off_time) < on_time


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not blowing():
		return
	for b in get_overlapping_bodies():
		if b is BandMember and not b.is_dead:
			b.push.x += dir * force / b.profile.weight_mult()


func _draw() -> void:
	if not blowing():
		return
	var t := fmod(_t, on_time + off_time)
	for i in 8:
		var y := fmod(i * 37.0, size.y)
		var x := fmod(i * 53.0 + t * 160.0, size.x)
		draw_line(Vector2(x, y), Vector2(x + 14 * dir, y), Color(0.85, 0.9, 1.0, 0.35), 1.0)
