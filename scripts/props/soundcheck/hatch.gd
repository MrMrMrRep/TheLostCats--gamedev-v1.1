class_name Hatch
extends StaticBody2D
## R5b's skylight: a 1-high gap only Joep can crawl through. Inside, E on the
## latch (`latch`, an Interactable child) swings it open to 2 high: then
## everyone fits. Built as a solid lid that blocks the upper tile until opened.
## Origin = top-left of the lid; `size` px.

@export var size := Vector2(48, 24)
@export var sets_flag: StringName = &"hatch_open"

var open := false
var _col: CollisionShape2D


func _ready() -> void:
	collision_layer = 1 << 0
	collision_mask = 0
	_col = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_col.shape = r
	_col.position = size / 2.0
	add_child(_col)


func trigger() -> void:
	if open:
		return
	open = true
	_col.set_deferred("disabled", true)
	Audio.sfx(&"door")
	var level := Level.of(self)
	if level and sets_flag != &"":
		level.set_flag(sets_flag)
	queue_redraw()


func _draw() -> void:
	if open:
		draw_line(Vector2(0, 0), Vector2(0, -size.x * 0.6), Color("9fb4c8"), 2.0)
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.62, 0.75, 0.85, 0.5))
	draw_rect(Rect2(Vector2.ZERO, size), Color("4a5a6a"), false, 1.0)
