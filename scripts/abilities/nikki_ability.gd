class_name NikkiAbility
extends MemberAbility
## Nikki (2, Guitar): long-range paths and a poke. Loud: everything he plays
## is real noise (NoisePulse.emit_pulse; walls block it).
## A: poke. A bolt of feedback, 10 tiles (aim with the arrows: ahead, up, down
##    or diagonal), 1 dmg + a 1-tile flinch, 0.6 s between two. It also hits
##    things on ropes and pins (group `pokeable`). Alerts 8 tiles around him.
## B: Riff bridge. 6 tiles of notes from his front foot (hold up / down: it
##    rises / falls 1 tile over its length), 5 s. Boosted: 9 tiles, 8 s.
##    Switch away while it's up and he holds the note (NoteBridge.sustained):
##    it stays until he's selected again and moves or casts, pulsing 6 tiles
##    of noise every 1.5 s. One bridge at a time. Alerts 8 tiles on cast.

const POKE_SPEED := 600.0                   # the bolt's look (the hit is instant)
const POKE_HIT := 10.0                      # px either side of the line

var bridge: NoteBridge
var _poke_cd := 0.0
var _parked := false                        # he was switched away holding the note


func physics_begin(delta: float) -> void:
	_poke_cd = maxf(_poke_cd - delta, 0.0)
	if _parked and member.is_active and (member.in_dir != 0.0 or member.in_jump_pressed or member.in_b_pressed):
		_parked = false
		if is_instance_valid(bridge):
			bridge.end_sustain()
	super(delta)


func attack() -> void:
	poke()


## A: poke in the held direction. Returns what it hit (or null).
func poke(dir := Vector2.ZERO) -> Node:
	if _poke_cd > 0.0:
		return null
	if not pay(config.poke_cost if config else 0.0):
		return null
	_poke_cd = tuning.poke_cooldown
	if dir == Vector2.ZERO:
		dir = aim()
	member.play_action(&"instrument")
	member.bark(&"poke")
	Audio.sfx(&"switch", 0.0)
	var from := member.global_position + Vector2(member.facing * 8.0, -18)
	var reach := LevelTuning.px(tuning.poke_range_tiles)
	var hit := _first_hit(from, dir, reach)
	var end: Vector2 = from + dir * reach
	if hit.size() > 0:
		end = hit[1]
	var bolt := PokeBolt.new()
	bolt.to = end - from
	spawn_parent().add_child(bolt)
	bolt.global_position = from
	if hit.size() > 0 and hit[0] != null:
		var target: Node = hit[0]
		if target.has_method(&"take_hit"):
			target.take_hit(1, from, 0.0, &"poke")
		elif target.has_method(&"on_poke"):
			target.on_poke(member)
		elif target is Breakable:
			target.break_by(&"poke")
	_alert(LevelTuning.px(tuning.alert_radius_tiles))
	return hit[0] if hit.size() > 0 else null


## The arrows aim the poke: ahead (facing), up, down or diagonal.
func aim() -> Vector2:
	var d := Vector2(member.in_dir, member.in_vertical)
	if member.in_vertical == 0.0:
		d = Vector2(member.facing, 0)
	return d.normalized()


## [node or null, hit point] for the first enemy / pokeable / wall on the line.
func _first_hit(from: Vector2, dir: Vector2, reach: float) -> Array:
	var space := member.get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(from, from + dir * reach, MASK_WORLD)
	q.exclude = [member.get_rid()]
	var wall := space.intersect_ray(q)
	var wall_d := reach
	var wall_node: Node = null
	if not wall.is_empty():
		wall_d = from.distance_to(wall.position)
		if wall.collider is Breakable:
			wall_node = wall.collider
	var best: Node = null
	var best_d := wall_d
	var candidates := all_enemies(member.get_tree()) + member.get_tree().get_nodes_in_group(&"pokeable")
	for n in candidates:
		var n2 := n as Node2D
		if n2 == null or not n2.is_visible_in_tree() or (n2.get(&"alive") == false):
			continue
		var c: Vector2 = n2.global_position + (n2.poke_offset() if n2.has_method(&"poke_offset") else Vector2(0, -6))
		var t := (c - from).dot(dir)
		if t < 0.0 or t > best_d:
			continue
		if (from + dir * t).distance_to(c) <= POKE_HIT:
			best = n2
			best_d = t
	if best:
		return [best, from + dir * best_d]
	if not wall.is_empty():
		return [wall_node, wall.position]
	return []


# --- Riff bridge ----------------------------------------------------------------

func special_pressed() -> void:
	cast_bridge(int(signf(-member.in_vertical)))


## Old name (tests, levels): a bridge ahead, or rising with `ramp`.
func guitar_solo(ramp := false) -> NoteBridge:
	return cast_bridge(1 if ramp else 0, true)


func bridge_ready() -> bool:
	return true


## Cast a bridge: `rise` +1 up, -1 down, 0 level. Returns the bridge.
## No chaining bridges across a pit: she has to stand on real floor to play.
func _on_bridge() -> bool:
	if not member.is_on_floor():
		return false
	for i in member.get_slide_collision_count():
		if member.get_slide_collision(i).get_collider() is NoteBridge:
			return true
	return false


func cast_bridge(rise := 0, free := false) -> NoteBridge:
	if _on_bridge():
		FloatText.spawn(member.get_parent(), member.global_position + Vector2(0, -36), "Need solid ground", Color("e0d0a0"))
		return null
	if not free and not pay(config.bridge_cost if config else 0.0):
		return null
	if is_instance_valid(bridge):
		bridge.dismiss()
	_parked = false
	var boosted := member.is_boosted()
	var tiles := tuning.bridge_boost_tiles if boosted else tuning.bridge_max_tiles
	var run := LevelTuning.px(tiles)
	var lift := LevelTuning.px(tuning.bridge_rise_tiles) * rise
	member.play_action(&"instrument")
	member.bark(&"bridge")
	Audio.sfx(&"switch", 0.0)
	var f := member.facing
	var feet := member.global_position
	var x0 := feet.x + f * 6.0              # his front foot
	var nb := NoteBridge.new()
	var length := Vector2(run, lift).length()
	nb.size = Vector2(length, NoteBridge.HEIGHT)
	nb.lifetime = tuning.bridge_boost_duration if boosted else tuning.bridge_duration
	nb.caster = member
	nb.boosted = boosted
	nb.pulse_radius = LevelTuning.px(tuning.sustain_radius_tiles + (tuning.boost_alert_bonus_tiles if boosted else 0.0))
	nb.pulse_interval = tuning.sustain_pulse_interval
	nb.grace = tuning.sustain_grace
	# The platform's own x always runs left to right (its one-way side stays on top).
	var slope := atan2(lift, run)
	var top_left: Vector2
	if f > 0:
		top_left = Vector2(x0, feet.y)
		nb.rotation = -slope
	else:
		top_left = Vector2(x0 - run, feet.y - lift)
		nb.rotation = slope
	spawn_parent().add_child(nb)
	nb.global_position = top_left
	bridge = nb
	_alert(LevelTuning.px(tuning.alert_radius_tiles))
	return nb


## Switched away with the bridge up: he holds the note.
func on_deactivated() -> void:
	if is_instance_valid(bridge) and not bridge.ending:
		bridge.sustained = true
		_parked = true
	super()


func _alert(radius: float) -> void:
	if member.is_boosted():
		radius += LevelTuning.px(tuning.boost_alert_bonus_tiles)
	var heard := NoisePulse.emit_pulse(member, member.global_position + Vector2(0, -14), radius, member)
	for h in heard:
		if h is Enemy and h.state == Enemy.State.ALERT:
			member.bark(&"alert")
			break


func on_beer() -> void:
	pass


func reset() -> void:
	super()
	_poke_cd = 0.0
	_parked = false
	if is_instance_valid(bridge):
		bridge.queue_free()
	bridge = null


func attack_label() -> String:
	return "POKE"


func special_label() -> String:
	return "BRIDGE"
