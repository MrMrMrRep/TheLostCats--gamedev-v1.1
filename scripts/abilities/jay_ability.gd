class_name JayAbility
extends MemberAbility
## Jay (3, Bass): mid-range slap, walls, weight. Heavy (Power 4): pushes
## crates and holds heavy plates by standing on them.
## A: slap. A wave of low end 3 tiles ahead: 1 dmg + 1.5 s stun, breaks walls
##    (B), knocks down what hangs on chains (group `slappable`). Boosted: 5
##    tiles, 2.5 s, and thick walls (T) too.
## B: the same slap on release, or hold B while switching away to arm him for
##    Four + Slap (6 s): he slaps by himself when the Germ stomps near him.

const WAVE_HEIGHT := 20.0
const COOLDOWN := 0.5

var _cd := 0.0
var _wave := 0.0
var _wave_len := 0.0


func setup(m: BandMember) -> void:
	super(m)
	can_arm = true


func physics_begin(delta: float) -> void:
	_cd = maxf(_cd - delta, 0.0)
	if _wave > 0.0:
		_wave = maxf(_wave - delta, 0.0)
		queue_redraw()
	super(delta)


func attack() -> void:
	slap()


func special_pressed() -> void:
	pass                                    # on release (or arm when switching)


func special_released(_held: float) -> void:
	slap()


func special() -> void:
	slap()


## The slap. Returns what it hit (enemies, walls, chains).
func slap(free := false) -> Array:
	if _cd > 0.0 and not free:
		return []
	if not free and not pay(config.slap_cost if config else 0.0):
		return []
	_cd = COOLDOWN
	var boosted := member.is_boosted()
	var reach := LevelTuning.px(tuning.slap_boost_range_tiles if boosted else tuning.slap_range_tiles)
	var stun := tuning.slap_boost_stun if boosted else tuning.slap_stun
	member.play_action(&"special")
	member.bark(&"slap")
	Audio.sfx(&"punch", 0.0)
	_wave = 0.25
	_wave_len = reach
	queue_redraw()
	var f := member.facing
	var box := Rect2(member.global_position + Vector2(0 if f > 0 else -reach, -14 - WAVE_HEIGHT / 2.0), Vector2(reach, WAVE_HEIGHT))
	var hits := []
	for e in enemies_near(member.global_position, reach + 24.0):
		if box.grow(4.0).has_point(e.global_position + Vector2(0, -6)) and hit_enemy(e, 1, stun, &"slap"):
			hits.append(e)
	var broke := false
	for b in member.get_tree().get_nodes_in_group(&"breakable"):
		if b.is_broken or b.is_floor():
			continue
		var r := Rect2(b.global_position + Vector2(-b.size.x / 2.0, -b.size.y), b.size)
		if r.intersects(box) and b.break_by(&"slap_boost" if boosted else &"slap"):
			hits.append(b)
			broke = true
	for s in member.get_tree().get_nodes_in_group(&"slappable"):
		if s.is_visible_in_tree() and box.grow(6.0).has_point(s.global_position):
			s.on_slap(member)
			hits.append(s)
	for c in member.get_tree().get_nodes_in_group(&"flight_case"):
		if box.grow(4.0).has_point(c.global_position + Vector2(0, -12)):
			c.blast(Vector2(f * 180.0, -80.0))
	if broke:
		member.bark(&"wall_break", true)
	if not free:
		heavy_special(&"slap")
	return hits


## Armed: the Germ stomped next to him.
func auto_fire(_at: Vector2) -> void:
	slap(true)


func reset() -> void:
	super()
	_cd = 0.0
	_wave = 0.0


func _draw() -> void:
	if _wave <= 0.0:
		return
	var a := _wave / 0.25
	var f := member.facing
	var len := _wave_len * (1.0 - a * 0.6)
	for i in 3:
		var x := f * (8.0 + len * (i + 1) / 3.0)
		draw_arc(Vector2(x, -14), 6.0 + i * 2.0, -PI / 2.0 if f > 0 else PI / 2.0, PI / 2.0 if f > 0 else 1.5 * PI, 8, Color(0.24, 0.86, 0.59, 0.8 * a), 2.0)


func attack_label() -> String:
	return "SLAP"


func special_label() -> String:
	return "SLAP"
