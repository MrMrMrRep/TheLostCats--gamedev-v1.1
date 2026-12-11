class_name MemberAbility
extends Node2D
## A band member's skills (skills v3, docs/skills.md). Two buttons:
##   A (J)  attack(): the member's primary (persuade, poke, slap, hack, sticks)
##   B (K)  the special: special_pressed() / special_held() / special_released()
##   L      the instrument: just the animation (no skill)
## Walk, jump, ropes, water and Joep's movement extras live in BandMember.
## Shared here: stamina costs (x the member's weight mult), hits on enemies
## (hit_enemy), pushing crates (Power >= the crate's), arming (hold B while
## switching away from Jay or the Germ: armed for 6 s) and Four + Slap: when
## one heavy's special goes off, an armed partner within reach fires too and
## the combo lands (radius 4, 2 dmg + 3 s stun, breaks every wall and floor).
## BandMember calls the hooks below each physics frame; input is member.in_*.

const TILE_PX := 24.0
const PUNCH_SIZE := Vector2(22, 22)
const PUNCH_COOLDOWN := 0.35
const MASK_WORLD := 1 << 0
const MASK_ENEMY := 1 << 3
const PUSH_SPEED := 70.0
const HINT := Color(0.75, 0.8, 1.0)

var member: BandMember
var config: StaminaConfig
var tuning: LevelTuning

## Lets Geoff's lines work on bouncers and other people (E on them).
var can_persuade := false
## Lets Joep use hack panels with E as well.
var can_hack := false
## Jay and the Germ: hold B while switching away to arm for Four + Slap.
var can_arm := false

var pushing := false
var _punch_cooldown := 0.0
var _b_down := false                        # B held since it was pressed (for release)
var _b_time := 0.0


func setup(m: BandMember) -> void:
	member = m
	config = m.stamina_config
	tuning = LevelTuning.get_default()


## Start of the frame, before any movement.
func physics_begin(delta: float) -> void:
	_punch_cooldown = maxf(_punch_cooldown - delta, 0.0)
	if busy():
		return
	if member.in_a_pressed:
		attack()
	if member.in_b_pressed:
		_b_down = true
		_b_time = 0.0
		special_pressed()
	elif _b_down and member.in_b_held:
		_b_time += delta
		special_held(delta, _b_time)
	elif _b_down:
		_b_down = false
		special_released(_b_time)
	if member.in_instrument_pressed:
		play_instrument()


## True while a skill has the member's hands full (a hack, a windup...).
func busy() -> bool:
	return false


# --- The two buttons (per member) -------------------------------------------

## A: the member's primary.
func attack() -> void:
	punch()


## B pressed / held / released. Most specials go off on press.
func special_pressed() -> void:
	special()


func special_held(_delta: float, _held: float) -> void:
	pass


func special_released(_held: float) -> void:
	pass


## The old single entry point (tests and the touch pad's B).
func special() -> void:
	pass


## The touch buttons' names (up to 6 letters).
func attack_label() -> String:
	return "HIT"


func special_label() -> String:
	return "SPCL"


func instrument_label() -> String:
	return "PLAY"


## L: get the instrument out and play (just the animation, no skill), or put it away.
func play_instrument() -> bool:
	if not member.is_on_floor():
		return false
	if member.playing_instrument():
		member.stop_instrument()
	else:
		member.start_instrument()
	return true


## A swing with whatever's in the selected slot (a mic stand): knocks small
## enemies back. Members whose A is something else still use it for items.
func punch() -> Array:
	if _punch_cooldown > 0.0:
		return []
	_punch_cooldown = PUNCH_COOLDOWN
	var weapon := member.held_weapon()
	var reach: float = weapon.weapon_reach if weapon else PUNCH_SIZE.x
	member.play_action(&"punch")
	Audio.sfx(&"punch")
	var center: Vector2 = member.global_position + Vector2(member.facing * (reach / 2.0 + 4.0), -14)
	var hits := query_box(center, Vector2(reach, PUNCH_SIZE.y), MASK_ENEMY)
	for body in hits:
		hit_enemy(body, 1 if weapon else 0, 0.6, &"melee")
	return hits


# --- Movement hooks ----------------------------------------------------------

## Return true to take over movement completely this frame (call member.move_body).
func custom_physics(_delta: float) -> bool:
	return false


## Jump pressed in the air without coyote time. Return true if used.
func air_jump() -> bool:
	return false


func locks_horizontal() -> bool:
	return false


func speed_mult() -> float:
	return PUSH_SPEED / member.profile.run_speed() if pushing else 1.0


func gravity_scale() -> float:
	return 1.0


func fall_cap(default_cap: float) -> float:
	return default_cap


## After the normal move_and_slide: heavy members push crates.
func physics_end(_delta: float) -> void:
	_push_crates()


## Damage after guards and the like (0 = blocked).
func reduce_damage(amount: int, _from: Vector2) -> int:
	return amount


func blocks_damage(from: Vector2) -> bool:
	return reduce_damage(1, from) <= 0


func on_beer() -> void:
	pass


func on_boosted() -> void:
	member.bark(&"boosted", true)


func on_landed(_fall_speed: float) -> void:
	pass


func on_hurt() -> void:
	pass


## Switched away: hold B while switching to arm (Jay, the Germ).
func on_deactivated() -> void:
	if can_arm and _b_down and member.in_b_held:
		arm()
	_b_down = false
	_b_time = 0.0
	reset_transient()


## Clear what shouldn't survive a switch (windups, channels).
func reset_transient() -> void:
	pushing = false


## Clear all ability state (respawn).
func reset() -> void:
	_punch_cooldown = 0.0
	_b_down = false
	_b_time = 0.0
	reset_transient()


# --- Stamina, arming, Four + Slap ---------------------------------------------

## Spend `cost` stamina x the member's weight mult. False (and a line) if too tired.
func pay(cost: float) -> bool:
	if member.stamina == null or not member.stamina.enabled or cost <= 0.0:
		return true
	if member.stamina.try_spend(cost * member.profile.stamina_mult):
		return true
	member.show_text("Too tired", HINT)
	return false


func arm() -> void:
	member.armed_left = tuning.arm_duration
	member.queue_redraw()
	member.show_text("Armed", member.profile.tint.lightened(0.3))


## Armed partner goes off by itself (no stamina, no extra combo check).
func auto_fire(_at: Vector2) -> void:
	pass


## A heavy special just went off (`kind`: slap or stomp). An armed partner in
## reach fires too, and Four + Slap lands. Returns true on a combo.
func heavy_special(kind: StringName) -> bool:
	if not can_arm:
		return false
	var r := LevelTuning.px(tuning.combo_radius_tiles)
	var tr := LevelTuning.px(tuning.combo_target_radius_tiles)
	for other in member.nearby_members(r * 3.0):
		if other.armed_left <= 0.0 or other.ability == null or not other.ability.can_arm or other.ability.get_script() == get_script():
			continue
		var d := other.global_position.distance_to(member.global_position)
		var target := _shared_target(other, tr)
		if d > r and target == null:
			continue
		other.armed_left = 0.0
		other.queue_redraw()
		other.ability.auto_fire(member.global_position)
		four_and_slap(member, other, target)
		return true
	return false


## The breakable within `radius` of both members (both sides of a wall count).
func _shared_target(other: BandMember, radius: float) -> Node2D:
	for b in member.get_tree().get_nodes_in_group(&"breakable"):
		if b.is_broken:
			continue
		var c: Vector2 = b.global_position + Vector2(0, -b.size.y / 2.0)
		if _rect_dist(b, member.global_position + Vector2(0, -12)) <= radius and _rect_dist(b, other.global_position + Vector2(0, -12)) <= radius:
			return b
		if c.distance_to(member.global_position) <= radius and c.distance_to(other.global_position) <= radius:
			return b
	return null


static func _rect_dist(b: Node2D, p: Vector2) -> float:
	var r := Rect2(b.global_position + Vector2(-b.size.x / 2.0, -b.size.y), b.size)
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	return q.distance_to(p)


## Four + Slap: Jay's slap and the Germ's stomp in the same beat.
static func four_and_slap(a: BandMember, b: BandMember, target: Node2D = null) -> void:
	var t := LevelTuning.get_default()
	var center := (a.global_position + b.global_position) / 2.0 + Vector2(0, -12)
	var radius := LevelTuning.px(t.combo_radius_tiles)
	Audio.sfx(&"pound")
	GameFeel.shake(a.get_tree(), 7.0, 0.4)
	GameFeel.hit_stop(a.get_tree())
	var level := Level.of(a)
	var flash := ComboFlash.new()
	(level if level else a.get_parent()).add_child(flash)
	flash.global_position = center
	flash.radius = radius
	for m in [a, b]:
		m.bark(&"combo", true)
	for e in all_enemies(a.get_tree()):
		if e.get(&"alive") and e.global_position.distance_to(center) <= radius:
			e.take_hit(t.combo_damage, center, t.combo_stun, &"combo")
	for brk in a.get_tree().get_nodes_in_group(&"breakable"):
		if brk == target or _rect_dist(brk, center) <= radius \
				or (_rect_dist(brk, a.global_position) <= radius and _rect_dist(brk, b.global_position) <= radius):
			brk.break_by(&"combo")
	if level:
		level.set_flag(&"combo_done")


# --- Hits and crates ------------------------------------------------------------

## Hit an enemy (Enemy, Rat, anything with take_hit). True if it landed.
func hit_enemy(body: Node, dmg: int, stun_time: float, how: StringName) -> bool:
	if body and body.has_method(&"take_hit"):
		return body.take_hit(dmg, member.global_position, stun_time, how)
	return false


## Walk into a crate to push it, if strong enough (Power >= its min_push_power).
func _push_crates() -> void:
	pushing = false
	if not member.is_on_floor() or member.in_dir == 0.0:
		return
	for i in member.get_slide_collision_count():
		var hit := member.get_slide_collision(i)
		var case: FlightCase = hit.get_collider() as FlightCase
		if case and signf(-hit.get_normal().x) == member.in_dir:
			if member.profile.power >= case.min_push_power:
				case.push(member.in_dir * PUSH_SPEED)
				pushing = true
			elif not case.carried:
				member.show_text("Too heavy", HINT)


# --- Helpers ----------------------------------------------------------------

## Other members within `radius` px in the same room, nearest first.
func nearby_members(radius: float) -> Array[BandMember]:
	return member.nearby_members(radius)


## Nodes in `group` within `radius` px of the member, nearest first.
func nearby_in_group(group: StringName, radius: float) -> Array:
	var pos := member.global_position + Vector2(0, -14)
	var out := []
	for n in member.get_tree().get_nodes_in_group(group):
		var n2 := n as Node2D
		if n2 and n2.is_visible_in_tree() and n2.global_position.distance_to(pos) <= radius:
			out.append(n2)
	out.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_squared_to(pos) < b.global_position.distance_squared_to(pos))
	return out


## Physics bodies/areas overlapping a box.
func query_box(center: Vector2, size: Vector2, mask: int, areas := false) -> Array:
	var shape := RectangleShape2D.new()
	shape.size = size
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, center)
	q.collision_mask = mask
	q.collide_with_areas = areas
	q.collide_with_bodies = not areas
	var out := []
	for hit in member.get_world_2d().direct_space_state.intersect_shape(q, 32):
		if not out.has(hit.collider):
			out.append(hit.collider)
	return out


## Breakables whose box touches a circle (or a box) around `center`.
func breakables_near(center: Vector2, radius: float) -> Array:
	var out := []
	for b in member.get_tree().get_nodes_in_group(&"breakable"):
		if not b.is_broken and _rect_dist(b, center) <= radius:
			out.append(b)
	return out


## Where spawned things (bubbles, bridges) go: the level, else the member's parent.
func spawn_parent() -> Node:
	var level := Level.of(member)
	return level if level else member.get_parent()


## Enemies (and rats) alive within `radius` px of `center`.
func enemies_near(center: Vector2, radius: float) -> Array:
	var out := []
	for e in all_enemies(member.get_tree()):
		if e.get(&"alive") and e.global_position.distance_to(center) <= radius:
			out.append(e)
	return out


## Every enemy and rat, once each.
static func all_enemies(tree: SceneTree) -> Array:
	var out := tree.get_nodes_in_group(&"enemy")
	for r in tree.get_nodes_in_group(&"rat"):
		if not out.has(r):
			out.append(r)
	return out


## Rats within `radius` px of `center` (alive ones).
func rats_near(center: Vector2, radius: float) -> Array:
	var out := []
	for rat in member.get_tree().get_nodes_in_group(&"rat"):
		if rat.alive and rat.global_position.distance_to(center) <= radius:
			out.append(rat)
	return out

