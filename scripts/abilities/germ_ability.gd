class_name GermAbility
extends MemberAbility
## David, "the Germ" (5, Drums): close-range tank with drumsticks and a floor
## problem. Heavy (Power 5): pushes crates, holds heavy plates, pulls stiff
## levers.
## A: sticks. 1.25 tiles ahead, 1 dmg; the 3rd hit of a quick chain does 2.
## B: Four on the Floor, on release. Stuns everything within 1.5 tiles (1 dmg
##    + 2 s) and caves in cracked floors (F) under and next to him. Boosted:
##    radius 3 and thick floors (f) too. Hold B while switching away to arm
##    him for Four + Slap (6 s): he stomps by himself when Jay slaps near him.
## Down (on the ground): guard. Every hit does 1 less, frontal bottles and
##    wrenches bounce off. He keeps guarding when you switch away (parked
##    guard); moving or jumping drops it.

const MELEE_SIZE := Vector2(30, 16)
const MELEE_COOLDOWN := 0.3
const STOMP_FX := 0.35

var guarding := false
var _melee_cd := 0.0
var _chain := 0
var _chain_left := 0.0
var _fx := 0.0
var _fx_radius := 36.0
var _stomp_queued := false


func setup(m: BandMember) -> void:
	super(m)
	can_arm = true


func physics_begin(delta: float) -> void:
	_melee_cd = maxf(_melee_cd - delta, 0.0)
	_chain_left = maxf(_chain_left - delta, 0.0)
	if _chain_left <= 0.0:
		_chain = 0
	if _fx > 0.0:
		_fx = maxf(_fx - delta, 0.0)
		queue_redraw()
	if member.is_active:
		if member.in_vertical > 0.0 and member.is_on_floor() and member.in_dir == 0.0 and not member.in_jump_pressed:
			if not guarding:
				guarding = true
				member.bark(&"guard")
				queue_redraw()
		elif guarding and (member.in_dir != 0.0 or member.in_jump_pressed or not member.is_on_floor()):
			guarding = false
			queue_redraw()
	if _stomp_queued and member.is_on_floor():
		_stomp_queued = false
		four_on_the_floor(true)
	super(delta)


func attack() -> void:
	melee()


## A: the sticks. Returns what got hit.
func melee() -> Array:
	if _melee_cd > 0.0:
		return []
	_melee_cd = MELEE_COOLDOWN
	_chain = _chain + 1 if _chain_left > 0.0 else 1
	_chain_left = tuning.melee_chain_time
	var dmg := 2 if _chain >= 3 else 1
	if _chain >= 3:
		_chain = 0
	member.play_action(&"punch")
	member.bark(&"melee")
	Audio.sfx(&"punch")
	var reach := LevelTuning.px(tuning.melee_reach_tiles)
	var center := member.global_position + Vector2(member.facing * reach / 2.0, -14)
	var box := Rect2(center - Vector2(reach, MELEE_SIZE.y) / 2.0, Vector2(reach, MELEE_SIZE.y))
	var hits := []
	for e in enemies_near(center, reach + 16.0):
		if box.grow(6.0).has_point(e.global_position + Vector2(0, -6)) and hit_enemy(e, dmg, 0.3, &"melee"):
			hits.append(e)
	for b in breakables_near(center, reach / 2.0 + 2.0):
		if not b.is_floor() and b.break_by(&"melee"):
			hits.append(b)
	return hits


func special_pressed() -> void:
	pass                                    # on release (or arm when switching)


func special_released(_held: float) -> void:
	four_on_the_floor()


func special() -> void:
	four_on_the_floor()


## B: Four on the Floor. Returns what it reached (enemies and floors).
func four_on_the_floor(free := false) -> Array:
	if not member.is_on_floor():
		_stomp_queued = true                # comes down with it
		return []
	if not free and not pay(config.stomp_cost if config else 0.0):
		return []
	var boosted := member.is_boosted()
	var radius := LevelTuning.px(tuning.stomp_boost_radius_tiles if boosted else tuning.stomp_radius_tiles)
	var feet := member.global_position
	member.play_action(&"special")
	member.bark(&"stomp")
	Audio.sfx(&"pound")
	GameFeel.shake(member.get_tree(), 4.0, 0.25)
	GameFeel.dust(member.get_parent(), feet, 1.6)
	_fx = STOMP_FX
	_fx_radius = radius
	queue_redraw()
	var hits := []
	for e in enemies_near(feet + Vector2(0, -8), radius + 8.0):
		if hit_enemy(e, 1, tuning.stomp_stun, &"stomp"):
			hits.append(e)
	# Floors under and right next to him (his feet's row, out to the radius).
	var floor_box := Rect2(feet + Vector2(-radius, -4), Vector2(radius * 2.0, 16))
	for b in member.get_tree().get_nodes_in_group(&"breakable"):
		if b.is_broken or not b.is_floor():
			continue
		var r := Rect2(b.global_position + Vector2(-b.size.x / 2.0, -b.size.y), b.size)
		if r.intersects(floor_box) and b.break_by(&"stomp_boost" if boosted else &"stomp"):
			hits.append(b)
	for s in member.get_tree().get_nodes_in_group(&"stompable"):
		if s.is_visible_in_tree() and s.global_position.distance_to(feet) <= radius + 12.0:
			s.on_stomp(member)
			hits.append(s)
	if not free:
		heavy_special(&"stomp")
	return hits


## Armed: Jay slapped next to him.
func auto_fire(_at: Vector2) -> void:
	four_on_the_floor(true)


func reduce_damage(amount: int, _from: Vector2) -> int:
	if guarding:
		return amount - 1
	return amount


func locks_horizontal() -> bool:
	return guarding


func on_deactivated() -> void:
	var keep := guarding
	super()
	guarding = keep                         # a parked guard keeps guarding


func reset() -> void:
	super()
	guarding = false
	_chain = 0
	_fx = 0.0
	_stomp_queued = false
	queue_redraw()


func _draw() -> void:
	if guarding:                            # a cymbal held up in front
		var f := member.facing
		draw_line(Vector2(f * 9.0, -26), Vector2(f * 11.0, -8), Color("ffb020"), 3.0)
		draw_line(Vector2(f * 9.0, -26), Vector2(f * 11.0, -8), Color("fff1c0"), 1.0)
	if _fx > 0.0:
		var a := _fx / STOMP_FX
		draw_arc(Vector2(0, 0), _fx_radius * (1.0 - a * 0.7), PI, TAU, 24, Color(1.0, 0.69, 0.13, 0.8 * a), 2.0)


func attack_label() -> String:
	return "HIT"


func special_label() -> String:
	return "STOMP"
