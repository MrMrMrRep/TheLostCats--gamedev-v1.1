class_name GeoffAbility
extends MemberAbility
## Geoff (1, Singer): lead vocals, the rare Showstopper, always getting lost.
## A: persuade the nearest person (bouncers, staff, managers; staff-only doors)
##    within 3.3 tiles. Rats, enemies on the attack and machines don't listen.
## B: Showstopper. Hold to charge ("One more chorus—", 0.6 s), release:
##    "EVERYBODY!" Everyone in 12 tiles stops: security and roadies turn into
##    fans, crowds stampede to the bar, animals freeze. 1-2 per level: the
##    Level keeps the charges (one fills over 90 s with Geoff around, 45 s
##    boosted). While he's selected everything is cheaper too (Game.price()).

var charging := false
var charged := false
var _charge := 0.0


func setup(m: BandMember) -> void:
	super(m)
	can_persuade = true


func attack() -> void:
	persuade_nearest()


## A: talk the nearest person out of the way. Returns who (or null).
func persuade_nearest() -> Node:
	var target := charm_target()
	if target == null:
		if not enemies_near(member.global_position, LevelTuning.px(tuning.persuade_range_tiles)).is_empty():
			member.show_text("They're not listening", HINT)
		elif not nearby_in_group(&"hackable", LevelTuning.px(tuning.persuade_range_tiles)).is_empty():
			member.show_text("Machines don't listen", HINT)
		else:
			member.show_text("Nobody to talk to", HINT)
		return null
	if not pay(config.persuade_cost if config else 0.0):
		return null
	member.play_action(&"special")
	member.bark(&"persuade")
	Audio.sfx(&"talk", 0.0)
	target.persuade(member)
	return target


## Old name (levels and tests): persuade right now, no stamina check.
func charm() -> Node:
	var target := charm_target()
	if target:
		Audio.sfx(&"talk", 0.0)
		target.persuade(member)
	return target


func charm_target() -> Node:
	for p in nearby_in_group(&"persuadable", LevelTuning.px(tuning.persuade_range_tiles)):
		if not p.persuaded:
			return p
	return null


# --- Showstopper ----------------------------------------------------------------

func special_pressed() -> void:
	if charges() <= 0:
		member.show_text("No Showstopper left" if charges() == 0 else "Not yet", HINT)
		return
	if not member.is_on_floor():
		return
	charging = true
	charged = false
	_charge = 0.0
	member.bark(&"charge", true)
	member.play_action(&"special")


func special_held(delta: float, _held: float) -> void:
	if not charging:
		return
	_charge += delta
	if not charged and _charge >= tuning.showstopper_windup:
		charged = true
		Audio.sfx(&"switch", 0.0)
	queue_redraw()


func special_released(_held: float) -> void:
	if not charging:
		return
	charging = false
	queue_redraw()
	if charged:
		charged = false
		showstopper()


## The burst. Returns how many things it reached.
func showstopper() -> int:
	var level := Level.of(member)
	if level and not level.use_showstopper():
		return 0
	member.bark(&"release", true)
	Audio.sfx(&"pound")
	GameFeel.shake(member.get_tree(), 6.0, 0.5)
	var radius := LevelTuning.px(tuning.showstopper_radius_tiles)
	var center := member.global_position + Vector2(0, -14)
	var flash := ShowstopperFlash.new()
	flash.radius = radius
	spawn_parent().add_child(flash)
	flash.global_position = center
	var n := 0
	for e in enemies_near(center, radius):
		e.take_hit(0, center, 4.0, &"showstopper")
		n += 1
	for s in member.get_tree().get_nodes_in_group(&"showstopper"):
		if not s is Node2D:
			continue
		var d: float = s.distance_to(center) if s.has_method(&"distance_to") else s.global_position.distance_to(center)
		if d <= radius:
			s.on_showstopper(member)
			n += 1
	if level:
		level.set_flag(&"showstopper_used")
	return n


func charges() -> int:
	var level := Level.of(member)
	return level.showstopper_charges if level else 1


func locks_horizontal() -> bool:
	return charging


func custom_physics(delta: float) -> bool:
	if not charging:
		return false
	member.velocity.x = move_toward(member.velocity.x, 0.0, 900.0 * delta)
	return false


func reset_transient() -> void:
	super()
	charging = false
	charged = false
	_charge = 0.0
	queue_redraw()


func _draw() -> void:
	if not charging:
		return
	var k := clampf(_charge / tuning.showstopper_windup, 0.0, 1.0)
	var c := Color(member.profile.tint, 0.4 + 0.5 * k)
	draw_arc(Vector2(0, -15), 10.0 + 10.0 * k, 0.0, TAU * k, 24, c, 2.0)


func attack_label() -> String:
	return "TALK"


func special_label() -> String:
	return "SHOW"
