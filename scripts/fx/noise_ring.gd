class_name NoiseRing
extends Node2D
## The ring a noise pulse draws: grows to its radius and fades (0.5 s).

const TIME := 0.5

var radius := 96.0
var _t := 0.0


func _ready() -> void:
	z_index = 40


func _process(delta: float) -> void:
	_t += delta
	if _t >= TIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := _t / TIME
	draw_arc(Vector2.ZERO, radius * (0.35 + 0.65 * k), 0.0, TAU, 48, Color(0.3, 0.64, 1.0, 0.55 * (1.0 - k)), 1.5)
