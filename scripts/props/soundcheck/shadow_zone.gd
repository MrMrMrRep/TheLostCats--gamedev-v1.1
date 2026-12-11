class_name ShadowZone
extends Node2D
## A dark recess (a "shade" spot): enemies can't see or throw at a member
## standing in it. Origin = top-left; `size` px.

@export var size := Vector2(48, 48)


func _ready() -> void:
	add_to_group(&"shadow_zone")


func covers(p: Vector2) -> bool:
	return Rect2(global_position, size).has_point(p + Vector2(0, -6))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.03, 0.08, 0.35))
