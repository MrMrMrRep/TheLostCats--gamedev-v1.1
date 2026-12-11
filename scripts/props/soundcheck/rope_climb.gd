class_name RopeClimb
extends Area2D
## A rope (map `|`): anyone climbs it with up / down (BandMember._climb).
## Origin = the top; `length` px down.

@export var length := 96.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2
	monitorable = false
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(10, length)
	col.shape = r
	col.position = Vector2(0, length / 2.0)
	add_child(col)
	body_entered.connect(func(b: Node) -> void:
		if b is BandMember: b.ropes += 1)
	body_exited.connect(func(b: Node) -> void:
		if b is BandMember:
			b.ropes = maxi(b.ropes - 1, 0)
			if b.ropes == 0: b.climbing = false)


func _draw() -> void:
	draw_line(Vector2(0, 0), Vector2(0, length), Color("b08a5a"), 2.0)
	for y in range(6, int(length), 10):
		draw_line(Vector2(-1, y), Vector2(1, y + 3), Color("7a5a3a"), 1.0)
