@tool
class_name WorldParallax
extends Node2D
## A world-space parallax layer: content is drawn in map coordinates by its
## children; this node shifts by camera_x * (1 - factor) so factor 0 stays put on
## screen and factor 1 moves with the world. Works at any camera zoom (unlike
## Parallax2D), which the world map needs for its zoom changes.
##
## In the editor the layer shifts the same way with the editor view, so what
## you see in the middle of the screen is what the game shows there: drag a
## piece in this layer to where it should appear while you look at that spot.
## (A child's own x is in the layer's squeezed space: world x * factor.)
## Turn off `editor_preview` to see the layer unshifted.
## `tilt` (the world map, zoomed out): the camera looks a little more over
## the roofs, so a layer rises by tilt * (1 - factor): the far ones most.

@export var factor := 0.5:
	set(value):
		factor = value
		_shift()
@export var editor_preview := true:
	set(value):
		editor_preview = value
		_shift()

static var tilt := 0.0                      # world px a layer at factor 0 rises (WorldMap sets it from the zoom)
var _base_y := NAN


func _ready() -> void:
	_base_y = position.y
	process_priority = 100                  # after the camera has moved this frame


func _process(_delta: float) -> void:
	_shift()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		position.x = 0.0                    # the scene stores the layer unshifted
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_shift()


func _shift() -> void:
	if not is_inside_tree():
		return
	var cx := 0.0
	if Engine.is_editor_hint():
		if editor_preview:
			var vp := get_viewport()
			cx = (vp.global_canvas_transform.affine_inverse() * (vp.get_visible_rect().size / 2.0)).x
	else:
		var cam := get_viewport().get_camera_2d()
		if cam == null:
			return
		cx = cam.get_screen_center_position().x
	# Snapped to whole screen px (not world px: at the map's zoom one world px
	# is 2-4 screen px, and the layers then stepped while the street glided).
	var k := _screen_px()
	var x := roundf(cx * (1.0 - factor) * k) / k
	if position.x != x:
		position.x = x
	if not Engine.is_editor_hint() and not is_nan(_base_y):
		var y := _base_y - roundf(tilt * (1.0 - factor) * k) / k
		if position.y != y:
			position.y = y


## Screen px per world px (the camera's zoom times the window's stretch).
func _screen_px() -> float:
	var vp := get_viewport()
	var k := vp.get_final_transform().get_scale().x * vp.canvas_transform.get_scale().x
	return maxf(k, 1.0)
