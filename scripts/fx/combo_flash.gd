class_name ComboFlash
extends Node2D
## Four + Slap: an orange and a green ring meet in one white flash (0.4 s).

const TIME := 0.4
const ORANGE := Color("ffb020")
const GREEN := Color("3ddc97")

var radius := 96.0
var _t := 0.0


func _ready() -> void:
	z_index = 45


func _process(delta: float) -> void:
	_t += delta
	if _t >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := _t / TIME
	var a := 1.0 - k
	draw_circle(Vector2.ZERO, radius * 0.4 * (1.0 - k), Color(1, 0.97, 0.88, 0.5 * a))
	draw_arc(Vector2(-6, 0), radius * k, 0.0, TAU, 48, Color(ORANGE, 0.8 * a), 2.0)
	draw_arc(Vector2(6, 0), radius * k, 0.0, TAU, 48, Color(GREEN, 0.8 * a), 2.0)
