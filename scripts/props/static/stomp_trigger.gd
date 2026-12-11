@tool
class_name StompTrigger
extends StaticBody2D
## A damper floor (Master Sync, under the master switch): solid ground with a
## spring under it. The Germ's Four on the Floor on it (group "stompable")
## kicks the damper: live for `live_time` seconds (SyncSignalConfig
## finale_overlap), a SyncLock's momentary source. Origin = the middle of
## its top (the stomp's reach is measured from it).

@export var size := Vector2(72, 12):
	set(value):
		size = value
		_update_shape()
		queue_redraw()
@export var live_time := 2.5

var live_left := 0.0
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1 << 0
	collision_mask = 0
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update_shape()
	if not Engine.is_editor_hint():
		add_to_group(&"stompable")
		add_to_group(&"resettable")


func _update_shape() -> void:
	if _shape:
		(_shape.shape as RectangleShape2D).size = size
		_shape.position = Vector2(0, size.y / 2.0)


func on_stomp(by: BandMember) -> void:
	live_left = live_time
	Audio.sfx(&"damper", 0.0)
	SignalBurst.spawn(get_parent(), global_position, size.x * 0.7, StaticPalette.CYAN, 0.6)
	if by:
		by.show_text("Damper kicked!", StaticPalette.CYAN)


func is_live() -> bool:
	return live_left > 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if live_left > 0.0:
		live_left = maxf(live_left - delta, 0.0)
	queue_redraw()


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	live_left = 0.0


func _draw() -> void:
	var live := live_left > 0.0
	draw_set_transform(Vector2(-size.x / 2.0, 0))
	draw_rect(Rect2(Vector2.ZERO, size), StaticPalette.NIGHT)
	draw_rect(Rect2(0, 0, size.x, 2), StaticPalette.GREEN if live else StaticPalette.CYAN_DIM)
	var x := 6.0
	while x < size.x - 4.0:                 # the springs under the plate
		var squash := 2.0 if live else 0.0
		draw_line(Vector2(x, 4 + squash), Vector2(x + 3, size.y - 2), StaticPalette.RUST, 1.0)
		draw_line(Vector2(x + 3, size.y - 2), Vector2(x + 6, 4 + squash), StaticPalette.RUST, 1.0)
		x += 8.0
	draw_string(ThemeDB.fallback_font, Vector2(size.x / 2.0 - 12, -3), "STOMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, StaticPalette.CYAN_DIM)
	if live:
		draw_rect(Rect2(0, -3, size.x * live_left / maxf(live_time, 0.1), 1), StaticPalette.GREEN)
