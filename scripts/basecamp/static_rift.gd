@tool
class_name StaticRift
extends Node2D
## A tear in the Static where the night raiders come from (Chapter D): out of
## sight by day, it opens at dusk and burns all night (Basecamp.darkness()).
## Origin = on the road.

const ART := preload("res://assets/static/camp/rift.png")

var camp: Basecamp
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var k := 1.0 if Engine.is_editor_hint() else (camp.darkness() if camp else 0.0)
	if k <= 0.01:
		return
	var s := ART.get_size()
	var wob := 1.0 + 0.04 * sin(_t * 7.0)
	var size := Vector2(s.x * wob * k, s.y)
	var flick := 0.8 + 0.2 * sin(_t * 23.0) * sin(_t * 3.1)
	draw_texture_rect(ART, Rect2(Vector2(-size.x / 2.0, -s.y + 4.0), size), false, Color(1, 1, 1, k * flick))
	draw_rect(Rect2(-14 * k, -2, 28 * k, 2), Color(StaticPalette.MAGENTA, 0.5 * k))
