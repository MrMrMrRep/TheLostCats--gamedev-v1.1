class_name JoepAbility
extends MemberAbility
## Sexy Joep (4, Keys): the band's vertical solution. Light and quick, with a
## double jump, wall slide + wall jump and crouch-crawl (profile extras; the
## jumps are handled here).
## A: hack. Stand at a hack panel, lock, camera or amp (1.7 tiles) and hold
##    still for a 1.0 s channel ("Patching..."); moving or a hit cancels it.
## B: boost the nearest bandmate within 3 tiles: 8 s of stronger skills
##    (Nikki's bridge 9 tiles, Jay's slap 5, the Germ's stomp radius 3...).
## Head-bop (his only attack): land on a small enemy for 1 dmg; it refunds
##    the double jump. Doesn't work on big ones.

const WALL_KICK_X := 150.0
const WALL_LOCK := 0.14
const BOP_BOX := Vector2(12, 10)

var hack_target: Node
var hack_left := 0.0
var _wall_lock := 0.0


func setup(m: BandMember) -> void:
	super(m)
	can_hack = true


func physics_begin(delta: float) -> void:
	_wall_lock = maxf(_wall_lock - delta, 0.0)
	if hack_target:
		if member.in_dir != 0.0 or member.in_jump_pressed or not is_instance_valid(hack_target):
			cancel_hack("Hack cancelled")
		else:
			hack_left -= delta
			queue_redraw()
			if hack_left <= 0.0:
				_finish_hack()
	super(delta)


func busy() -> bool:
	return hack_target != null


func attack() -> void:
	start_hack()


## A: start hacking the nearest hackable in reach. Returns it (or null).
func start_hack(target: Node = null) -> Node:
	if target == null:
		for t in nearby_in_group(&"hackable", LevelTuning.px(tuning.hack_range_tiles)):
			if not t.has_method(&"can_hack") or t.can_hack(member):
				target = t
				break
	if target == null:
		member.show_text("Nothing to hack", HINT)
		return null
	if not pay(config.hack_cost if config else 0.0):
		return null
	hack_target = target
	hack_left = tuning.hack_channel
	member.bark(&"hack")
	member.play_action(&"special")
	if target.has_method(&"hack_started"):
		target.hack_started(member)
	queue_redraw()
	return target


## Old name: hack the nearest thing right now (tests, a wall plug's reach).
func hack_nearest() -> Node:
	for target in nearby_in_group(&"hackable", LevelTuning.px(tuning.hack_range_tiles)):
		if target.hack(member):
			member.play_action(&"special")
			return target
	member.show_text("Nothing to hack", HINT)
	return null


func _finish_hack() -> void:
	var t := hack_target
	hack_target = null
	queue_redraw()
	if t.hack(member):
		Audio.sfx(&"switch")
	elif t.has_method(&"fail_text"):
		member.show_text(t.fail_text(), HINT)


func cancel_hack(text := "") -> void:
	if hack_target == null:
		return
	if hack_target and is_instance_valid(hack_target) and hack_target.has_method(&"hack_cancelled"):
		hack_target.hack_cancelled(member)
	hack_target = null
	if text != "":
		member.show_text(text, HINT)
	queue_redraw()


func custom_physics(delta: float) -> bool:
	if hack_target == null:
		return false
	member.velocity.x = move_toward(member.velocity.x, 0.0, 900.0 * delta)
	return false


func locks_horizontal() -> bool:
	return hack_target != null or _wall_lock > 0.0


# --- Boost ----------------------------------------------------------------------

func special_pressed() -> void:
	boost_nearest()


func special() -> void:
	boost_nearest()


## B: boost the nearest bandmate within 3 tiles. Returns them (or null).
func boost_nearest() -> BandMember:
	var others := nearby_members(LevelTuning.px(tuning.boost_range_tiles))
	if others.is_empty():
		member.show_text("Nobody close enough", HINT)
		return null
	if not pay(config.boost_cost if config else 0.0):
		return null
	var ally: BandMember = others[0]
	ally.boost(tuning.boost_duration)
	member.bark(&"boost", true)
	member.play_action(&"special")
	Audio.sfx(&"switch", 0.0)
	return ally


# --- Double jump, wall jump, head-bop -----------------------------------------

func air_jump() -> bool:
	var wall := _wall_side()
	if wall != 0.0 and member.profile.can_wall_jump and member.wet_walls <= 0:
		member.jump_with(member.profile.jump_velocity_for(member.profile.wall_jump_tiles))
		member.velocity.x = -wall * WALL_KICK_X
		member.facing = -wall
		_wall_lock = WALL_LOCK
		member.bark(&"wall_jump")
		return true
	if member.air_jumps_left > 0:
		member.air_jumps_left -= 1
		member.jump_with(member.profile.jump_velocity_for(member.profile.air_jump_tiles))
		GameFeel.dust(member.get_parent(), member.global_position, 0.6)
		return true
	return false


## -1 / +1 when a wall is right beside him in the air (0: none).
func _wall_side() -> float:
	if member.is_on_floor():
		return 0.0
	for side in [member.in_dir, member.facing, -member.facing]:
		if side != 0.0 and member.test_move(member.global_transform, Vector2(side * 3.0, 0)):
			return side
	return 0.0


func physics_end(delta: float) -> void:
	super(delta)
	if member._air_speed <= 0.0:              # only coming down onto them
		return
	var feet := member.global_position + Vector2(0, 2)
	for e in enemies_near(feet, 24.0):
		if not e.is_small():
			continue
		var top: float = e.global_position.y - (e._size().y if e.has_method(&"_size") else 8.0)
		if absf(e.global_position.x - feet.x) <= BOP_BOX.x and feet.y >= top - 2.0 and feet.y <= top + BOP_BOX.y:
			if hit_enemy(e, 1, 0.0, &"headbop"):
				member.velocity.y = member.profile.jump_velocity_for(1.5)
				member.air_jumps_left = member.profile.air_jumps
				member.bark(&"head_bop")
				Audio.sfx(&"squeak")
				return


func on_hurt() -> void:
	cancel_hack()


func reset_transient() -> void:
	super()
	if hack_target:
		cancel_hack()
	_wall_lock = 0.0


func _draw() -> void:
	if hack_target == null:
		return
	var k := 1.0 - hack_left / tuning.hack_channel
	draw_rect(Rect2(-10, -40, 20, 3), Color(0.1, 0.1, 0.15, 0.7))
	draw_rect(Rect2(-10, -40, 20 * k, 3), Color("c77dff"))


func attack_label() -> String:
	return "HACK"


func special_label() -> String:
	return "BOOST"
