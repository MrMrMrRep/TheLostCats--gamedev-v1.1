class_name NoisePulse
extends RefCounted
## Sound in a level. Nikki's casts, pokes and sustain ticks call
## NoisePulse.emit_pulse(): every node in the `hears_noise` group within `radius`
## px of `origin`, with no solid wall in between (a raycast on the world
## layer), gets hear(origin, source). Walls block sound, so you can hide noise
## behind them. Listeners can add their own `hearing_bonus` (px; pigeons
## hear 4 tiles further). Returns who heard it.

const MASK_WORLD := 1 << 0
const SHOW_TIME := 0.5

## Debug / feedback: the last pulses (origin, radius, time left) for the
## overlay and the ring the member draws.
static var recent: Array = []


static func emit_pulse(from: Node, origin: Vector2, radius: float, source: Node = null) -> Array:
	var heard := []
	if from == null or not from.is_inside_tree():
		return heard
	var tree := from.get_tree()
	var space := (from as Node2D).get_world_2d().direct_space_state if from is Node2D else null
	recent.append([origin, radius, SHOW_TIME])
	if recent.size() > 8:
		recent.pop_front()
	_ring(from, origin, radius)
	for n in tree.get_nodes_in_group(&"hears_noise"):
		var l := n as Node2D
		if l == null or not l.is_visible_in_tree():
			continue
		var bonus: float = l.get(&"hearing_bonus") if &"hearing_bonus" in l else 0.0
		var ear := l.global_position + Vector2(0, -8)
		if ear.distance_to(origin) > radius + bonus:
			continue
		if space and blocked(space, origin, ear, l):
			continue
		if l.has_method(&"hear"):
			l.hear(origin, source)
		heard.append(l)
	return heard


## True when a solid wall stands between `a` and `b`.
static func blocked(space: PhysicsDirectSpaceState2D, a: Vector2, b: Vector2, ignore: Node = null) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, MASK_WORLD)
	q.hit_from_inside = false
	if ignore is CollisionObject2D:
		q.exclude = [(ignore as CollisionObject2D).get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return false
	# One-way platforms and thin props (gates left open) don't stop sound.
	return not (hit.collider is NoteBridge)


## A quick expanding ring where the sound went off (feedback for the player).
static func _ring(from: Node, origin: Vector2, radius: float) -> void:
	var level := Level.of(from)
	var parent: Node = level if level else from.get_parent()
	if parent == null:
		return
	var ring := NoiseRing.new()
	ring.radius = radius
	parent.add_child(ring)
	ring.global_position = origin
