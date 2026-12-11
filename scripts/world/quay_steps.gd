@tool
class_name QuaySteps
extends Node2D
## Stone steps down to the water, built against the quay wall's face (seen
## straight on, like the wall): a flight from under the coping down to a
## landing just above the waterline, an iron rail on the canal side and a
## mooring post on the landing. Drawn in art px at 1 art px = 0.5 world px,
## in the palette, lit from the top-left; drawn before the Water node, so the
## canal mirrors it with the quay wall.
## Origin: the flight's top-left end, y = the street line.

const COPING := 46                          # art px under the street line (street.gd KIT_COPING)
const WATER := 72                           # the waterline (street.gd EDGE_H * 2)
const RISE := 4                             # art px per step
const RAIL := 9                             # the rail's height over the treads

@export_range(2, 6) var steps := 5:         ## steps in the flight (each RISE high, `run` deep)
	set(value):
		steps = value
		queue_redraw()
@export_range(4, 10) var run := 7:          ## art px per tread
	set(value):
		run = value
		queue_redraw()
@export_range(8, 30) var landing := 16:     ## the landing's length (art px)
	set(value):
		landing = value
		queue_redraw()


## World x range the steps cover (with the rail's end), for keeping trees off.
func span() -> Vector2:
	return Vector2(global_position.x - 1.0, global_position.x + width() * 0.5 + 1.0)


func width() -> float:
	return float(steps * run + landing)


func _draw() -> void:
	var p := WorldPalette
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
	var w := int(width())
	var land := COPING + steps * RISE + 2    # the landing's top, a short last rise
	# The masonry under the flight, down to the water, and its shadow on the
	# wall to the right (light from the top-left).
	draw_rect(Rect2(w, land + 1, 2, WATER - land - 1), p.T0)
	for k in steps:
		var top := COPING + (k + 1) * RISE
		draw_rect(Rect2(k * run, top, run, WATER - top), p.R1)
	draw_rect(Rect2(steps * run, land, landing, WATER - land), p.R1)
	# Courses: a joint along each step's foot and up each riser.
	for k in steps:
		var top := COPING + (k + 1) * RISE
		draw_rect(Rect2(k * run, top + RISE + 1, run, 1), p.R0)
		if k > 0:
			draw_rect(Rect2(k * run, top + 2, 1, RISE - 1), p.R0)
	draw_rect(Rect2(steps * run, land + 2, 1, WATER - land - 2), p.R0)
	draw_rect(Rect2(w - 1, land, 1, WATER - land), p.R0)                   # the shaded end
	draw_rect(Rect2(-1, COPING + RISE, 1, WATER - COPING - RISE), p.T0)    # its seam with the wall
	# Treads: the lit nosing and the worn stone under it.
	for k in steps:
		var top := COPING + (k + 1) * RISE
		draw_rect(Rect2(k * run, top, run, 1), p.W3)
		draw_rect(Rect2(k * run, top + 1, run, 1), p.R2)
	draw_rect(Rect2(steps * run, land, landing - 1, 1), p.W3)
	draw_rect(Rect2(steps * run, land + 1, landing - 1, 1), p.R2)
	# Algae where the water laps.
	for x in range(1, w - 1, 3):
		draw_rect(Rect2(x, WATER - 1 - (x / 3) % 2, 2, 1 + (x / 3) % 2), p.G0)
	# The rail: a post on every other tread and at the landing, a bar along the
	# slope, level over the landing.
	var tops := PackedVector2Array()
	for k in range(0, steps, 2):
		tops.append(Vector2(k * run + 2, COPING + (k + 1) * RISE - RAIL))
	tops.append(Vector2(steps * run + 2, land - RAIL))
	tops.append(Vector2(steps * run + landing - 8, land - RAIL))
	for t in tops:
		draw_rect(Rect2(t.x, t.y, 1, RAIL), p.T0)
	for i in tops.size() - 1:
		draw_line(tops[i], tops[i + 1], p.T0, 1.0)
	draw_line(tops[0], tops[0] - Vector2(4, 0), p.T0, 1.0)                # over the coping, at the road
	# The mooring post.
	var bx := float(w - 5)
	draw_rect(Rect2(bx, land - 4, 3, 4), p.R0)
	draw_rect(Rect2(bx - 1, land - 5, 5, 2), p.T0)
	draw_rect(Rect2(bx, land - 5, 1, 1), p.R2)
	draw_set_transform(Vector2.ZERO)
