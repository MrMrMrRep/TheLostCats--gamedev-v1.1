class_name JayAbility
extends MemberAbility
## Jay (bass). Walks into flight cases to push them.
## Special (B): lift and throw heavy things. Next to a flight case: lift it
## over his head (slower walk, drains stamina; drops it when he runs out), B
## again throws it. Next to a band member: throws them up (~4 tiles).

const PUSH_SPEED := 70.0
const CARRY_MULT := 0.7
const CARRY_OFFSET := Vector2(0, -30)       # the case's bottom, over his head
const LIFT_RANGE := 8.0                     # px gap to a case he can grab
const THROW_RANGE := 22.0
const THROW_HEIGHT_TILES := 4.3
const CASE_THROW := Vector2(220, -160)

var carrying: FlightCase
var pushing := false


func physics_begin(delta: float) -> void:
	if carrying:
		member.stamina.spend(config.lift_per_sec * delta if config else 0.0)
		if member.stamina.is_exhausted:
			drop()
	super(delta)


func special() -> void:
	if carrying:
		throw_case()
		return
	var others := nearby_members(THROW_RANGE)
	if not others.is_empty() and member.is_on_floor() and others[0].is_on_floor():
		throw_member(others[0])
		return
	var case := _case_in_front()
	if case and member.is_on_floor():
		lift(case)
		return
	member.show_text("Nothing heavy here", Color(0.75, 0.8, 1.0))


func lift(case: FlightCase) -> void:
	if member.stamina.is_exhausted:
		member.show_text("Too tired", Color(0.75, 0.8, 1.0))
		return
	carrying = case
	case.lift()
	member.play_action(&"special")
	_place_case()


func throw_case() -> void:
	var case := carrying
	carrying = null
	member.play_action(&"throw")
	case.throw(Vector2(member.facing * CASE_THROW.x, CASE_THROW.y))


## Put it down in front of him (out of stamina, or hurt).
func drop() -> void:
	if carrying == null:
		return
	var case := carrying
	carrying = null
	case.global_position = member.global_position + Vector2(member.facing * 20.0, -6)
	case.throw(Vector2.ZERO)


func throw_member(other: BandMember) -> void:
	var height: float = THROW_HEIGHT_TILES * TILE_PX
	other.velocity = Vector2(member.facing * 50.0, -sqrt(2.0 * other.gravity_value() * height))
	member.play_action(&"throw")


func speed_mult() -> float:
	if carrying:
		return CARRY_MULT
	if pushing:
		return PUSH_SPEED / member.profile.run_speed()
	return 1.0


func physics_end(_delta: float) -> void:
	pushing = false
	if carrying:
		_place_case()
		member.anim_override = &""
		return
	if not member.is_on_floor() or member.in_dir == 0.0:
		return
	for i in member.get_slide_collision_count():
		var hit := member.get_slide_collision(i)
		var case: FlightCase = hit.get_collider() as FlightCase
		if case and signf(-hit.get_normal().x) == member.in_dir:
			case.push(member.in_dir * PUSH_SPEED)
			pushing = true


func on_hurt() -> void:
	drop()


func reset() -> void:
	super()
	if carrying and is_instance_valid(carrying):
		carrying.reset_state()
	carrying = null
	pushing = false


func on_deactivated() -> void:
	drop()                                  # don't leave a case floating over an idle Jay
	super()


func _place_case() -> void:
	carrying.global_position = member.global_position + CARRY_OFFSET


func _case_in_front() -> FlightCase:
	var hit := member.move_and_collide(Vector2(member.facing * LIFT_RANGE, 0), true)
	return hit.get_collider() as FlightCase if hit else null


func special_label() -> String:
	return "LIFT"
