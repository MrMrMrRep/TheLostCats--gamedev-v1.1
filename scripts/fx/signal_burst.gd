class_name SignalBurst
extends Node2D
## A ring of signal racing out from a point, with circuit spokes: a hack panel
## locking in, a sync lock firing, the Master Switch clearing the static.
## Frees itself. SignalBurst.spawn(parent, global_pos, radius, color, seconds).

var radius := 48.0
var color := StaticPalette.CYAN
var life := 0.7
var _t := 0.0


static func spawn(parent: Node, pos: Vector2, r := 48.0, c := StaticPalette.CYAN, seconds := 0.7) -> SignalBurst:
	var b := SignalBurst.new()
	b.radius = r
	b.color = c
	b.life = seconds
	b.z_index = 20
	parent.add_child(b)
	b.global_position = pos
	return b


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / life
	var r := radius * ease(k, 0.4)
	var a := 1.0 - k
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(color, 0.85 * a), 2.0)
	draw_arc(Vector2.ZERO, r * 0.7, 0.0, TAU, 40, Color(color, 0.35 * a), 1.0)
	for i in 8:                              # circuit spokes: out, then a right-angle turn
		var ang := i * TAU / 8.0
		var p0 := Vector2.from_angle(ang) * r * 0.3
		var p1 := Vector2.from_angle(ang) * r * 0.8
		var p2 := p1 + Vector2.from_angle(ang + PI / 2.0) * r * 0.15
		draw_polyline(PackedVector2Array([p0, p1, p2]), Color(color, 0.6 * a), 1.0)
		draw_rect(Rect2(p2 - Vector2.ONE, Vector2(2, 2)), Color(StaticPalette.HOT, a))
