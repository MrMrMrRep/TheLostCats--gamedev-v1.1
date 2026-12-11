@tool
class_name FrequencyDoor
extends Gate
## A frequency gate: a slab of static across the way. A SyncLock (or its
## `open_flag`) opens it: it slides up into the ceiling with cyan circuit
## lines running over it and the rising chord. Origin = bottom-centre.

var _lift := 0.0                            # 0 shut .. 1 up
var _tween: Tween


func open() -> void:
	if not solid:
		return
	super()
	Audio.sfx(&"gate_open", 0.0)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_lift", 1.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if is_inside_tree():
		SignalBurst.spawn(get_parent(), global_position + Vector2(0, -size.y / 2.0), size.y * 0.8, StaticPalette.CYAN, 0.9)


func reset_state() -> void:
	super()
	if solid:
		_lift = 0.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var r := _rect()
	var lift := 0.0 if Engine.is_editor_hint() else _lift
	if lift >= 1.0:
		draw_rect(Rect2(r.position.x - 2, r.position.y, r.size.x + 4, 3), StaticPalette.CYAN_DIM)   # the slot it went into
		return
	var shown := Rect2(r.position, Vector2(r.size.x, r.size.y * (1.0 - lift)))
	draw_rect(shown, StaticPalette.NIGHT)
	var t := Time.get_ticks_msec() / 1000.0
	var y := shown.position.y + 3.0
	while y < shown.end.y - 2.0:            # static bands
		var flick := float((int(t * 12.0) + int(y)) % 5) / 5.0
		draw_rect(Rect2(shown.position.x + 1, y, shown.size.x - 2, 1), Color(StaticPalette.SCAN_DARK, 0.4 + 0.4 * flick))
		y += 4.0
	var c := StaticPalette.CYAN if lift > 0.0 else StaticPalette.CYAN_DIM
	var cx := shown.position.x + shown.size.x / 2.0
	draw_line(Vector2(cx, shown.position.y + 4), Vector2(cx, shown.end.y - 4), Color(c, 0.8), 1.0)
	var k := 8.0
	while k < shown.size.y - 8.0:           # circuit branches
		var side := -1.0 if int(k / 8.0) % 2 == 0 else 1.0
		var yy := shown.position.y + k
		draw_line(Vector2(cx, yy), Vector2(cx + side * (shown.size.x / 2.0 - 2.0), yy), Color(c, 0.6), 1.0)
		draw_rect(Rect2(cx + side * (shown.size.x / 2.0 - 2.0) - 1.0, yy - 1.0, 2, 2), c)
		k += 12.0
	draw_rect(shown, StaticPalette.RUST, false, 1.0)
	draw_rect(Rect2(shown.position.x, shown.end.y - 2, shown.size.x, 2), StaticPalette.MAGENTA if lift <= 0.0 else StaticPalette.CYAN)
