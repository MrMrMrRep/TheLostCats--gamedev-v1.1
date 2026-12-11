class_name HangingRamp
extends StaticBody2D
## A steel ramp hanging on a chain (map `R`). Slap the chain's anchor (Jay,
## within 3 tiles: it's in `slappable`) or poke it (`break_by_poke`) and it
## drops into its `drop` wedge: a solid slope from `drop_from` up to
## `drop_to` (local px, both on the slope's top surface). Before that it hangs
## at `hang` (local rect, not solid). Origin anywhere; the anchor is `anchor`.

signal dropped

@export var hang := Rect2(0, 0, 96, 8)
@export var anchor := Vector2(48, -24)
@export var drop_from := Vector2(-48, 96)
@export var drop_to := Vector2(120, 48)
@export var thickness := 10.0
@export var break_by_poke := false

var is_dropped := false
var _shape: CollisionPolygon2D
var _anchor_node: Node2D


func _ready() -> void:
	collision_layer = 1 << 0
	collision_mask = 0
	_shape = CollisionPolygon2D.new()
	_shape.polygon = PackedVector2Array([drop_from, drop_to, drop_to + Vector2(0, thickness * 3.0), drop_from + Vector2(0, thickness)])
	_shape.disabled = true
	add_child(_shape)
	_anchor_node = RampAnchor.new()
	_anchor_node.ramp = self
	_anchor_node.position = anchor
	add_child(_anchor_node)


func on_slap(_by: BandMember) -> void:
	drop()


func drop() -> void:
	if is_dropped:
		return
	is_dropped = true
	_shape.set_deferred("disabled", false)
	Audio.sfx(&"break")
	GameFeel.shake(get_tree(), 4.0, 0.3)
	var level := Level.of(self)
	if level:
		level.set_flag(&"ramp_dropped")
	_anchor_node.queue_free()
	queue_redraw()
	dropped.emit()


func _draw() -> void:
	if is_dropped:
		draw_colored_polygon(_shape.polygon, Color("7d8794"))
		draw_polyline(PackedVector2Array([drop_from, drop_to]), Color("b9c2cc"), 2.0)
		return
	draw_line(anchor, hang.position + Vector2(hang.size.x * 0.25, 0), Color("9aa0aa"), 1.0)
	draw_line(anchor, hang.position + Vector2(hang.size.x * 0.75, 0), Color("9aa0aa"), 1.0)
	draw_rect(hang, Color("7d8794"))
	draw_rect(hang, Color("3a424c"), false, 1.0)
	draw_circle(anchor, 4.0, Color("d9a441"))
