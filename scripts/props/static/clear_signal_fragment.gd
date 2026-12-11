@tool
class_name ClearSignalFragment
extends Area2D
## The Clear Signal Fragment: one per level, hidden off the main path. A cat
## touching it picks it up: the level flag `sets_flag` (the Completed ranking
## counts it). Origin = its centre.

@export var sets_flag: StringName = &"clear_fragment"

var taken := false
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2
	monitorable = false
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 10.0
	col.shape = c
	add_child(col)
	if not Engine.is_editor_hint():
		add_to_group(&"clear_fragment")
		body_entered.connect(_on_body)
		_watch.call_deferred()


func _watch() -> void:
	var level := Level.of(self)
	if level and level.flag(sets_flag):
		taken = true
		visible = false


func _on_body(body: Node) -> void:
	if taken or not body is BandMember:
		return
	taken = true
	var level := Level.of(self)
	if level:
		level.set_flag(sets_flag)
	Audio.sfx(&"fragment", 0.0)
	SignalBurst.spawn(get_parent(), global_position, 56.0, StaticPalette.GREEN, 0.9)
	FloatText.spawn(get_parent(), global_position + Vector2(0, -24), "Clear Signal Fragment!", StaticPalette.GREEN)
	visible = false


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var bob := sin(_t * 2.5) * 2.0
	var pts := PackedVector2Array([Vector2(0, -8 + bob), Vector2(6, bob), Vector2(0, 8 + bob), Vector2(-6, bob)])
	draw_colored_polygon(pts, Color(StaticPalette.GREEN, 0.35))
	pts.append(pts[0])
	draw_polyline(pts, StaticPalette.GREEN, 1.0)
	draw_line(Vector2(-4, bob), Vector2(4, bob), StaticPalette.HOT, 1.0)
	draw_arc(Vector2(0, bob), 11.0 + sin(_t * 4.0), 0.0, TAU, 20, Color(StaticPalette.GREEN, 0.3), 1.0)
