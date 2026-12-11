class_name BandMember
extends CharacterBody2D
## One band member: Celeste-style platformer controller plus health, stamina,
## an Inventory (profile.slots) and a MemberAbility (from the profile). All feel
## numbers come from the MovementProfile: walk accel/decel, derived gravity,
## fall multiplier, apex hang, coyote time, jump buffer, variable jump cut,
## corner and ledge correction, fast fall and drop-through on one-way
## platforms (down + jump). Skills v3 (docs/skills.md): one speed per member
## (no run button in levels), ropes for everyone (up / down on a rope), and
## the profile's extras: crouch-crawl through 1-tile vents, wall slide + wall
## jump and the double jump are Joep's (can_crawl, can_wall_jump, air_jumps).
## Wet walls (WetWall) can't be slid on. Water slows (x0.5) and weighs the jump
## down (x0.8 height); wind pushes by force / weight.
## The skills (A: J, B: K) live in the MemberAbility, which hooks in at fixed
## points: air jump, gravity, horizontal lock, full movement takeover,
## after-move and damage blocking. Joep's boost (`boosted_left`) and the
## heavies' arming for Four + Slap (`armed_left`) are on the member, so any
## ability can read them. Only the active member reads player input; the Band
## steers inactive members through `ai_dir` / ai_jump() (gather, following
## the rolling papers). Inactive members still stand where they were parked:
## on plates, in an enemy's way. Items: R (or E with nothing near) uses the
## selected item (food and drink heal), F gives it to a member within 1 tile,
## V drops it, T selects the next slot. On the world map (`map_mode`) only
## walking and jumping work.

signal jumped
signal landed(fall_speed: float)

const TILE := 24.0
const ONE_WAY_LAYER := 1 << 1               # physics layer 2 "one_way"
const DROP_THROUGH_TIME := 0.2
const HURT_LOCK_TIME := 0.25               # no control while knocked back
const KNOCKBACK := Vector2(150, -200)
const FLASH_RATE := 12.0                    # blinks per second during i-frames
const DEATH_ANIM_SPEED := 2.0               # 12-frame death anim in 0.5 s
const GIVE_RANGE := 24.0                    # 1 tile
const KEY_RANGE := 32.0                     # how close a locked door must be to use a key
const BEER := preload("res://resources/items/beer.tres")
const FREQ_GUN := preload("res://resources/items/freq_gun.tres")
const GUN_HOLDER := &"gun_holder"           # Game flag: id of the member carrying the frequency gun ("" nobody)
const CROUCH_MULT := 0.45                   # crawling speed vs walking
const CLIMB_SPEED := 90.0                   # px/s up and down a rope (3.75 tiles/s)
const WATER_SPEED := 0.5                    # in water: speed x0.5...
const WATER_JUMP := 0.8                     # ...and jump height x0.8
const BOOST_COLOR := Color(0.78, 0.49, 1.0) # Joep's purple
const BARK_GAP := 2.5                       # seconds between two barks of one member
const STAND_HEIGHT := 28.0
const CROUCH_HEIGHT := 14.0
const WALL_SLIDE_SPEED := 40.0              # px/s max fall while sliding down a wall
const WALL_CHECK := 2.0                     # px probe for a wall beside the member
const PLACEHOLDER_OFFSET := Vector2(0, -28)
const FIDGET_TIME := 60.0                   # idle this long -> get the instrument out and play (until you move)
const FIDGETS: Array[StringName] = [&"idle_instrument"]
const SNACKS: Array[StringName] = [&"idle_drinking", &"idle_smoking", &"idle_bottle"]   # now and then while standing
const SNACK_EVERY := Vector2(12.0, 30.0)   # seconds of standing between two sips or smokes (random in range)
const SNACK_LENGTH := 5.0                  # a sip or a smoke lasts this long
# The game asks for logical animations; a sprite set without one plays the first
# alias it has (band sheets name things differently from the placeholder).
# (Older temp sheets use idle_fists, jump, attack_special, crouch.)
const ANIM_ALIASES := {
	&"idle": [&"idle_breathing", &"idle_fists"],
	&"walk": [&"run"],
	&"jump_start": [&"jump_rise", &"jump"],
	&"jump": [&"jump_rise"],
	&"apex": [&"jump_apex", &"jump"],
	&"fall": [&"jump_fall", &"jump"],
	&"land": [&"jump_land", &"crouch"],
	&"wall_slide": [&"fall"],
	&"crouch": [&"crouch_hold", &"crouch", &"jump_land"],
	&"punch": [&"attack_punch", &"use", &"attack"],
	&"special": [&"attack_special_a", &"use", &"attack"],
	&"instrument": [&"idle_instrument_loop", &"use", &"attack"],
	&"throw": [&"attack_throw", &"use", &"attack"],
	&"attack": [&"attack_special_a", &"attack_special"],
	&"air_attack": [&"attack_punch"],
	&"hurt": [&"jump_fall", &"jump"],
	&"death": [&"crouch_hold", &"crouch"],
}

@export var profile: MovementProfile: set = set_profile
@export var stamina_config: StaminaConfig

var facing := 1.0
var is_active := false
var ai_dir := 0.0                           # horizontal input while inactive (-1..1)
var show_name_tag := true                   # the zoomed-out world map hides it
var anim_override: StringName = &""         # ability animation (swing, carry...)
var anim: StringName = &"idle"              # logical animation playing (see ANIM_ALIASES)
var speed_scale := 1.0                      # world map: a calm walk instead of the level run
var map_mode := false                       # world map: walk and jump only (no run, crouch or skills)
var crouching := false
var running := false
var wall_sliding := false
var gun_hand: GunHand                       # the gun they carry (holstered or drawn), null without one
var shield_left := 0.0                      # hits bounce off while > 0 (a respawn's grace)
var boosted_left := 0.0                     # Joep's boost: stronger skills while > 0
var armed_left := 0.0                       # Jay / the Germ armed for Four + Slap while > 0
var climbing := false                       # on a rope
var ropes := 0                              # RopeClimb areas overlapping
var water := 0                              # water areas overlapping (HazardArea WATER / LIVE)
var wet_walls := 0                          # WetWall areas overlapping: no wall slide
var push := Vector2.ZERO                    # wind this frame (px/s), cleared after the move
var air_jumps_left := 0
var _bark_left := 0.0
var fidget_after := FIDGET_TIME             # idle this long before the instrument comes out (INF: never by itself)
var sprite_data: JTCSpriteData              # boxes and spawn events of a band sheet, else null
var ability: MemberAbility
var inventory: Inventory

# Input this frame (zero when not controlled). Abilities read these.
var in_dir := 0.0
var in_vertical := 0.0                      # -1 up, +1 down
var in_jump_pressed := false
var in_jump_held := false
var in_a_pressed := false
var in_a_held := false
var in_b_pressed := false
var in_b_held := false
var in_instrument_pressed := false
var in_run_held := false
var in_use_pressed := false
var in_give_pressed := false
var in_drop_pressed := false
var in_next_pressed := false

var coyote_left: float:
	get:
		return _coyote
var buffer_left: float:
	get:
		return _buffer
var is_dead: bool:
	get:
		return _dead
var beers: int:
	get:
		return inventory.count(&"beer")

var _gravity := 0.0
var _jump_velocity := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _jump_held := false                     # rising from a jump; releasing jump cuts it
var _drop_timer := 0.0
var _was_on_floor := true
var _anim_lock := false                     # true while a one-shot (jump_start, land) plays
var _hurt_lock := 0.0
var _dead := false
var _air_speed := 0.0
var _ai_jump_queued := false
var _ai_jump_hold := 0.0
var _placeholder_frames: SpriteFrames
var _worn_frames: SpriteFrames              # the profile frames now on (before map copies add bike clips)
var _idle_time := 0.0
var _fidget: StringName = &""               # idle variation playing (FIDGETS)
var _fidget_time := 0.0
var _next_snack := randf_range(SNACK_EVERY.x, SNACK_EVERY.y)   # _idle_time of the next sip or smoke

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var stamina: StaminaComponent = $Stamina
@onready var health: HealthComponent = $Health
@onready var name_tag: Label = $NameTag
@onready var _collision: CollisionShape2D = $Collision


func _ready() -> void:
	_collision.shape = _collision.shape.duplicate()   # crouching resizes it per member
	add_to_group(&"band_member")
	inventory = Inventory.new()
	inventory.name = "Inventory"
	if profile:
		inventory.resize(profile.slots)
	add_child(inventory)
	inventory.changed.connect(_on_inventory_changed)
	sprite.animation_finished.connect(_on_animation_finished)
	_placeholder_frames = sprite.sprite_frames
	_apply_profile()
	_restore_gun()
	Game.flag_changed.connect(_on_game_flag)
	var shadow := SoftShadow.new()          # a soft shadow on the ground, behind the sprite
	shadow.name = "Shadow"
	shadow.follow = sprite
	shadow.body = self
	add_child(shadow)
	move_child(shadow, 0)


func set_profile(value: MovementProfile) -> void:
	profile = value
	if is_node_ready():
		_apply_profile()


## A story flag changed: into other clothes if that's what it means
## (Geoff's gig outfit), the same animation going on.
func _on_game_flag(_flag: StringName, _value: Variant) -> void:
	if profile == null or profile.gig_frames == null or sprite.sprite_frames == null:
		return
	var frames := profile.frames_now()
	if frames == _worn_frames or sprite.sprite_frames == _placeholder_frames:
		return
	var anim := sprite.animation
	var frame := sprite.frame
	var had_bike := sprite.sprite_frames.has_animation(JTCBike.RIDE_PEDAL)
	sprite.sprite_frames = frames
	_worn_frames = frames
	if had_bike:
		BikeRiders.ensure(self)                # the map's bike clips, on the new clothes too
	frames = sprite.sprite_frames
	var data := profile.sprite_data_now()
	sprite_data = JTCSpriteData.load_member(data) if data != "" else null
	if frames.has_animation(anim):
		sprite.play(anim)
		sprite.frame = mini(frame, frames.get_frame_count(anim) - 1)


func _apply_profile() -> void:
	if profile == null:
		return
	_gravity = profile.gravity()
	_jump_velocity = profile.jump_velocity()
	if profile.sprite_frames:
		sprite.sprite_frames = profile.frames_now()
		_worn_frames = sprite.sprite_frames
		sprite.scale = Vector2.ONE * profile.sprite_scale
		sprite.offset = profile.sprite_offset
		sprite.modulate = Color.WHITE
		var data := profile.sprite_data_now()
		sprite_data = JTCSpriteData.load_member(data) if data != "" else null
	else:
		sprite.sprite_frames = _placeholder_frames
		sprite.scale = Vector2.ONE
		sprite.offset = PLACEHOLDER_OFFSET
		sprite.modulate = profile.tint
		sprite_data = null
	_play(&"idle")
	stamina.settings = stamina_config.for_member(profile.id) if stamina_config else null
	health.set_max_hp(profile.max_hp)
	if inventory:
		inventory.resize(profile.slots)
	air_jumps_left = profile.air_jumps
	name_tag.text = profile.display_name
	_update_name_tag()
	if ability:
		ability.queue_free()
		ability = null
	if profile.ability:
		ability = profile.ability.new()
		ability.name = "Ability"
		add_child(ability)
		ability.setup(self)


func set_active(value: bool) -> void:
	var was := is_active
	is_active = value
	ai_dir = 0.0
	if is_active and not was and not map_mode and is_inside_tree() and Level.of(self) != null:
		bark(&"switch")
	if not is_active:
		_buffer = 0.0
		_jump_held = false
		if ability:
			ability.on_deactivated()
	_update_name_tag()


## Only the active member shows a name tag; gathered tags would overlap.
func _update_name_tag() -> void:
	if is_node_ready():
		name_tag.visible = is_active and show_name_tag
		name_tag.modulate = Color("ffd36b")


func _process(delta: float) -> void:
	# Blink while invulnerable.
	sprite.visible = not health.is_invulnerable or int(Time.get_ticks_msec() / 1000.0 * FLASH_RATE) % 2 == 0
	_bark_left = maxf(_bark_left - delta, 0.0)
	var had := shield_left > 0.0 or boosted_left > 0.0 or armed_left > 0.0
	shield_left = maxf(shield_left - delta, 0.0)
	boosted_left = maxf(boosted_left - delta, 0.0)
	armed_left = maxf(armed_left - delta, 0.0)
	if had or shield_left > 0.0:
		queue_redraw()


## Joep's purple boost aura, the armed ring (Four + Slap) in the member's colour.
func _draw() -> void:
	if boosted_left > 0.0:
		var a := clampf(boosted_left / 0.6, 0.0, 1.0) * (0.75 + 0.25 * sin(Time.get_ticks_msec() / 90.0))
		draw_arc(Vector2(0, -15), 18.0, 0.0, TAU, 24, Color(BOOST_COLOR, 0.7 * a), 1.5)
		draw_circle(Vector2(0, -15), 17.0, Color(BOOST_COLOR, 0.14 * a))
	if armed_left > 0.0 and profile:
		var a2 := clampf(armed_left / 0.6, 0.0, 1.0)
		var r := 9.0 + 2.0 * sin(Time.get_ticks_msec() / 120.0)
		draw_arc(Vector2(0, 0), r, PI, TAU, 12, Color(profile.tint, 0.8 * a2), 1.5)
	if shield_left > 0.0:
		var a3 := clampf(shield_left / 0.5, 0.0, 1.0)
		draw_arc(Vector2(0, -15), 19.0, 0.0, TAU, 24, Color(0.6, 0.85, 1.0, 0.75 * a3), 1.5)


func _physics_process(delta: float) -> void:
	_read_input(delta)
	var on_floor := is_on_floor()

	# Forgiveness timers.
	_coyote = profile.coyote_time if on_floor else maxf(_coyote - delta, 0.0)
	_buffer = profile.jump_buffer if in_jump_pressed else maxf(_buffer - delta, 0.0)
	if _drop_timer > 0.0:
		_drop_timer -= delta
		set_collision_mask_value(2, _drop_timer <= 0.0)
	_handle_items()
	_handle_gun()

	if on_floor:
		air_jumps_left = profile.air_jumps
	if ability:
		ability.physics_begin(delta)
		if ability.custom_physics(delta):   # hack channel, stomp slam...
			_finish_frame()
			return
	if _climb(delta):
		_finish_frame()
		return

	_update_crouch(on_floor)

	# Jump: on the ground (buffered, coyote time), drop-through, or an air jump.
	if _buffer > 0.0:
		if crouching and not (in_vertical > 0.0 and _standing_on_one_way()):
			pass                            # stuck under something low: no jump until you can stand
		elif _coyote > 0.0:
			if in_vertical > 0.0 and on_floor and _standing_on_one_way():
				_drop_through()
			else:
				jump_with(_jump_velocity * (sqrt(WATER_JUMP) if water > 0 else 1.0))
			_buffer = 0.0
			_coyote = 0.0
			on_floor = false
		elif ability and ability.air_jump():
			_buffer = 0.0

	# Variable jump: releasing early cuts the rise.
	if _jump_held and (not in_jump_held or velocity.y >= 0.0):
		if velocity.y < 0.0:
			velocity.y *= profile.jump_cut
		_jump_held = false

	# Horizontal: reach top speed in accel_time, stop in decel_time. One speed
	# per member (no run button); crouching crawls, water slows.
	var top := profile.run_speed() * speed_scale * (ability.speed_mult() if ability else 1.0)
	if crouching:
		top *= CROUCH_MULT
	if water > 0:
		top *= WATER_SPEED
	var control := 1.0 if on_floor else profile.air_control
	if _hurt_lock > 0.0 or (ability and ability.locks_horizontal()):
		pass                                # keep knockback / wall-jump speed
	elif in_dir != 0.0:
		facing = signf(in_dir)
		velocity.x = move_toward(velocity.x, in_dir * top, top / profile.accel_time * control * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, top / profile.decel_time * control * delta)

	# Gravity half before and half after the move (trapezoid step): the apex
	# lands exactly on jump_height_tiles at any frame rate.
	if not on_floor:
		_apply_gravity(delta * 0.5)
	_air_speed = velocity.y
	var wind := push.x
	velocity.x += wind
	move_body(delta)
	velocity.x -= wind
	push = Vector2.ZERO
	if not is_on_floor():
		_apply_gravity(delta * 0.5)
	wall_sliding = not map_mode and profile.can_wall_jump and wet_walls <= 0 and not is_on_floor() \
		and velocity.y > 0.0 and in_dir != 0.0 and test_move(global_transform, Vector2(in_dir * WALL_CHECK, 0))
	if ability:
		ability.physics_end(delta)
	_finish_frame()


# --- API for abilities, hazards and the level ------------------------------

func jump_with(vy: float) -> void:
	velocity.y = vy
	_jump_held = true
	_play_once(&"jump_start")
	jumped.emit()


## Corner correction + move_and_slide (abilities that take over movement use it).
func move_body(delta: float) -> void:
	_correct_corners(delta)
	move_and_slide()


func gravity_value() -> float:
	return _gravity


## One-shot animation for an ability (punch, ground pound...).
func play_action(anim: StringName) -> void:
	_play_once(anim)


## Damage from a hazard or enemy at `from`. Returns true if it landed.
func hurt(amount: int, from: Vector2) -> bool:
	if _dead:
		return false
	if shield_left > 0.0:
		return false
	if ability:
		amount = ability.reduce_damage(amount, from)
		if amount <= 0:
			show_text("Blocked", Color(1.0, 0.85, 0.5))
			return false
	if not health.damage(amount):
		return false
	var away := signf(global_position.x - from.x)
	if away == 0.0:
		away = -facing
	velocity = Vector2(away * KNOCKBACK.x, KNOCKBACK.y)
	_hurt_lock = HURT_LOCK_TIME
	_jump_held = false
	climbing = false
	if ability:
		ability.on_hurt()
	if health.hp > 0:
		_play_once(&"hurt")
		bark(&"hurt")
	return true


## Pushed `tiles` away from `from` (a bouncer's shove, a roadie on a beam):
## light members fly further (profile.weight_mult()).
func shove(from: Vector2, tiles: float) -> void:
	var away := signf(global_position.x - from.x)
	if away == 0.0:
		away = -facing
	var dist := tiles * TILE / profile.weight_mult()
	velocity = Vector2(away * dist / 0.3, -160.0)
	_hurt_lock = 0.3
	climbing = false


## Joep's boost (or a boost token): stronger skills for `seconds`.
func boost(seconds: float) -> void:
	boosted_left = maxf(boosted_left, seconds)
	queue_redraw()
	if ability:
		ability.on_boosted()


func is_boosted() -> bool:
	return boosted_left > 0.0


## Say the profile's line for `cue` (switch, hurt, heal, ...), not too often.
func bark(cue: StringName, force := false) -> void:
	if profile == null or not profile.barks.has(cue):
		return
	if _bark_left > 0.0 and not force:
		return
	_bark_left = BARK_GAP
	show_text(profile.barks[cue], profile.tint.lightened(0.45))


## Jump on behalf of the Band's AI (followers hopping a step or gap).
func ai_jump(hold := 0.35) -> void:
	_ai_jump_queued = true
	_ai_jump_hold = hold


## Other living members within `radius` px in the same room, nearest first.
func nearby_members(radius: float) -> Array[BandMember]:
	var out: Array[BandMember] = []
	var level := Level.of(self)
	for n in get_parent().get_children():
		var m := n as BandMember
		if m == null or m == self or m.is_dead:
			continue
		if level and level.room_of_member(m) != level.room_of_member(self):
			continue
		if m.global_position.distance_to(global_position) <= radius:
			out.append(m)
	out.sort_custom(func(a: BandMember, b: BandMember) -> bool:
		return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
	return out


func add_beer() -> bool:
	return add_item(BEER)


func add_item(item: ItemData) -> bool:
	if not inventory.add(item):
		show_text("Hands full")
		return false
	show_text("+" + item.display_name)
	return true


## The selected item if it's a weapon (punches swing it), else null.
func held_weapon() -> ItemData:
	var i := inventory.current_index()
	if i < 0:
		return null
	var item := inventory.slots[i]
	return item if item.weapon else null


## Where something spawned by this member goes: the level, else the parent.
func spawn_parent() -> Node:
	var level := Level.of(self)
	return level if level else get_parent()


## Beer heals 1 HP for everyone; some members get a bonus (ability.on_beer()).
func drink_beer() -> bool:
	var i := inventory.index_of(&"beer")
	if i < 0 or _dead:
		return false
	return eat_at(i)


## Eat or drink the item in slot `i` (beer, wine, pizza...): heals its `heal`.
func eat_at(i: int) -> bool:
	var item := inventory.slots[i]
	if item == null or item.heal <= 0 or _dead:
		return false
	inventory.remove_at(i)
	health.heal(item.heal)
	play_action(&"use")
	bark(&"heal", true)
	if ability and item.id == &"beer":
		ability.on_beer()
	return true


## Death animation; keeps playing while the tree is paused.
func play_death() -> void:
	_dead = true
	sprite.visible = true
	sprite.process_mode = Node.PROCESS_MODE_ALWAYS
	sprite.speed_scale = DEATH_ANIM_SPEED
	_anim_lock = true
	anim_override = &""
	_play_once(&"death")
	if anim_name(&"death") != &"death":     # band sheets have no death anim: crouch and fade
		var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.5)


## Back to life at `pos` with `hp`, all transient state cleared.
## `grace` gives i-frames (flashing) so a respawn can't be hit straight away.
func respawn(pos: Vector2, hp: int, grace := 0.0) -> void:
	_dead = false
	global_position = pos
	velocity = Vector2.ZERO
	ai_dir = 0.0
	_ai_jump_queued = false
	_ai_jump_hold = 0.0
	_coyote = 0.0
	_buffer = 0.0
	_jump_held = false
	_hurt_lock = 0.0
	_drop_timer = 0.0
	set_collision_mask_value(2, true)
	_set_crouch(false)
	running = false
	wall_sliding = false
	shield_left = 0.0
	boosted_left = 0.0
	armed_left = 0.0
	climbing = false
	push = Vector2.ZERO
	air_jumps_left = profile.air_jumps if profile else 0
	queue_redraw()
	health.restore(hp, grace)
	stamina.refill()
	if ability:
		ability.reset()
	if gun_hand:
		gun_hand.set_drawn(false, true)
	anim_override = &""
	sprite.process_mode = Node.PROCESS_MODE_INHERIT
	sprite.speed_scale = 1.0
	sprite.visible = true
	sprite.modulate.a = 1.0
	_anim_lock = false
	_play(&"idle")


## E (with nothing to interact with) or R: use the current item. Beer is drunk, a keycard opens a locked door next
## to you, other items explain themselves.
func use_current_item() -> void:
	var i := inventory.current_index()
	if i < 0:
		return
	var item := inventory.slots[i]
	if item.only_for != &"" and item.only_for != profile.id:
		show_text("Not mine")
		return
	if item.heal > 0:
		eat_at(i)
		return
	if item.gun:
		if map_mode or gun_hand == null:
			show_text("Not here")
		else:
			gun_hand.toggle()
		return
	match item.id:
		&"boost_token":
			inventory.remove_at(i)
			boost(LevelTuning.get_default().boost_duration)
			show_text("Boosted!", BOOST_COLOR)
		_:
			var door := _locked_door_for(item.id)
			if door:
				inventory.remove_at(i)
				door.unlock_with(item)
			elif item.weapon:
				if ability and not map_mode:
					ability.punch()
			else:
				show_text(item.description)


## F: hand the current item to the nearest member within 1 tile.
func give_current_item() -> bool:
	var i := inventory.current_index()
	if i < 0:
		return false
	var others := nearby_members(GIVE_RANGE)
	if others.is_empty():
		show_text("Nobody close enough")
		return false
	var item := inventory.slots[i]
	if not others[0].add_item(item):
		return false
	inventory.remove_at(i)
	return true


## V: put the current item on the floor.
func drop_current_item() -> void:
	var i := inventory.current_index()
	if i < 0:
		return
	var item := inventory.remove_at(i)
	var pickup := ItemPickup.new()
	pickup.item = item
	pickup.ignore(self)
	var level := Level.of(self)
	(level if level else get_parent()).add_child(pickup)
	pickup.global_position = global_position + Vector2(facing * 6.0, 0)


func show_text(text: String, color := Color.WHITE) -> void:
	var level := Level.of(self)
	FloatText.spawn(level if level else get_parent(), global_position + Vector2(0, -46), text, color)


# --- Internals -------------------------------------------------------------

func _handle_items() -> void:
	if in_next_pressed:
		inventory.select_next()
		if gun_hand and gun_hand.drawn and not _gun_selected():
			gun_hand.set_drawn(false)
	if in_use_pressed:
		use_current_item()
	if in_give_pressed:
		give_current_item()
	if in_drop_pressed:
		drop_current_item()


## The gun drawn: the attack button fires it (held: it keeps firing), aimed
## with the arrows; the member's own attack waits until it's holstered.
func _handle_gun() -> void:
	if gun_hand == null or not gun_hand.drawn:
		return
	gun_hand.update_aim()
	if (in_a_pressed or in_a_held) and not _dead and not (ability and ability.busy()):
		gun_hand.fire()
	in_a_pressed = false
	in_a_held = false


func _gun_selected() -> bool:
	var i := inventory.current_index()
	return i >= 0 and inventory.slots[i].gun


## The inventory changed: a gun in it gets a GunHand (the holster), losing it
## takes it away; the Game remembers who carries it, from level to level.
func _on_inventory_changed() -> void:
	var gun: ItemData = null
	for it in inventory.items():
		if it.gun:
			gun = it
			break
	if gun and gun_hand == null:
		gun_hand = GunHand.new()
		gun_hand.member = self
		gun_hand.item = gun
		add_child(gun_hand)
	elif gun == null and gun_hand:
		gun_hand.queue_free()
		gun_hand = null
	if profile == null:
		return
	if gun:
		Game.set_flag(GUN_HOLDER, profile.id)
	elif Game.get_flag(GUN_HOLDER, &"") == profile.id:
		Game.set_flag(GUN_HOLDER, &"")


## A new scene: whoever carried the frequency gun still has it.
func _restore_gun() -> void:
	if profile and Game.get_flag(GUN_HOLDER, &"") == profile.id and not inventory.has(FREQ_GUN.id):
		inventory.add(FREQ_GUN)


func _locked_door_for(key: StringName) -> Door:
	for node in get_tree().get_nodes_in_group(&"interactable"):
		var door := node as Door
		if door and door.locked and door.key_id == key \
				and door.global_position.distance_to(global_position) <= KEY_RANGE:
			return door
	return null


func _read_input(delta: float) -> void:
	var controlled := is_active and _hurt_lock <= 0.0
	var skills := controlled and not map_mode
	if _hurt_lock > 0.0:
		_hurt_lock -= delta
	if controlled:
		in_dir = Input.get_axis("move_left", "move_right")
		in_vertical = Input.get_axis("move_up", "move_down")
		in_jump_pressed = Input.is_action_just_pressed("jump")
		in_jump_held = Input.is_action_pressed("jump")
		in_a_pressed = skills and Input.is_action_just_pressed("action_a")
		in_a_held = skills and Input.is_action_pressed("action_a")
		in_b_pressed = skills and Input.is_action_just_pressed("action_b")
		in_b_held = skills and Input.is_action_pressed("action_b")
		in_instrument_pressed = skills and Input.is_action_just_pressed("instrument")
		in_run_held = false                 # one speed per member (skills v3)
		in_use_pressed = Input.is_action_just_pressed("use_item")
		in_give_pressed = Input.is_action_just_pressed("give")
		in_drop_pressed = Input.is_action_just_pressed("drop_item")
		in_next_pressed = Input.is_action_just_pressed("item_next")
	else:
		in_dir = 0.0 if _hurt_lock > 0.0 else clampf(ai_dir, -1.0, 1.0)
		in_vertical = 0.0
		in_jump_pressed = _ai_jump_queued
		in_jump_held = _ai_jump_hold > 0.0
		_ai_jump_queued = false
		_ai_jump_hold = maxf(_ai_jump_hold - delta, 0.0)
		in_a_pressed = false
		in_a_held = false
		in_b_pressed = false
		in_b_held = false
		in_instrument_pressed = false
		in_run_held = false
		in_use_pressed = false
		in_give_pressed = false
		in_drop_pressed = false
		in_next_pressed = false


func _finish_frame() -> void:
	if is_on_floor() and not _was_on_floor:
		landed.emit(_air_speed)
		if ability:
			ability.on_landed(_air_speed)
	stamina.grounded = is_on_floor()
	_update_animation()


## Hold down on the ground to crouch; stay down while something low is overhead.
func _update_crouch(on_floor: bool) -> void:
	var want := not map_mode and profile.can_crawl and on_floor and in_vertical > 0.5 \
		and (ability == null or not ability.busy())
	if want != crouching:
		if want or _can_stand():
			_set_crouch(want)


func _set_crouch(on: bool) -> void:
	crouching = on
	var h := CROUCH_HEIGHT if on else STAND_HEIGHT
	(_collision.shape as RectangleShape2D).size.y = h
	_collision.position.y = -h / 2.0


func _can_stand() -> bool:
	return not test_move(global_transform, Vector2(0, -(STAND_HEIGHT - CROUCH_HEIGHT)))


## On a rope: up / down climbs (anyone), jump lets go, walking off the rope's
## ends steps off. Returns true while climbing (movement handled).
func _climb(delta: float) -> bool:
	if ropes <= 0 or map_mode:
		climbing = false
		return false
	if not climbing:
		if absf(in_vertical) > 0.5 and not (is_on_floor() and in_vertical > 0.0):
			climbing = true
			velocity = Vector2.ZERO
		else:
			return false
	if in_jump_pressed:
		climbing = false
		_buffer = 0.0
		jump_with(_jump_velocity * 0.7)
		return false
	velocity = Vector2(in_dir * 30.0, in_vertical * CLIMB_SPEED)
	if in_dir != 0.0:
		facing = signf(in_dir)
	move_body(delta)
	if is_on_floor() and in_vertical > 0.0:
		climbing = false
	_anim_lock = false
	anim_override = &"" if in_vertical == 0.0 else anim_override
	return true


func _drop_through() -> void:
	set_collision_mask_value(2, false)
	_drop_timer = DROP_THROUGH_TIME
	position.y += 1.0
	velocity.y = maxf(velocity.y, 40.0)


func _standing_on_one_way() -> bool:
	var hit := move_and_collide(Vector2(0, 2), true)
	return hit != null and (PhysicsServer2D.body_get_collision_layer(hit.get_collider_rid()) & ONE_WAY_LAYER) != 0


## Fall faster than you rise; float near the apex while jump is held.
## Abilities scale gravity and cap the fall (wall slide, hover).
func _apply_gravity(step: float) -> void:
	var g := _gravity
	if in_jump_held and absf(velocity.y) < profile.apex_threshold:
		g *= profile.apex_hang_mult
	elif velocity.y > 0.0:
		g *= profile.fall_gravity_mult
	var cap := (profile.fast_fall_tiles if in_vertical > 0.0 else profile.max_fall_tiles) * TILE
	if wall_sliding:
		cap = WALL_SLIDE_SPEED
	if ability:
		g *= ability.gravity_scale()
		cap = ability.fall_cap(cap)
	velocity.y = minf(velocity.y + g * step, cap)


## Nudge near-misses through instead of failing them.
func _correct_corners(delta: float) -> void:
	var motion := velocity * delta
	# Rising into a ceiling edge: slide sideways up to N px.
	if motion.y < 0.0 and test_move(global_transform, Vector2(0, motion.y)):
		var first := facing if velocity.x == 0.0 else signf(velocity.x)
		for i in range(1, profile.ceiling_correction_px + 1):
			for side in [first, -first]:
				var shift := Vector2(i * side, 0)
				if not test_move(global_transform, shift) \
						and not test_move(global_transform.translated(shift), Vector2(0, motion.y)):
					position.x += shift.x
					return
	# Moving sideways into a ledge top in the air: pop up N px.
	if motion.x != 0.0 and not is_on_floor() and test_move(global_transform, Vector2(motion.x, 0)):
		for i in range(1, profile.ledge_correction_px + 1):
			var up := Vector2(0, -i)
			if not test_move(global_transform, up) \
					and not test_move(global_transform.translated(up), Vector2(motion.x, 0)):
				position.y -= i
				return


func _update_animation() -> void:
	var on_floor := is_on_floor()
	var moving := absf(velocity.x) > 1.0
	sprite.flip_h = facing < 0.0

	if on_floor and not _was_on_floor and not moving:
		_play_once(&"land")
	_was_on_floor = on_floor
	if not on_floor or moving or anim_override != &"" or crouching:
		_idle_time = 0.0
		_fidget = &""

	var pose := anim_override
	if pose == &"" and climbing:
		pose = &"wall_slide"
	elif pose == &"" and wall_sliding:
		pose = &"wall_slide"
	elif pose == &"" and crouching:
		pose = &"crouch"
	if pose != &"":
		_anim_lock = false
		_play(pose)
	elif _anim_lock:
		# Running or falling cancels a one-shot.
		if on_floor and moving and (anim == &"land" or anim == &"fidget"):
			_anim_lock = false
		elif not on_floor and velocity.y > 0.0:
			_anim_lock = false
	if pose == &"" and not _anim_lock:
		if on_floor:
			if moving:
				_play(&"run" if absf(velocity.x) > _run_speed() * 0.6 else &"walk")
			else:
				_update_idle()
		elif velocity.y < -profile.apex_threshold:
			_play(&"jump")
		elif velocity.y < profile.apex_threshold:
			_play(&"apex")
		else:
			_play(&"fall")
	# Band sheets draw the wall slide with the wall on the left of the art.
	if sprite.animation == &"wall_slide":
		sprite.flip_h = facing > 0.0


## World map followers move without physics: animate from their speed alone
## (walk, jog, or idle with the usual fidgets after a while).
func animate_as_follower(vx: float) -> void:
	sprite.flip_h = facing < 0.0
	if absf(vx) > 1.0:
		_idle_time = 0.0
		_fidget = &""
		if anim == &"fidget":
			_anim_lock = false
		_play(&"run" if absf(vx) > _run_speed() * 0.6 else &"walk")
	elif not _anim_lock:
		_update_idle()


func _run_speed() -> float:
	return profile.run_speed_tiles * TILE if profile else 1.0


## Standing still: breathe; now and then (SNACK_EVERY) a sip or a smoke for a
## few seconds; after a long while (fidget_after) get the instrument out and
## play until you move (band sheets only), with the _in / _loop / _out parts
## where the sheet has them.
func _update_idle() -> void:
	var delta := get_physics_process_delta_time()
	_idle_time += delta
	if _idle_time < delta * 1.5:            # just stopped: the first sip or smoke comes a while later
		_next_snack = randf_range(SNACK_EVERY.x, SNACK_EVERY.y)
	var pool: Array[StringName] = []
	if _fidget == &"" and profile and profile.sprite_frames:
		if _idle_time >= fidget_after:
			pool = FIDGETS
		elif _idle_time >= _next_snack:
			pool = SNACKS
	var options := pool.filter(func(f: StringName) -> bool: return _has_part(f, "") or _has_part(f, "_in"))
	if not options.is_empty():
		_fidget = options[randi() % options.size()]
		_fidget_time = 0.0
		if _has_part(_fidget, "_in"):
			_play_raw_once(StringName(_fidget + "_in"))
			return
	if _fidget == &"":
		_play(&"idle")
		return
	_fidget_time += delta
	if _fidget != &"idle_instrument" and _fidget_time >= SNACK_LENGTH:   # done: put it away, breathe
		var out := StringName(_fidget + "_out")
		_fidget = &""
		_next_snack = _idle_time + randf_range(SNACK_EVERY.x, SNACK_EVERY.y)
		if _has_part(out, ""):
			_play_raw_once(out)
		else:
			_play(&"idle")
		return
	var loop := StringName(_fidget + "_loop")
	_play_raw(loop if _has_part(loop, "") else _fidget)


## Light a cigarette now (a cutscene): smokes for a good while, then puts it out.
func light_up() -> void:
	if not (_has_part(&"idle_smoking", "") or _has_part(&"idle_smoking", "_in")):
		return
	_fidget = &"idle_smoking"
	_fidget_time = -25.0                    # SNACK_LENGTH + 25 s
	_idle_time = maxf(_idle_time, 1.0)
	if _has_part(&"idle_smoking", "_in"):
		_play_raw_once(&"idle_smoking_in")
	else:
		_play_raw(&"idle_smoking")


## Get the instrument out now and play it until moving (the band's jam on the map).
func start_instrument() -> void:
	if sprite.sprite_frames == null or not (_has_part(&"idle_instrument", "_in") or _has_part(&"idle_instrument", "_loop")):
		return
	_idle_time = 0.0
	_fidget = &"idle_instrument"
	_fidget_time = 0.0
	if _has_part(_fidget, "_in"):
		_play_raw_once(&"idle_instrument_in")
	else:
		_play_raw(&"idle_instrument_loop")


## Put the instrument away (its _out part where the sheet has one), then breathe.
func stop_instrument() -> void:
	if _fidget != &"idle_instrument":
		return
	_fidget = &""
	_idle_time = 0.0
	_anim_lock = false
	if _has_part(&"idle_instrument", "_out"):
		_play_raw_once(&"idle_instrument_out")
	else:
		_play(&"idle")


## Playing the instrument while standing (a fidget or the jam).
func playing_instrument() -> bool:
	return _fidget == &"idle_instrument"


func _has_part(base: StringName, suffix: String) -> bool:
	return sprite.sprite_frames.has_animation(StringName(base + suffix))


## The sheet animation that plays for logical `name` (itself or an alias).
func anim_name(name: StringName, depth := 0) -> StringName:
	if sprite.sprite_frames.has_animation(name) or depth > 3:
		return name
	for alias in ANIM_ALIASES.get(name, []):
		var found := anim_name(alias, depth + 1)
		if sprite.sprite_frames.has_animation(found):
			return found
	return name


## Play logical animation `name` (looping; the sheet's alias if it lacks it).
func play_anim(name: StringName) -> void:
	_play(name)


func _play(name: StringName) -> void:
	anim = name
	var actual := anim_name(name)
	if sprite.animation != actual and sprite.sprite_frames.has_animation(actual):
		sprite.play(actual)


func _play_once(name: StringName) -> void:
	_anim_lock = true
	anim = name
	var actual := anim_name(name)
	if sprite.sprite_frames.has_animation(actual):
		sprite.play(actual)


## Idle variations play sheet names directly (logical anim "fidget").
func _play_raw(actual: StringName) -> void:
	anim = &"fidget"
	if sprite.animation != actual:
		sprite.play(actual)


func _play_raw_once(actual: StringName) -> void:
	_anim_lock = true
	anim = &"fidget"
	sprite.play(actual)


func _on_animation_finished() -> void:
	_anim_lock = false
