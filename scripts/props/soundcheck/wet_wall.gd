class_name WetWall
extends Area2D
## A wet wall (map `w`): no wall slide or wall jump next to it. A strip just
## in front of the wall's face. Origin = top-left; `size` px.

@export var size := Vector2(8, 48)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2
	monitorable = false
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	col.shape = r
	col.position = size / 2.0
	add_child(col)
	body_entered.connect(func(b: Node) -> void:
		if b is BandMember: b.wet_walls += 1)
	body_exited.connect(func(b: Node) -> void:
		if b is BandMember: b.wet_walls = maxi(b.wet_walls - 1, 0))


func _draw() -> void:
	for y in range(2, int(size.y), 7):
		draw_line(Vector2(size.x * 0.5, y), Vector2(size.x * 0.5, y + 4), Color(0.55, 0.75, 0.95, 0.7), 1.0)
