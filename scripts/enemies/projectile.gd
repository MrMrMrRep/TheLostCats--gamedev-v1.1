class_name Projectile
extends Area2D
## A thrown or fired thing: a taser bolt, a wrench, a bottle. Flies at
## `velocity` (with `fall` for arcs), hurts the first band member it
## touches (the Germ's guard blocks it from the front: ability.blocks_damage),
## and breaks on walls. Gone after `life` seconds.

var velocity := Vector2.ZERO
var fall := 0.0                            # px/s² (arcs)
var damage := 1
var life := 3.0
var color := Color("e8e2d0")
var length := 6.0
var source: Node


func _ready() -> void:
	collision_layer = 1 << 4                # hazard
	collision_mask = (1 << 0) | (1 << 2)    # world + player
	monitorable = false
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 3.0
	col.shape = c
	add_child(col)
	body_entered.connect(_on_body)
	add_to_group(&"projectile")
	z_index = 5


func _physics_process(delta: float) -> void:
	velocity.y += fall * delta
	global_position += velocity * delta
	rotation += delta * 8.0 if fall > 0.0 else 0.0
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body(body: Node) -> void:
	if body is BandMember:
		if not body.is_dead:
			body.hurt(damage, global_position - velocity.normalized() * 8.0)
		queue_free()
	elif body.is_in_group(&"enemy"):
		return
	else:
		queue_free()


func _draw() -> void:
	draw_line(Vector2(-length / 2.0, 0), Vector2(length / 2.0, 0), color, 2.0)
	draw_circle(Vector2(length / 2.0, 0), 1.5, color.lightened(0.3))


## Throw from `from` to land on `to` in `time` seconds (an arc), or straight
## at `speed` when gravity is 0.
static func launch(parent: Node, from: Vector2, to: Vector2, arc_gravity: float, time: float, col: Color, by: Node = null) -> Projectile:
	var p := Projectile.new()
	p.fall = arc_gravity
	p.color = col
	p.source = by
	if arc_gravity > 0.0:
		p.velocity = Vector2((to.x - from.x) / time, (to.y - from.y) / time - 0.5 * arc_gravity * time)
	else:
		p.velocity = (to - from).normalized() * (from.distance_to(to) / time)
	parent.add_child(p)
	p.global_position = from
	return p
