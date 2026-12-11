@tool
class_name EchoSpawner
extends Node2D
## A tear in the static where an Echo Double climbs out (Echo Sync has three).
## SyncSignalLevel asks it for an echo (spawn_echo) when a cat stays active too
## long in the open; each spawner keeps one echo at a time. `disabled_flag`:
## that level flag (the room's hack) shuts it for good. Origin = floor level.

@export var disabled_flag: StringName

var echo: EchoDouble
var _t := 0.0


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group(&"echo_spawner")


func is_disabled() -> bool:
	if disabled_flag == &"" or not is_inside_tree():
		return false
	var level := Level.of(self)
	return level != null and level.flag(disabled_flag)


func is_free() -> bool:
	return not is_disabled() and (echo == null or not is_instance_valid(echo) or not echo.alive)


## An echo of `copy` from here (or null: shut, or its echo's still out).
func spawn_echo(copy: BandMember) -> EchoDouble:
	if not is_free():
		return null
	var host := Level.of(self) if Level.of(self) else get_parent()
	echo = EchoDouble.spawn(host, global_position, copy, self)
	SignalBurst.spawn(get_parent(), global_position + Vector2(0, -16), 26.0, StaticPalette.MAGENTA, 0.5)
	return echo


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var off := not Engine.is_editor_hint() and is_disabled()
	var c := StaticPalette.SCAN_DARK if off else StaticPalette.MAGENTA
	var h := 34.0
	var pts := PackedVector2Array()
	for i in 9:
		var y := -i * h / 8.0
		var x := 0.0 if off else sin(_t * 9.0 + i * 1.7) * (3.0 + (i % 3))
		pts.append(Vector2(x, y))
	draw_polyline(pts, Color(c, 0.9), 2.0)
	if not off:
		draw_polyline(pts, Color(StaticPalette.HOT, 0.4), 1.0)
		draw_circle(Vector2(0, -h / 2.0), 9.0, Color(StaticPalette.MAGENTA_DIM, 0.25))
	else:
		draw_line(Vector2(-5, -h / 2.0 - 5), Vector2(5, -h / 2.0 + 5), StaticPalette.GREEN, 1.0)
	draw_rect(Rect2(-6, -2, 12, 2), StaticPalette.RUST_DARK)
