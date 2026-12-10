class_name BackRowLayer
extends Node2D
## The darker row of houses behind a kit row (CityBlock), on its own layer:
## - only the houses that really show: over a low house in front, in a gap,
##   at a corner (SHOW_ART art px of them over most of their width), so the
##   roofline gets a second step where it helps and no roof tips poke out
##   over the tall houses as clutter,
## - parallax: it slides along with the camera (PARALLAX of the camera's
##   distance to the row), so it reads as a street further back,
## - its lit windows at night (only where they show over the front row).
## Drawn behind its block (show_behind_parent). Origin: the block's.

const PARALLAX := 0.07                      # of the camera's x distance to the row's middle
const MAX_SHIFT := 22.0                     # world px either way
const SHOW_ART := 34                        # art px a back house shows over the front row ...
const SHOW_SHARE := 0.55                    # ... over this share of its width, or it goes

var items: Array = []                       # [name, art x] like CanalRow.fill
var _centre := 0.0                          # world x of the row's middle
var _glow: NightGlow
var _cam: Camera2D


func _ready() -> void:
	show_behind_parent = true
	_glow = NightGlow.attach(self)


## Keep the back houses of `back` that show over `front` (both CanalRow rows).
static func visible_part(back: Array, front: Array) -> Array:
	var out := []
	for it: Array in back:
		var n: StringName = it[0]
		var a: int = it[1]
		var w := CanalRow.width(n)
		var tops := CanalRow.column_tops(n)
		var top := -CanalRow.height(n) - CanalRow.LIFT - CanalRow.BACK_RAISE
		var shown := 0
		for x in range(0, w, 2):
			var ft := CanalRow.front_top(front, a + x, a + x + 2)
			if ft - (top + tops[x]) >= SHOW_ART:
				shown += 2
		if shown >= w * SHOW_SHARE:
			out.append(it)
	return out


func setup(back: Array, front: Array, centre_x: float) -> void:
	items = visible_part(back, front)
	_centre = centre_x
	if _glow:
		_glow.clear()
		CanalRow.add_back_glow(_glow, items, front, int(MAX_SHIFT * 2.0))
		_glow.queue_redraw()
	queue_redraw()


func _process(_delta: float) -> void:
	if items.is_empty():
		return
	if _cam == null or not is_instance_valid(_cam):
		_cam = get_viewport().get_camera_2d()
		if _cam == null:
			return
	var dx := _cam.get_screen_center_position().x - _centre
	var s := clampf(dx * PARALLAX, -MAX_SHIFT, MAX_SHIFT)
	s = roundf(s * 2.0) * 0.5               # whole art px: no shimmer
	if s != position.x:
		position.x = s


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
	CanalRow.draw_back(self, items)
	draw_set_transform(Vector2.ZERO)
