class_name CueMark
extends Area2D
## A cue mark on the stage (★), one per member in their colour. Lit while
## that member (`member_id`) stands on it; the wrong member gives no light.

signal occupied
signal vacated

@export var member_id: StringName = &"joep"

var lit := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2
	monitorable = false
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, 12)
	col.shape = r
	col.position = Vector2(0, -6)
	add_child(col)
	add_to_group(&"cue_mark")


func _physics_process(_delta: float) -> void:
	var on := false
	for b in get_overlapping_bodies():
		if b is BandMember and not b.is_dead and b.profile.id == member_id:
			on = true
	if on != lit:
		lit = on
		queue_redraw()
		(occupied if on else vacated).emit()


func _tint() -> Color:
	var p: MovementProfile = load("res://resources/profiles/%s.tres" % member_id)
	return p.tint if p else Color.WHITE


func _draw() -> void:
	var c := _tint()
	var pts := PackedVector2Array()
	for i in 10:
		var r := 7.0 if i % 2 == 0 else 3.0
		pts.append(Vector2(0, -4) + Vector2(0, -r).rotated(i * TAU / 10.0))
	draw_colored_polygon(pts, c if lit else Color(c, 0.3))
	if lit:
		draw_colored_polygon(PackedVector2Array([Vector2(-10, -60), Vector2(10, -60), Vector2(14, 0), Vector2(-14, 0)]), Color(c, 0.12))
