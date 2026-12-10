class_name JoepAbility
extends MemberAbility
## Joep (keys).
## Special (B): hack the nearest electrical thing within reach: hack panels,
## electronic door locks, security cameras, amps. A wall plug wired to a device
## reaches it through the wall. (E on a hack panel works too.)
## Beer bonus: quick for 5 s.

const HACK_RANGE := 40.0
const BEER_SPEED := 1.3
const BEER_TIME := 5.0

var _quick_left := 0.0


func setup(m: BandMember) -> void:
	super(m)
	can_hack = true


func physics_begin(delta: float) -> void:
	_quick_left = maxf(_quick_left - delta, 0.0)
	super(delta)


func special() -> void:
	hack_nearest()


## Hack the nearest hackable within reach. Returns what was hacked (or null).
func hack_nearest() -> Node:
	for target in nearby_in_group(&"hackable", HACK_RANGE):
		if target.hack(member):
			member.play_action(&"special")
			return target
	member.show_text("Nothing to hack", Color(0.75, 0.8, 1.0))
	return null


func speed_mult() -> float:
	return BEER_SPEED if _quick_left > 0.0 else 1.0


func on_beer() -> void:
	_quick_left = BEER_TIME


func reset() -> void:
	super()
	_quick_left = 0.0


func special_label() -> String:
	return "HACK"
