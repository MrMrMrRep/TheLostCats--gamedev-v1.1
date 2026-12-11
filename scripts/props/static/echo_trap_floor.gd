@tool
class_name EchoTrapFloor
extends Breakable
## A weak floor over the void (Echo Sync's right side): the Germ's stomp
## breaks it like any cracked floor, and an Echo Double standing on it (or
## over the hole, `reach` px up) falls into the void and is gone for good.
## Origin = bottom centre (like Breakable).

@export var reach := 40.0


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		add_to_group(&"echo_trap")


## Does a broken floor here swallow an echo at `pos`?
func traps(pos: Vector2) -> bool:
	if not is_broken:
		return false
	var r := Rect2(global_position + Vector2(-size.x / 2.0, -size.y - reach), Vector2(size.x, size.y + reach + 400.0))
	return r.has_point(pos)


func _draw() -> void:
	if is_broken:
		draw_rect(Rect2(-size.x / 2.0, -size.y, size.x, 2), Color(StaticPalette.MAGENTA_DIM, 0.5))
		return
	var r := Rect2(-size.x / 2.0, -size.y, size.x, size.y)
	draw_rect(r, StaticPalette.NIGHT)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), StaticPalette.SCAN_DARK)
	var x := r.position.x + 5.0
	while x < r.end.x - 4.0:                # the cracks
		draw_line(Vector2(x, r.position.y + 2), Vector2(x + 4, r.position.y + 8), StaticPalette.MAGENTA_DIM, 1.0)
		draw_line(Vector2(x + 4, r.position.y + 8), Vector2(x + 1, r.end.y - 2), StaticPalette.MAGENTA_DIM, 1.0)
		x += 11.0
	draw_string(ThemeDB.fallback_font, Vector2(r.position.x + 2, r.position.y - 3), "WEAK", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, StaticPalette.MAGENTA_DIM)
