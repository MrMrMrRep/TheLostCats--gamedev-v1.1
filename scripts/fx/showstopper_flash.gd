class_name ShowstopperFlash
extends Node2D
## Geoff's Showstopper: a pink shockwave of sound filling the room (0.8 s).

const TIME := 0.8
const PINK := Color("ff5c8a")

var radius := 288.0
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
	for i in 3:
		var r := radius * clampf(k * 1.2 - i * 0.12, 0.0, 1.0)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(PINK, 0.7 * a), 3.0 - i)
	draw_circle(Vector2.ZERO, 22.0 * a, Color(1, 0.9, 0.95, 0.4 * a))
