class_name GunHand
extends Node2D
## The gun a band member carries (an ItemData with `gun`: the frequency gun).
## A child of the BandMember while the gun is in their inventory: it draws the
## gun in the holster on the hip, or drawn and aimed in the fist,
## and fires FreqShots.
##   R (use item, the gun selected): draw it / put it back in the holster.
##   Drawn: the attack button (A, J) fires instead of the member's own attack;
##   held, it keeps firing every `shot_cooldown`. The arrows aim: ahead, up,
##   down, the four diagonals (nothing held: ahead, the way they face).
## Selecting another item, dying or losing the gun holsters it.

const SCALE := 0.5                          # the art is at the band's density (96 px cells at 0.5)
const HIP := Vector2(-3, -13)               # holstered: the grip at the belt, the barrel down the thigh (x by facing)
const HOLSTER_SCALE := 0.4                  # tucked in, a bit smaller
const HAND := Vector2(8, -11)               # drawn: in the fist, at the waist (x by facing)
const FLASH := 0.07
const DEADZONE := 0.35                      # stick: how far before a diagonal counts

var member: BandMember
var item: ItemData
var drawn := false
var aim := Vector2.RIGHT

var _cooldown := 0.0
var _flash := 0.0
var _kick := 0.0


func _ready() -> void:
	name = "Gun"
	z_index = 1
	aim = Vector2(member.facing if member else 1.0, 0)


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	_kick = move_toward(_kick, 0.0, delta * 20.0)
	visible = member.sprite.visible
	if not drawn:
		aim = Vector2(member.facing, 0)
	queue_redraw()


## Draw it (true) or holster it.
func set_drawn(on: bool, quiet := false) -> void:
	if on == drawn:
		return
	drawn = on
	_cooldown = 0.12 if drawn else 0.0
	if not quiet:
		Audio.sfx(&"gun_draw" if drawn else &"gun_holster", 0.0)
		member.show_text("Drawn" if drawn else "Holstered", StaticPalette.CYAN)


func toggle() -> void:
	set_drawn(not drawn)


## Aim from the held direction: 8 ways; nothing held: ahead.
func update_aim() -> void:
	var x := signf(member.in_dir) if absf(member.in_dir) > DEADZONE else 0.0
	var y := signf(member.in_vertical) if absf(member.in_vertical) > DEADZONE else 0.0
	if x == 0.0 and y == 0.0:
		x = member.facing
	aim = Vector2(x, y).normalized()


func ready_to_fire() -> bool:
	return drawn and _cooldown <= 0.0


## Fire one shot the way it aims. Returns the shot (null: not ready).
func fire() -> FreqShot:
	if not ready_to_fire() or item == null:
		return null
	_cooldown = item.shot_cooldown
	_flash = FLASH
	_kick = 1.5
	var shot := FreqShot.new()
	shot.dir = aim
	shot.item = item
	shot.shooter = member
	member.spawn_parent().add_child(shot)
	shot.global_position = muzzle_position()
	Audio.sfx(&"freq_shot")
	return shot


## The muzzle in global coordinates (where the shot starts).
func muzzle_position() -> Vector2:
	return global_transform * _gun_transform() * (item.muzzle - item.grip)


## The gun's transform in this node's space: holstered on the hip pointing
## down, or in the hand pointing along `aim`.
func _gun_transform() -> Transform2D:
	var face := member.facing if member.facing != 0.0 else 1.0
	if not drawn:
		return Transform2D(PI / 2.0, Vector2(HOLSTER_SCALE, HOLSTER_SCALE * face), 0.0, Vector2(HIP.x * face, HIP.y))
	var side := signf(aim.x) if aim.x != 0.0 else face
	var hand := Vector2(HAND.x * side, HAND.y) - aim * _kick
	return Transform2D(aim.angle(), Vector2(SCALE, SCALE * side), 0.0, hand)


func _draw() -> void:
	if item == null or item.icon == null:
		return
	draw_set_transform_matrix(_gun_transform())
	draw_texture(item.icon, -item.grip)
	if drawn:
		var m := item.muzzle - item.grip
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
		draw_circle(m - Vector2(3, 0), 2.0, Color(StaticPalette.CYAN, 0.25 + 0.25 * pulse))
		if _flash > 0.0:
			var k := _flash / FLASH
			draw_circle(m + Vector2(2, 0), 6.0 * k + 2.0, Color(StaticPalette.CYAN, 0.55 * k))
			draw_circle(m + Vector2(2, 0), 3.0 * k + 1.0, Color(StaticPalette.HOT, 0.9 * k))
	draw_set_transform_matrix(Transform2D.IDENTITY)
