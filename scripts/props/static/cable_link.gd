@tool
class_name CableLink
extends Node2D
## Two cable anchors (Master Sync: the power node and the master switch's
## base). Live while one of Nikki's Riff bridges runs between them: both
## anchors within `slack` px of the bridge's walking line. Parked on it, she
## keeps holding the note (the bridge stays). Origin = anchor A; `to` = anchor B (local).

@export var to := Vector2(144, 0):
	set(value):
		to = value
		queue_redraw()
@export var slack := 14.0

var _t := 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group(&"cable_link")


func anchor_a() -> Vector2:
	return global_position


func anchor_b() -> Vector2:
	return global_position + to


func _near(bridge: Node2D, p: Vector2) -> bool:
	var local: Vector2 = (p - bridge.global_position).rotated(-bridge.rotation)
	var size: Vector2 = bridge.size
	return local.x >= -slack and local.x <= size.x + slack and local.y >= -slack and local.y <= size.y + slack


func bridge() -> Node2D:
	if not is_inside_tree():
		return null
	for b in get_tree().get_nodes_in_group(&"note_bridge"):
		if b.is_queued_for_deletion():
			continue
		if _near(b, anchor_a()) and _near(b, anchor_b()):
			return b
	return null


func is_live() -> bool:
	return bridge() != null


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var live := not Engine.is_editor_hint() and is_live()
	for p in [Vector2.ZERO, to]:
		draw_rect(Rect2(p + Vector2(-5, -2), Vector2(10, 10)), StaticPalette.RUST_DARK)
		draw_rect(Rect2(p + Vector2(-5, -2), Vector2(10, 10)), StaticPalette.RUST, false, 1.0)
		draw_circle(p + Vector2(0, 3), 2.0, StaticPalette.GREEN if live else StaticPalette.CYAN_DIM)
	if live:
		var n := 16
		var pts := PackedVector2Array()
		for i in n + 1:
			var k := float(i) / n
			pts.append(Vector2.ZERO.lerp(to, k) + Vector2(0, -3 + sin(k * 20.0 - _t * 12.0) * 2.0))
		draw_polyline(pts, StaticPalette.CYAN, 1.5)
	else:
		var d := 0.0
		var L := to.length()
		while d < L:                        # the cable's missing: a dashed hint
			var a := to.normalized() * d
			draw_line(a, a + to.normalized() * 3.0, Color(StaticPalette.CYAN_DIM, 0.4), 1.0)
			d += 9.0
