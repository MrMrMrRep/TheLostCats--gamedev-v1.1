class_name GeoffAbility
extends MemberAbility
## Geoff (vocals).
## Special (B): persuade. The voice and the charm talk the nearest person out
## of the way: bouncers, the grumpy sound guy, security, bartenders, early-bird
## fans, managers, and open staff-only doors. Rats and machines don't listen.
## (E on a person works too, up close.) Costs stamina.
## While he's the one selected, everything is cheaper (Game.price()).

const CHARM_RANGE := 80.0


func setup(m: BandMember) -> void:
	super(m)
	can_persuade = true


func special() -> void:
	if charm_target() == null:
		if not rats_near(member.global_position, CHARM_RANGE).is_empty():
			member.show_text("Can't charm a rat", Color(0.75, 0.8, 1.0))
		elif not nearby_in_group(&"hackable", CHARM_RANGE).is_empty():
			member.show_text("Machines don't listen", Color(0.75, 0.8, 1.0))
		else:
			member.show_text("Nobody to charm", Color(0.75, 0.8, 1.0))
		return
	if not member.stamina.try_spend(config.charm_cost if config else 0.0):
		member.show_text("Too tired", Color(0.75, 0.8, 1.0))
		return
	member.play_action(&"special")
	charm()


## Persuade the nearest person or staff door in range. Returns who (or null).
func charm() -> Node:
	var target := charm_target()
	if target:
		Audio.sfx(&"talk", 0.0)
		target.persuade(member)
	return target


func charm_target() -> Node:
	for p in nearby_in_group(&"persuadable", CHARM_RANGE):
		if not p.persuaded:
			return p
	return null


func special_label() -> String:
	return "TALK"
