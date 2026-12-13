class_name NightRaider
extends Node2D
## A night raider of the Static (Chapter D, the basecamp): a Static Mite, a
## Frequency Hunter or a Carrier Brute. They come out of a rift at night and
## walk to the camp along the road. At the shield's edge they chew on the
## shield; with the shield down they go for the nearest building on their
## side, then the Satellite Desk. Touching a cat hurts it. At dawn they
## dissolve. Hit like any enemy (group `enemy`, take_hit()): the frequency
## gun, Joep's head-bop (mites are small), the Signal Lances. Numbers:
## BasecampConfig (mite / hunter / brute). Art: SpriteCook
## (assets/static/camp/, tools/static_art.py). Origin = on the road under it.

signal died(raider: NightRaider)

enum State { WALK, SHIELD, BUILDING, STUNNED, DYING }

## Animation strips (square frames side by side, facing left), frames per second.
const ART := {
	&"mite": preload("res://assets/static/camp/mite_walk.png"),
	&"hunter": preload("res://assets/static/camp/hunter_hover.png"),
	&"brute": preload("res://assets/static/camp/brute_walk.png"),
}
const FPS := {&"mite": 12.0, &"hunter": 8.0, &"brute": 7.0}
## Its body for hits (the gun's post from the feet up, Joep's head-bop): the
## hunter floats, so its post runs from the road to the top of it.
const SIZE := {&"mite": Vector2(16, 12), &"hunter": Vector2(20, 32), &"brute": Vector2(28, 32)}
const FLOAT := {&"hunter": 12.0}            # px above the road
const CONTACT_GAP := 1.0                    # s between two hurts of one cat
const DISSOLVE := 0.8

var kind: StringName = &"mite"
var camp: Basecamp
var side := -1.0                            # where it came from: -1 west, 1 east
var hp := 1
var state := State.WALK
var target: BuildPlot                       # what it chews on while the shield is down
var alive: bool:
	get:
		return state != State.DYING

var _stats: Dictionary
var _t := 0.0
var _stun := 0.0
var _flash := 0.0
var _kick := 0.0
var _contact := 0.0
var _fade := 1.0


func _ready() -> void:
	add_to_group(&"enemy")
	add_to_group(&"night_raider")
	_stats = BasecampConfig.current().raider(kind)
	hp = int(_stats.hp)
	_t = randf() * 3.0
	z_index = 2


func _size() -> Vector2:
	return SIZE.get(kind, Vector2(16, 12))


func is_small() -> bool:
	return kind == &"mite"


func facing() -> float:
	return -side                            # walking in towards the camp


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_contact = maxf(_contact - delta, 0.0)
	if state == State.DYING:
		_fade -= delta / DISSOLVE
		if _fade <= 0.0:
			queue_free()
		queue_redraw()
		return
	if _kick != 0.0:
		position.x += _kick * delta
		_kick = move_toward(_kick, 0.0, 400.0 * delta)
	if _stun > 0.0:
		_stun -= delta
		queue_redraw()
		return
	if camp:
		_think(delta)
	_touch_cats()
	queue_redraw()


func _think(delta: float) -> void:
	var desk_x := camp.desk_x()
	var speed: float = _stats.speed
	if camp.shield_up():
		var edge := desk_x + side * (camp.shield_radius() + 6.0)
		if absf(position.x - desk_x) <= absf(edge - desk_x):
			state = State.SHIELD
			camp.damage_shield(float(_stats.shield_dps) * delta)
			return
		state = State.WALK
		position.x = move_toward(position.x, edge, speed * delta)
		return
	# the shield is down: the nearest building on its way in, then the Desk
	if target == null or not is_instance_valid(target) or not target.standing():
		target = camp.breach_target(position.x, side)
	if target == null:
		state = State.WALK
		position.x = move_toward(position.x, desk_x, speed * delta)
		return
	var reach := target.global_position.x + side * (target.half_width() + 4.0)
	if absf(position.x - reach) > 2.0 and signf(reach - position.x) == -side:
		state = State.WALK
		position.x = move_toward(position.x, reach, speed * delta)
		return
	state = State.BUILDING
	target.damage(float(_stats.building_dps) * delta)


func _touch_cats() -> void:
	if _contact > 0.0 or camp == null:
		return
	var h := _size()
	for m in camp.cats():
		var d: Vector2 = m.global_position - global_position
		if absf(d.x) <= h.x / 2.0 + 6.0 and d.y > -h.y - 30.0 and d.y < 8.0:
			if m.hurt(int(_stats.contact), global_position):
				_contact = CONTACT_GAP


## Hit by the gun, a head-bop, a Lance: true if it landed.
func take_hit(dmg: int, from: Vector2, stun_time := 0.0, _how: StringName = &"") -> bool:
	if state == State.DYING:
		return false
	hp -= dmg
	_flash = 0.15
	_stun = maxf(_stun, stun_time * (0.4 if kind == &"brute" else 1.0))
	_kick = signf(global_position.x - from.x) * (60.0 if kind == &"brute" else 140.0)
	Audio.sfx(&"hit")
	if hp <= 0:
		_die(true)
	return true


## Dawn: gone without a drop.
func dissolve() -> void:
	_die(false)


func _die(drops: bool) -> void:
	if state == State.DYING:
		return
	state = State.DYING
	remove_from_group(&"enemy")
	if drops and camp:
		camp.spill(_stats.get("drops", {}), global_position + Vector2(0, -6))
	died.emit(self)


func _draw() -> void:
	var tex: Texture2D = ART.get(kind)
	if tex == null:
		return
	var fh := tex.get_size().y
	var n := maxi(int(tex.get_size().x / fh), 1)
	var frame := 0 if _stun > 0.0 else int(_t * float(FPS.get(kind, 8.0))) % n
	var lift: float = FLOAT.get(kind, 0.0) + (sin(_t * 3.0) * 2.0 if kind == &"hunter" else 0.0)
	var col := Color(1, 1, 1, _fade)
	if _flash > 0.0:
		col = Color(2.0, 2.0, 2.0, _fade)
	elif _stun > 0.0:
		col = Color(0.7, 1.0, 1.0, _fade)
	# the art faces left; mirrored when it walks right (it came from the west)
	if facing() > 0.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	draw_texture_rect_region(tex, Rect2(Vector2(-fh / 2.0, -fh - lift), Vector2(fh, fh)), Rect2(frame * fh, 0, fh, fh), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == State.DYING:                # breaking up into static
		for i in 5:
			var y := -randf() * fh - lift
			draw_rect(Rect2(randf_range(-fh / 2.0, fh / 2.0), y, randf_range(2, 6), 1), Color(StaticPalette.CYAN, 0.6 * _fade))
	if state == State.SHIELD and int(_t * 8.0) % 2 == 0:   # gnawing at the shield: sparks
		var p := Vector2(facing() * fh * 0.4, -fh * 0.4 - lift)
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), StaticPalette.CYAN)
