@tool
class_name StaticVan
extends Node2D
## The band van, parked where the static dropped it (Split Frequency's start):
## the tour sheet's van (public/assets/vehicles/band_van.png, frame 0) with
## its headlights still on, the only warm light in the Static. Geordie stands
## next to it (a LevelNpc). Purely visual. Origin = between the tyres, on the ground.

const SHEET := preload("res://public/assets/vehicles/band_van.png")
const FRAME := Vector2(112, 56)
const GROUND := 50.0
const SCALE := 0.75

@export var facing := 1.0:
	set(value):
		facing = value
		queue_redraw()

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	# the headlight beam into the static
	var f := signf(facing) if facing != 0.0 else 1.0
	var lamp := Vector2(f * 41.0, -12.0)
	var flick := 0.85 + 0.15 * sin(_t * 23.0) * (1.0 if int(_t * 3.0) % 5 == 0 else 0.0)
	draw_colored_polygon(PackedVector2Array([lamp, lamp + Vector2(f * 150.0, -26.0), lamp + Vector2(f * 150.0, 30.0)]),
		Color(StaticPalette.WARM, 0.10 * flick))
	draw_circle(lamp, 4.0, Color(StaticPalette.WARM, 0.5 * flick))
	# a soft shadow, then the van
	draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, FRAME.x * SCALE * 0.48, Color(StaticPalette.VOID, 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(f * SCALE, SCALE))
	draw_texture_rect_region(SHEET, Rect2(Vector2(-FRAME.x / 2.0, -GROUND), FRAME), Rect2(Vector2.ZERO, FRAME),
		Color(0.72, 0.74, 0.92))                # the Static's cold light on it
	draw_set_transform(Vector2.ZERO)
	# static crawling over the bodywork
	for i in 4:
		var y := -fposmod(_t * 23.0 + i * 9.0, 36.0) - 4.0
		draw_rect(Rect2(-FRAME.x * SCALE * 0.45 + sin(_t * 7.0 + i) * 6.0, y, FRAME.x * SCALE * 0.6, 1), Color(StaticPalette.CYAN, 0.12))
