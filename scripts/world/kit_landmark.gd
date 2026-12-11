@tool
class_name KitLandmark
extends Node2D
## One landmark building from the SpriteCook kit (CanalKit): a church, the
## Waag on the Nieuwmarkt, the theatre, the mall, the band's storage, the
## airport terminal. It stands in the house row like an opening does: the kit
## rows (CityBlock.kit) stop at its `span()`. Drawn at 1 texel = 1 art px,
## standing at the back of the pavement; its windows light up at night.
## Origin = its left end on the street line.

@export var piece := &"lm_church":
	set(value):
		piece = value
		queue_redraw()
@export var sign_text := "":                ## lettering on its board (CanalKit.SIGNS), if it has one
	set(value):
		sign_text = value
		queue_redraw()
@export var sign_color := Color("f2bc58")
@export_range(1, 6) var repeat := 1:        ## copies side by side (the terminal's halls)
	set(value):
		repeat = value
		queue_redraw()
@export var on_pavement := true:            ## false: stands right on the street line (the motorway, no kit pavement)
	set(value):
		on_pavement = value
		queue_redraw()

var _glow: NightGlow
var _sides := Vector2(-1, -1)              # a steeg: the heights of the houses beside it (art px), -1: not looked up yet


func _ready() -> void:
	_glow = NightGlow.attach(self)
	queue_redraw()


## A steeg (CanalKit.GAP_SIDES): drawn whole, but the shaded side walls of
## the houses beside it only as high as those houses are in the row, so a
## side wall never stands up above the house it belongs to.
func _draw_gap(tex: Texture2D, top: float) -> void:
	var size := tex.get_size()
	var sides: Vector2i = CanalKit.GAP_SIDES[piece]
	var hs := side_heights()
	var cut_l := maxf(size.y - hs.x, 0.0) if hs.x > 0.0 else 0.0
	var cut_r := maxf(size.y - hs.y, 0.0) if hs.y > 0.0 else 0.0
	draw_texture_rect_region(tex, Rect2(0, top + cut_l, sides.x, size.y - cut_l), Rect2(0, cut_l, sides.x, size.y - cut_l))
	draw_texture_rect_region(tex, Rect2(sides.x, top, sides.y - sides.x, size.y), Rect2(sides.x, 0, sides.y - sides.x, size.y))
	draw_texture_rect_region(tex, Rect2(sides.y, top + cut_r, size.x - sides.y, size.y - cut_r),
		Rect2(sides.y, cut_r, size.x - sides.y, size.y - cut_r))


## The heights (art px) of the kit houses right before and after it in the
## row (0: none there, the side wall is drawn whole).
func side_heights() -> Vector2:
	if _sides.x >= 0.0:
		return _sides
	var out := Vector2.ZERO
	var parent := get_parent()
	if parent == null:
		return out
	var sp := span()
	for b in parent.get_children():
		if not (b is CityBlock and b.kit):
			continue
		var ks: Vector2 = b.kit_span()
		var near_end := absf(ks.y - sp.x) < 0.5
		var near_start := absf(ks.x - sp.y) < 0.5
		if not (near_end or near_start):
			continue
		var row: Array = b.kit_row()
		if row.is_empty():
			continue
		var first: Array = row[0]
		var last: Array = row[0]
		for it: Array in row:
			if it[1] < first[1]:
				first = it
			if it[1] > last[1]:
				last = it
		if near_end:
			out.x = CanalRow.height(last[0])
		if near_start:
			out.y = CanalRow.height(first[0])
	if is_inside_tree():
		_sides = out
	return out


## World x range it covers.
func span() -> Vector2:
	return Vector2(global_position.x, global_position.x + CanalRow.width(piece) * repeat * 0.5)


func _lift() -> int:
	return CanalRow.LIFT if on_pavement else 0


func _draw() -> void:
	if not CanalKit.SIZES.has(piece):
		return
	if _glow:
		_glow.clear()
	var w := CanalRow.width(piece)
	var top := -CanalRow.height(piece) - _lift()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
	var tex := CanalRow.texture(piece)
	if CanalKit.GAP_SIDES.has(piece):
		_draw_gap(tex, top)
	else:
		for i in repeat:
			draw_texture(tex, Vector2(w * i, top))
	draw_set_transform(Vector2.ZERO)
	if sign_text != "" and CanalKit.SIGNS.has(piece):
		var sign: Rect2i = CanalKit.SIGNS[piece]
		var board := Rect2(sign.position.x * 0.5, (top + sign.position.y) * 0.5, sign.size.x * 0.5, sign.size.y * 0.5)
		var base := roundf((board.position.y + (board.size.y + 3.5) * 0.5) * 2.0) * 0.5
		PixelFont.draw_string(self, Vector2(board.position.x, base), sign_text, HORIZONTAL_ALIGNMENT_CENTER, board.size.x, 5, sign_color)
	var row := []
	for i in repeat:
		row.append([piece, w * i, 0])
	CanalRow.add_glow(_glow, row, Vector2(0, (CanalRow.LIFT - _lift()) * 0.5))
	if _glow:
		_glow.queue_redraw()
