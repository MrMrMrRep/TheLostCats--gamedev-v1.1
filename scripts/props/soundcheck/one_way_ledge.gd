@tool
class_name OneWayLedge
extends StaticBody2D
## A ledge you jump up through and stand on (map `=`): scaffold planks, a
## steel beam, a grate. Drop through with down + jump. Origin = top-left;
## `size` px (the collision is the top 8 px).

enum Look { PLANK, STEEL, GRATE }

@export var size := Vector2(72, 8):
	set(value):
		size = value
		queue_redraw()
@export var look := Look.PLANK:
	set(value):
		look = value
		queue_redraw()


func _ready() -> void:
	collision_layer = 1 << 1                # one_way
	collision_mask = 0
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(size.x, 8)
	col.shape = r
	col.position = Vector2(size.x / 2.0, 4)
	col.one_way_collision = true
	add_child(col)


func _draw() -> void:
	match look:
		Look.PLANK:
			draw_rect(Rect2(0, 0, size.x, 6), Color("8a5a3a"))
			draw_rect(Rect2(0, 0, size.x, 2), Color("b07a4a"))
			var x := 0.0
			while x < size.x:
				draw_rect(Rect2(x, 0, 1, 6), Color("5a4636"))
				x += 24
		Look.STEEL:
			draw_rect(Rect2(0, 0, size.x, 6), Color("524e58"))
			draw_rect(Rect2(0, 0, size.x, 2), Color("8a8292"))
			var x := 6.0
			while x < size.x:
				draw_rect(Rect2(x, 3, 2, 2), Color("2a2830"))
				x += 12
		Look.GRATE:
			draw_rect(Rect2(0, 0, size.x, 2), Color("6c6476"))
			draw_rect(Rect2(0, 5, size.x, 1), Color("524e58"))
			var x := 0.0
			while x < size.x:
				draw_rect(Rect2(x, 0, 1, 6), Color("6c6476"))
				x += 4
