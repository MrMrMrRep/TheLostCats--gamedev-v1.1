class_name NikkiAbility
extends MemberAbility
## Nikki (guitar).
## Special (B): a temporary bridge. Her riff turns into a platform of notes
## the whole band can stand on: a bridge straight ahead, or with up held a
## ramp rising 5 tiles (walkable for everyone). It fades after a few seconds
## (NoteBridge). Costs stamina and needs a moment between two.
## Beer bonus: members within 2 tiles heal 1 HP too.

const BRIDGE_LENGTH := 168.0                # 7 tiles
const BRIDGE_TIME := 8.0
const RAMP_RUN := 180.0                     # 7.5 tiles across...
const RAMP_RISE := 124.0                    # ...a touch over 5 tiles up (about 35 degrees: walkable)
const AURA_RADIUS := 48.0

var _cooldown := 0.0


func physics_begin(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	super(delta)


func special() -> void:
	if _cooldown > 0.0:
		member.show_text("Not yet...", Color(0.75, 0.8, 1.0))
		return
	if not member.stamina.try_spend(config.solo_cost if config else 0.0):
		member.show_text("Too tired", Color(0.75, 0.8, 1.0))
		return
	_cooldown = config.instrument_cooldown if config else 0.0
	member.play_action(&"instrument")
	guitar_solo(member.in_vertical < 0.0)


## Ready to play another bridge (tests and the HUD).
func bridge_ready() -> bool:
	return _cooldown <= 0.0


## Play a bridge ahead, or a ramp going up with `ramp`. Returns the platform.
func guitar_solo(ramp := false) -> NoteBridge:
	Audio.sfx(&"switch", 0.0)
	var f := member.facing
	var feet := member.global_position
	if not ramp:
		var x0 := feet.x + f * 10.0
		return _note_platform(Vector2(x0 if f > 0 else x0 - BRIDGE_LENGTH, feet.y), BRIDGE_LENGTH, 0.0)
	# The platform's own x runs along the ramp, always left to right, so its
	# one-way side stays on top: from her feet up to the right, or from the
	# top end down to her feet on the left.
	var slope := atan2(RAMP_RISE, RAMP_RUN)
	var length := Vector2(RAMP_RUN, RAMP_RISE).length()
	if f > 0:
		return _note_platform(feet + Vector2(10, 2), length, -slope)
	return _note_platform(feet + Vector2(-10 - RAMP_RUN, 2 - RAMP_RISE), length, slope)


func on_beer() -> void:
	for m in nearby_members(AURA_RADIUS):
		m.health.heal(1)


func reset() -> void:
	super()
	_cooldown = 0.0


func _note_platform(top_left: Vector2, width: float, angle: float) -> NoteBridge:
	var nb := NoteBridge.new()
	nb.size = Vector2(width, NoteBridge.HEIGHT)
	nb.lifetime = BRIDGE_TIME
	nb.rotation = angle
	spawn_parent().add_child(nb)
	nb.global_position = top_left
	return nb


func special_label() -> String:
	return "BRIDGE"
