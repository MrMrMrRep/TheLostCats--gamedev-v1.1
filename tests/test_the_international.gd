extends SceneTree
## Headless checks for "The International" (chapter A, exits 1 on failure):
## the four painted rooms are linked; Geoff waits at the bar without his
## flip-flop (no switching to him, no way out without him); each room's way
## up works with a member's skill (Jay slaps the key's glass cabinet, Joep's
## boost makes his slap break the heavy luggage, Joep hacks the camera's plug,
## Nikki pokes the lift's call button straight up); the flip-flop is on the attic bed; taken back down to
## Geoff it wakes him and all five leave by the front door (geoff_found).
## Run: godot --headless --path . --script res://tests/test_the_international.gd
## Game classes stay untyped: naming them here would compile them before the
## autoloads exist in --script mode.

const EXPECTED_CHECKS := 24
const GY := 288.0
const STEP := 1200.0
const ACTIONS := ["move_left", "move_right", "move_up", "jump", "action_b", "instrument", "interact"]

var failures := 0
var checks := 0
var level
var band
var game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	level = load("res://scenes/levels/the_international.tscn").instantiate()
	root.add_child(level)
	await _frames(8)
	band = level.band
	var rooms = level.get_node("Rooms")
	var names: Array = rooms.get_children().map(func(r): return String(r.name))
	_check(names == ["Bar", "Stairs", "Corridor", "Attic"], "rooms: %s" % [names])
	var doors_ok := true
	for d in ["Bar/ToStairs", "Stairs/FromBar", "Stairs/ToCorridor", "Corridor/FromStairs", "Corridor/ToAttic", "Attic/FromLift"]:
		var door = rooms.get_node(d)
		doors_ok = doors_ok and door.get_node_or_null(door.target_door) != null
	_check(doors_ok, "every room's door leads into the next")
	var art_ok := true
	for a in level.get_node("Backdrops").get_children():
		art_ok = art_ok and a.texture != null and a.texture.get_size() == Vector2(1152, 720) and not a.lights.is_empty()
	_check(art_ok and level.get_node("Backdrops").get_child_count() == 4, "each room has its painting and its lamps glow")

	var bar = rooms.get_node("Bar")
	var geoff = band.member_by_id(&"geoff")
	var waiting = bar.get_node("Geoff")
	_check(band.members.size() == 5 and level.room_of_member(geoff) == bar and waiting.is_asleep()
		and geoff.global_position.distance_to(waiting.global_position) < 6.0,
		"Geoff's at the bar, waiting for his flip-flop (the other four with him)")
	band.switch_to(band.members.find(geoff))
	await _frames(2)
	_check(band.active != geoff, "you can't switch to Geoff until he has his flip-flop")
	var exit = bar.get_node("Exit")
	var router = root.get_node("SceneRouter")
	var target := [""]
	router.transition_started.connect(func(p): target[0] = p, CONNECT_ONE_SHOT)
	exit.interact(band.active, level)
	await _frames(2)
	_check(target[0] == "", "no way out without Geoff")

	# --- The bar: the key in a glass cabinet, Jay's slap (A). ---
	var door = bar.get_node("ToStairs")
	var key = bar.get_node("HotelKey")
	var cabinet = bar.get_node("KeyCabinet")
	_check(door.locked and not cabinet.is_broken, "the HOTEL door is locked; the key hangs in a glass cabinet")
	var jay = await _use(&"jay", Vector2(cabinet.global_position.x - 40, GY), 1.0)
	jay.stamina.refill()
	await _tap("action_a")
	await _frames(10)
	_check(cabinet.is_broken, "Jay slaps the glass cabinet open (A)")
	Input.action_press("move_right")
	await _frames(30)
	Input.action_release("move_right")
	_check(jay.inventory.has(&"hotel_key"), "Jay takes the hotel key")
	await _gather(door.global_position)
	door.interact(jay, level)
	await _idle()
	var stairs = rooms.get_node("Stairs")
	_check(not door.locked and level.members_in(stairs).size() == 4, "the key opens the HOTEL door: the four go up together")

	# --- The stairs: up the treads, the luggage, The Germ. ---
	var luggage = stairs.get_node("Luggage")
	var joep = await _use(&"joep", Vector2(STEP + 120, GY), 1.0)
	Input.action_press("move_right")
	await _frames(150)
	Input.action_release("move_right")
	_check(joep.global_position.y < 200.0 and joep.global_position.x < luggage.global_position.x,
		"Joep walks up the stairs to the landing; the luggage stops him (%.0f, %.0f)" % [joep.global_position.x, joep.global_position.y])
	jay = await _use(&"jay", Vector2(luggage.global_position.x - 40, 192), 1.0)
	jay.stamina.refill()
	await _tap("action_a")
	await _frames(20)
	_check(not luggage.is_broken, "a plain slap only dents the heavy luggage")
	joep = await _use(&"joep", Vector2(luggage.global_position.x - 64, 192), 1.0)
	await _tap("action_b")
	await _frames(5)
	_check(jay.is_boosted(), "Joep boosts Jay (B)")
	jay = await _use(&"jay", jay.global_position, 1.0)
	jay.stamina.refill()
	await _tap("action_a")
	await _frames(20)
	_check(luggage.is_broken, "the boosted slap smashes the luggage")

	# --- The corridor: the camera and the fire door, the lift button. ---
	var corridor = rooms.get_node("Corridor")
	await _gather(stairs.get_node("ToCorridor").global_position)
	stairs.get_node("ToCorridor").interact(band.active, level)
	await _idle()
	var cam = corridor.get_node("Camera")
	var fire = corridor.get_node("FireDoor")
	jay = await _use(&"jay", Vector2(STEP * 2 + 70, GY), 1.0)
	jay.global_position = Vector2(STEP * 2 + 250, GY)
	await _frames(4)
	_check(cam.tripped and fire.solid, "walk into the camera's view: ALARM, the fire door slams")
	level.restart_room()
	await _idle()
	joep = await _use(&"joep", Vector2(STEP * 2 + 96, GY), 1.0)
	await _tap("action_a")
	await _frames(75)                       # a hack takes a second
	jay.global_position = Vector2(STEP * 2 + 250, GY)
	await _frames(4)
	_check(not cam.active and not fire.solid, "Joep hacks the camera off through its wall plug: the door stays open")
	var lever = corridor.get_node("LiftButton")
	var gate = corridor.get_node("LiftGate")
	_check(gate.solid and lever.global_position.y <= 192.0, "the lift gate is shut; its call button is high on the wall")
	var nikki = await _use(&"nikki", Vector2(lever.global_position.x - 8, GY), 1.0)
	nikki.stamina.refill()
	Input.action_press("move_up")
	await _frames(2)
	await _tap("action_a")
	Input.action_release("move_up")
	await _frames(10)
	_check(lever.hit and not gate.solid, "Nikki pokes the button straight up (up + A): the lift gate opens")

	# --- The attic: the flip-flop on the bed. ---
	await _gather(corridor.get_node("ToAttic").global_position)
	corridor.get_node("ToAttic").interact(band.active, level)
	await _idle()
	var attic = rooms.get_node("Attic")
	attic.get_node("Rat").defeat()          # (it runs about right under the bed)
	joep = await _use(&"joep", Vector2(STEP * 3 + 370, GY), 1.0)
	Input.action_press("move_right")
	Input.action_press("jump")
	await _frames(30)
	Input.action_release("jump")
	await _frames(25)
	Input.action_release("move_right")
	await _frames(20)
	_check(joep.inventory.has(&"flip_flop"), "Joep jumps onto the bed and takes the flip-flop")

	# --- Back down to the bar, all four, and Geoff gets his flip-flop. ---
	for r in get_nodes_in_group(&"rat"):    # (no bites on the way down)
		r.defeat()
	for d in ["Attic/FromLift", "Corridor/FromStairs", "Stairs/FromBar"]:
		var back = rooms.get_node(d)
		await _gather(back.global_position)
		back.interact(band.active, level)
		await _idle()
	_check(level.members_in(bar).size() == 5, "back down through the hotel: all of them in the bar")
	joep = await _use(&"joep", waiting.global_position + Vector2(-20, 0), 1.0)
	await _frames(4)
	_check(not waiting.is_asleep() and not joep.inventory.has(&"flip_flop"), "the flip-flop goes back on Geoff's foot")
	band.switch_to(band.members.find(geoff))
	await _frames(2)
	_check(band.active == geoff, "Geoff's one of the band again")
	await _gather(exit.global_position)
	exit.interact(band.active, level)
	await _frames(3)
	_check(target[0] == "res://scenes/world/world_map.tscn" and game.get_flag(&"geoff_found") and not game.missing(&"geoff"),
		"all five out the front door: Geoff found")
	_check(game.party.size() == 5, "Geoff is back in the party")

	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


## Switch to member `id`, put them at `pos` facing `facing`.
func _use(id: StringName, pos: Vector2, facing: float):
	for a in ACTIONS:
		Input.action_release(a)
	await _idle()
	var m = band.member_by_id(id)
	band.switch_to(band.members.find(m), true)
	m.global_position = pos
	m.velocity = Vector2.ZERO
	m.facing = facing
	await _frames(3)
	return m


## Everyone awake in the active member's room stands at `pos` (a door).
func _gather(pos: Vector2) -> void:
	for a in ACTIONS:
		Input.action_release(a)
	await _idle()
	var room = level.room_of_member(band.active)
	var i := 0
	for m in band.members:
		if level.room_of_member(m) == room and not band.asleep.has(m):
			m.global_position = pos + Vector2(-20 + i * 10, -4)
			m.velocity = Vector2.ZERO
			i += 1
	await _frames(10)


func _idle() -> void:
	var n := 0
	while (level.is_busy or paused) and n < 600:
		await physics_frame
		n += 1
	await _frames(3)


## Jump, jump again near the top, drift right until x, onto a ledge.
func _double_jump_to(m, x: float) -> void:
	Input.action_press("jump")
	await _frames(12)
	Input.action_release("jump")
	await _frames(6)
	Input.action_press("move_right")
	Input.action_press("jump")
	for i in 60:
		await physics_frame
		if i == 14:
			Input.action_release("jump")
		if m.global_position.x >= x:
			break
	Input.action_release("jump")
	Input.action_release("move_right")
	await _frames(30)


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failures += 1
