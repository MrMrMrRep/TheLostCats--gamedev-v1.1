class_name PokeBolt
extends Node2D
## Nikki's poke: a blue streak of feedback from the guitar head (0.15 s).

const TIME := 0.15
const BLUE := Color("4da3ff")

var to := Vector2(240, 0)
var _t := 0.0


func _ready() -> void:
	z_index = 30


func _process(delta: float) -> void:
	_t += delta
	if _t >= TIME:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var a := 1.0 - _t / TIME
	draw_line(Vector2.ZERO, to, Color(BLUE, 0.85 * a), 2.0)
	draw_line(Vector2.ZERO, to, Color(1, 1, 1, 0.6 * a), 1.0)
	draw_circle(to, 3.0 * a + 1.0, Color(BLUE.lightened(0.4), a))
