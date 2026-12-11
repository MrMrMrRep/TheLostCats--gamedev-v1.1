class_name FreqShot
extends Node2D
## A shot from the frequency gun (ItemData.gun, GunHand): a bolt of teal
## signal that flies straight, any of 8 ways, up to the item's range. It hits
## the first thing on its line: an enemy (damage + stun), something on a rope
## or pin (`pokeable`: cut, like Nikki's poke), something breakable (as a
## poke would), or a wall. Where it hits: a FreqZap. Art: SpriteCook
## (tools/spritecook/freq_gun.py), 5 frames, the head on the right.

const SHEET := preload("res://assets/sprites/items/freq_gun/freq_shot.png")
const FRAMES := 5
const FPS := 16.0
const SCALE := 0.4                          # the art is at twice the band's density, and long
const HIT_RADIUS := 7.0                     # px from the line to the body
const MASK_WORLD := 1 << 0

var dir := Vector2.RIGHT
var item: ItemData
var shooter: Node2D

var travelled := 0.0
var _t := 0.0
var _done := false
var _skip: Array = []                       # enemies it went through (fans, the dead)


func _ready() -> void:
	z_index = 5
	rotation = dir.angle()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _done or item == null:
		return
	var reach := LevelTuning.px(item.shot_range_tiles)
	var step := minf(item.shot_speed * delta, reach - travelled)
	var from := global_position
	while true:
		var hit := _first_hit(from, step)
		if hit.is_empty():
			break
		if _hit(hit[0], hit[1]):
			return
		_skip.append(hit[0])                # it didn't take it: fly on through
	global_position = from + dir * step
	travelled += step
	if travelled >= reach - 0.01:
		_end(global_position, 0.5)


## [node or null, point] for the first enemy / pokeable / wall within `step`.
func _first_hit(from: Vector2, step: float) -> Array:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(from, from + dir * step, MASK_WORLD)
	if shooter is CollisionObject2D:
		q.exclude = [shooter.get_rid()]
	var wall := space.intersect_ray(q)
	var best: Node = null
	var best_d := step if wall.is_empty() else from.distance_to(wall.position)
	var candidates: Array = MemberAbility.all_enemies(get_tree()) + get_tree().get_nodes_in_group(&"pokeable")
	var to := from + dir * best_d
	for n in candidates:
		var n2 := n as Node2D
		if n2 == null or _skip.has(n2) or not n2.is_visible_in_tree() or n2.get(&"alive") == false:
			continue
		# its body: a point (ropes, pins), or a post from its feet up to its height
		var a: Vector2 = n2.global_position + (n2.poke_offset() if n2.has_method(&"poke_offset") else Vector2(0, -2))
		var b := a
		if not n2.has_method(&"poke_offset"):
			var h: float = n2._size().y if n2.has_method(&"_size") else (10.0 if n2.has_method(&"is_small") and n2.is_small() else 24.0)
			b = a - Vector2(0, maxf(h - 2.0, 0.0))
		var pts := Geometry2D.get_closest_points_between_segments(from, to, a, b)
		if pts[0].distance_to(pts[1]) > HIT_RADIUS:
			continue
		var t := from.distance_to(pts[0])
		if t < best_d or best == null:
			best = n2
			best_d = t
	if best:
		return [best, from + dir * best_d]
	if not wall.is_empty():
		return [wall.collider if wall.collider is Breakable else null, wall.position]
	return []


## Hit `target` (null: a wall) at `at`. False when it went through it.
func _hit(target: Node, at: Vector2) -> bool:
	if target != null:
		if target.has_method(&"take_hit"):
			if not target.take_hit(item.shot_damage, at - dir * 8.0, item.shot_stun, &"zap"):
				return false
		elif target.has_method(&"on_poke"):
			target.on_poke(shooter)
		elif target is Breakable:
			target.break_by(&"poke")
	Audio.sfx(&"freq_zap")
	_end(at, 1.0)
	return true


func _end(at: Vector2, size: float) -> void:
	_done = true
	var zap := FreqZap.new()
	zap.size = size
	get_parent().add_child(zap)
	zap.global_position = at
	queue_free()


func _draw() -> void:
	var w := SHEET.get_width() / float(FRAMES)
	var h := float(SHEET.get_height())
	# Just out of the muzzle the tail is still in the gun: only what has flown shows.
	var shown := minf(w, (travelled + 6.0) / SCALE)
	var frame := int(_t * FPS) % FRAMES
	var src := Rect2(frame * w + w - shown, 0, shown, h)
	draw_texture_rect_region(SHEET, Rect2(-shown * SCALE, -h * SCALE / 2.0, shown * SCALE, h * SCALE), src)
	draw_circle(Vector2(-1, 0), 4.0, Color(StaticPalette.CYAN, 0.22))
