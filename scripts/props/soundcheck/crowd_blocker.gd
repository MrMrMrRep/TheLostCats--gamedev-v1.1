class_name CrowdBlocker
extends Area2D
## A corridor packed with early fans (E10): can't be hurt, pushes anyone back
## (`push_force` px/s, towards `push_dir`) and hits for 1. Only Geoff's
## Showstopper moves them: they stampede to the bar (`dispersed`, the level
## flag `sets_flag`). Origin = top-left; `size` px.

signal dispersed

@export var size := Vector2(240, 36)
@export var push_force := 200.0
@export var push_dir := -1.0
@export var sets_flag: StringName = &"corridor_cleared"

var gone := false
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = (1 << 2) | (1 << 3)    # members + enemies (a roadie that falls in is carried off)
	monitorable = false
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	col.shape = r
	col.position = size / 2.0
	add_child(col)
	add_to_group(&"showstopper")
	add_to_group(&"crowd")
	var level := Level.of(self) if is_inside_tree() else null
	if level and sets_flag != &"" and level.flag(sets_flag):
		_disperse_now()


## How far `p` is from the crowd (0 inside): the Showstopper measures to the
## nearest fan, not to the corner.
func distance_to(p: Vector2) -> float:
	var r := Rect2(global_position, size)
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return p.distance_to(q)


func on_showstopper(_by: BandMember) -> void:
	if gone:
		return
	_disperse_now()
	var level := Level.of(self)
	if level and sets_flag != &"":
		level.set_flag(sets_flag)
	FloatText.spawn(get_parent(), global_position + Vector2(size.x / 2.0, -12), "To the bar!", Color("ff5c8a"))
	dispersed.emit()


func _disperse_now() -> void:
	gone = true
	set_deferred("monitoring", false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if gone:
		return
	for b in get_overlapping_bodies():
		if b is Enemy:
			b.defeat()
		elif b is BandMember and not b.is_dead:
			b.push.x += push_dir * push_force
			b.hurt(1, b.global_position - Vector2(push_dir * 10.0, 0))


func _draw() -> void:
	if gone:
		return
	var n := int(size.x / 14.0)
	for i in n:
		var x := i * 14.0 + 4.0
		var bob := sin(_t * 6.0 + i * 1.3) * 1.5
		var c := Color.from_hsv(fmod(i * 0.17, 1.0), 0.35, 0.55)
		draw_rect(Rect2(x, size.y - 26 + bob, 10, 26), c)
		draw_circle(Vector2(x + 5, size.y - 29 + bob), 4.0, Color("e0b090"))
