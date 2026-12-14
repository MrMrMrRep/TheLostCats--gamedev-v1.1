extends SceneTree
## Headless checks for skills v3 (docs/skills.md) on the practice hall
## (scenes/levels/abilities_test.tscn, exits 1 on failure): one speed and one
## jump per member, who crawls and wall-slides, then each station: Joep's hack
## (a second's channel) and boost, Jay's slap and push, the Germ's punch, stomp,
## guard and Four + Slap, Nikki's bridge and poke, Geoff's talk and the
## Showstopper, prices and food.
## Run: godot --headless --path . --script res://tests/test_abilities.gd
## Game classes stay untyped: naming them here would compile them before the
## autoloads exist in --script mode.

const EXPECTED_CHECKS := 52
const GY := 288.0
const T := 24.0
const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "jump", "action_a", "action_b",
	"instrument", "sprint", "interact", "use_item"]

var failures := 0
var checks := 0
var deaths := []
var level
var band
var hall


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	level = load("res://scenes/levels/abilities_test.tscn").instantiate()
	root.add_child(level)
	await _frames(5)
	band = level.band
	hall = level.get_node("Rooms/Hall")
	level.member_died.connect(func(m, c): deaths.append("%s (%s)" % [m.profile.display_name, c]))

	await _test_basics()
	await _test_joep()
	await _test_jay()
	await _test_germ()
	await _test_nikki()
	await _test_geoff()
	await _test_food()
	_check(deaths.is_empty(), "nobody died during the skill tests %s" % [deaths])

	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


# --- Everyone -------------------------------------------------------------------

func _test_basics() -> void:
	_check(band.members.map(func(m): return m.profile.id) == [&"geoff", &"nikki", &"jay", &"joep", &"germ"],
		"the band in hotkey order: 1 Geoff, 2 Nikki, 3 Jay, 4 Joep, 5 the Germ")
	var stats := {}
	for m in band.members:
		stats[m.profile.id] = [m.profile.power, m.health.max_hp, m.inventory.size]
	_check(stats == {&"geoff": [2, 2, 2], &"nikki": [3, 3, 3], &"jay": [4, 4, 4], &"joep": [2, 2, 2], &"germ": [5, 5, 5]},
		"Power, HP and pockets: %s" % [stats])
	# One speed per member, no run button.
	var speed := {}
	for id in [&"joep", &"germ", &"jay"]:
		var m = await _use(id, Vector2(60, GY), 1.0)
		Input.action_press("move_right")
		Input.action_press("sprint")
		await _frames(30)
		speed[id] = m.velocity.x
		_release_all()
	_check(speed[&"joep"] > speed[&"germ"] and speed[&"germ"] > speed[&"jay"],
		"one speed each, Shift does nothing: Joep %.0f > the Germ %.0f > Jay %.0f px/s" % [speed[&"joep"], speed[&"germ"], speed[&"jay"]])
	# Jump heights.
	var up := {}
	for id in [&"joep", &"jay"]:
		var m = await _use(id, Vector2(100, GY), 1.0)
		var peak := GY
		Input.action_press("jump")
		for i in 50:
			await physics_frame
			peak = minf(peak, m.global_position.y)
		_release_all()
		await _frames(30)
		up[id] = (GY - peak) / T
	_check(up[&"joep"] > 2.9 and up[&"jay"] > 1.9 and up[&"jay"] < 2.4,
		"jumps: Joep %.2f tiles, Jay %.2f" % [up[&"joep"], up[&"jay"]])
	var jay = await _use(&"jay", Vector2(150, GY), 1.0)
	_check(await _run_and_jump(jay, [8 * T, 11 * T, 12.6 * T], 16 * T, 300), "Jay (the lowest jump) gets over the pillars, step by step")
	# Crouch and wall slide: Joep only.
	var joep = await _use(&"joep", Vector2(100, GY), 1.0)
	Input.action_press("move_down")
	await _frames(3)
	var crouch: bool = joep.crouching and joep.get_node("Collision").shape.size.y < 15.0
	_release_all()
	jay = await _use(&"jay", Vector2(100, GY), 1.0)
	Input.action_press("move_down")
	await _frames(3)
	_check(crouch and not jay.crouching, "hold down: Joep crouches to half height, Jay doesn't")
	_release_all()
	joep = await _use(&"joep", Vector2(44 * T - 14, 60), 1.0)
	Input.action_press("move_right")
	await _frames(20)
	var slid: bool = joep.wall_sliding
	_release_all()
	await _frames(40)
	jay = await _use(&"jay", Vector2(44 * T - 14, 60), 1.0)
	Input.action_press("move_right")
	await _frames(20)
	_check(slid and not jay.wall_sliding, "against a wall: Joep slides, Jay just falls")
	_release_all()
	await _frames(40)
	# The mic stand: R swings it (A is everyone's own attack now).
	var rat = hall.get_node("PenRat")
	rat.reset_state()
	rat.global_position = Vector2(23 * T, GY)
	rat.stun(3.0)
	var germ = await _use(&"germ", Vector2(23 * T - 30, GY), 1.0)
	germ.inventory.clear()
	germ.add_item(load("res://resources/items/mic_stand.tres"))
	germ.inventory.selected = germ.inventory.index_of(&"mic_stand")
	await _tap("use_item")
	await _frames(2)
	_check(not rat.alive, "R with the mic stand selected: a swing knocks the rat out")
	germ.inventory.clear()


# --- Joep -------------------------------------------------------------------------

func _test_joep() -> void:
	var panel = hall.get_node("HackPanel")
	var gate = hall.get_node("JoepGate")
	var jay = await _use(&"jay", panel.global_position, 1.0)
	await _tap("action_a")
	await _frames(70)
	_check(not panel.used and gate.solid, "Jay can't hack the panel")
	var joep = await _use(&"joep", panel.global_position, 1.0)
	await _tap("action_a")
	await _frames(10)
	Input.action_press("move_right")       # moving breaks the channel
	await _frames(4)
	_release_all()
	await _frames(70)
	_check(not panel.used and joep.ability.hack_target == null, "a hack is a second's channel: moving cancels it")
	joep = await _use(&"joep", panel.global_position, 1.0)
	await _tap("action_a")
	await _frames(30)
	var halfway: bool = not panel.used
	await _frames(45)
	_check(halfway and panel.used and not gate.solid, "Joep stands still a second: the panel opens his gate")
	_check(await _walks_past(&"geoff", 42 * T, 46 * T), "Geoff walks through the open gate")
	# 5 tiles up: the double jump.
	joep = await _use(&"joep", Vector2(47 * T, GY), 1.0)
	joep.inventory.clear()
	Input.action_press("jump")             # full jump: hold to the top...
	for i in 40:
		await physics_frame
		if i > 4 and joep.velocity.y >= -20.0:
			break
	Input.action_release("jump")
	await physics_frame
	Input.action_press("jump")             # ...then the second one
	for i in 60:
		await physics_frame
		if joep.global_position.y < 7 * T - 4:
			Input.action_press("move_right")
		if joep.global_position.x > 49 * T:
			break
	_release_all()
	await _frames(30)
	_check(joep.global_position.y <= 7 * T + 1.0 and joep.beers == 1, "Joep's double jump: up the 5-tile shelf, a beer (y %.0f)" % joep.global_position.y)
	joep.inventory.clear()
	# The low beam: Joep crawls under it.
	joep = await _use(&"joep", Vector2(52 * T, GY), 1.0)
	Input.action_press("move_down")
	Input.action_press("move_right")
	await _frames(90)
	_release_all()
	await _frames(5)
	_check(joep.global_position.x > 57 * T, "Joep crawls under the low beam (x %.0f)" % joep.global_position.x)
	# B: boost a mate.
	joep = await _use(&"joep", Vector2(60 * T, GY), 1.0)
	jay = band.member_by_id(&"jay")
	_place(jay, Vector2(61 * T, GY))
	await _tap("action_b")
	_check(jay.is_boosted(), "B: Joep boosts Jay (3 tiles)")
	jay.boosted_left = 0.0


# --- Jay ----------------------------------------------------------------------------

func _test_jay() -> void:
	var glass = hall.get_node("GlassWall")
	var thin = hall.get_node("ThinWall")
	var jay = await _use(&"jay", glass.global_position + Vector2(-60, 0), 1.0)
	jay.stamina.refill()
	await _tap("action_a")
	await _frames(3)
	_check(glass.is_broken, "Jay's slap breaks the glass from 2.5 tiles")
	var germ = await _use(&"germ", thin.global_position + Vector2(-26, 0), 1.0)
	for i in 3:
		await _tap("action_a")
		await _frames(12)
	_check(not thin.is_broken, "the Germ's punches don't break a thin wall")
	jay = await _use(&"jay", thin.global_position + Vector2(-50, 0), 1.0)
	jay.stamina.refill()
	await _tap("action_b")
	await _frames(3)
	_check(thin.is_broken, "B slaps too (let go): the thin wall breaks")
	# The flight case: Power 4 pushes it.
	var case = hall.get_node("FlightCase")
	var x0: float = case.global_position.x
	await _use(&"geoff", case.global_position + Vector2(-20, 0), 1.0)
	Input.action_press("move_right")
	await _frames(40)
	_release_all()
	_check(absf(case.global_position.x - x0) < 1.0, "Geoff (Power 2) can't move the flight case")
	jay = await _use(&"jay", case.global_position + Vector2(-20, 0), 1.0)
	Input.action_press("move_right")
	for i in 240:
		await physics_frame
		if case.global_position.x >= 77 * T:
			break
	_release_all()
	_check(case.global_position.x > x0 + 48.0, "Jay (Power 4) pushes it up to the ledge (%.0f px)" % (case.global_position.x - x0))
	var geoff = await _use(&"geoff", Vector2(74 * T, GY), 1.0)
	_check(await _run_and_jump(geoff, [case.global_position.x - 30.0, case.global_position.x], 79 * T, 300),
		"with the case as a step Geoff gets up the 3-tile ledge")
	# Arming: hold B and switch away.
	jay = await _use(&"jay", Vector2(84 * T, 9 * T), 1.0)
	Input.action_press("action_b")
	await _frames(6)
	band.switch_to(band.members.find(band.member_by_id(&"germ")), true)
	await _frames(2)
	_release_all()
	_check(jay.armed_left > 0.0, "hold B on Jay, switch away: he's armed (%.1f s)" % jay.armed_left)
	jay.armed_left = 0.0


# --- The Germ ----------------------------------------------------------------------

func _test_germ() -> void:
	var crates = hall.get_node("Crates")
	var joep = await _use(&"joep", crates.global_position + Vector2(-24, 0), 1.0)
	await _tap("action_a")
	await _frames(70)
	_check(not crates.is_broken, "Joep's A does nothing to crates")
	var germ = await _use(&"germ", crates.global_position + Vector2(-26, 0), 1.0)
	await _tap("action_a")
	await _frames(5)
	_check(crates.is_broken, "the Germ punches through the crates")
	var rat = hall.get_node("Rat1")
	hall.get_node("Rat2").defeat()
	germ = await _use(&"germ", Vector2(98 * T - 26, GY), 1.0)
	await _frames(20)
	rat.reset_state()
	rat.global_position = Vector2(98 * T, GY)
	rat.stun(3.0)
	await _frames(2)
	await _tap("action_a")
	await _frames(3)
	_check(not rat.alive, "a punch knocks a rat out")
	# The cracked floor: Jay's slap doesn't, the stomp does.
	var slab = hall.get_node("CrackedSlab")
	var jay = await _use(&"jay", Vector2(103 * T, GY), 1.0)
	jay.stamina.refill()
	await _tap("action_a")
	await _frames(5)
	_check(not slab.is_broken, "a slap doesn't break a cracked floor")
	germ = await _use(&"germ", Vector2(105.5 * T, GY), 1.0)
	germ.stamina.refill()
	germ.inventory.clear()
	await _tap("action_b")
	await _frames(40)
	_check(slab.is_broken and germ.beers == 1, "B: the Germ stomps through the cracked floor (a beer underneath)")
	_check(germ.stamina.current_stamina < germ.stamina.max_stamina, "the stomp costs stamina")
	germ.inventory.clear()
	# Guard: hold down, 1 less damage.
	germ = await _use(&"germ", Vector2(108 * T, GY), 1.0)
	Input.action_press("move_down")
	await _frames(4)
	var hp: int = germ.health.hp
	germ.hurt(2, germ.global_position + Vector2(20, 0))
	_release_all()
	_check(germ.ability.guarding and germ.health.hp == hp - 1, "hold down: the Germ guards (2 damage -> 1)")
	germ.health.restore(5)
	await _frames(70)
	# The thick wall: a slap only cracks it; Four + Slap breaks it.
	var thick = hall.get_node("ThickWall")
	jay = await _use(&"jay", thick.global_position + Vector2(-50, 0), 1.0)
	jay.stamina.refill()
	await _tap("action_a")
	await _frames(5)
	_check(not thick.is_broken, "a plain slap only cracks the thick wall")
	germ = await _use(&"germ", thick.global_position + Vector2(-80, 0), 1.0)
	germ.stamina.refill()
	Input.action_press("action_b")
	await _frames(6)
	band.switch_to(band.members.find(jay), true)
	_place(jay, thick.global_position + Vector2(-50, 0))
	jay.facing = 1.0
	await _frames(2)
	_release_all()
	await _frames(30)
	_check(germ.armed_left > 0.0, "hold B on the Germ, switch away: armed")
	jay.stamina.refill()
	await _tap("action_a")
	await _frames(5)
	_check(thick.is_broken and level.flag(&"combo_done"), "Four + Slap: Jay slaps, the armed Germ stomps, the thick wall goes")
	_check(await _walks_past(&"geoff", 110 * T, 114 * T), "and Geoff walks through")


# --- Nikki ---------------------------------------------------------------------------

func _test_nikki() -> void:
	var nikki = await _use(&"nikki", Vector2(123 * T + 12, GY), 1.0)
	nikki.stamina.refill()
	await _tap("action_b")
	await _frames(3)
	var bridges := get_nodes_in_group(&"note_bridge")
	_check(bridges.size() == 1, "B: a bridge of notes over the 6-tile pit")
	var first = bridges[0] if bridges.size() > 0 else null
	_place(nikki, Vector2(126 * T, GY - 4))
	await _frames(10)
	nikki.stamina.refill()
	await _tap("action_b")
	await _frames(3)
	bridges = get_nodes_in_group(&"note_bridge")
	_check(bridges.size() == 1 and bridges[0] == first, "no new bridge while standing on one")
	_place(nikki, Vector2(122 * T, GY))
	await _frames(5)
	# Switch away: the bridge keeps playing; Geoff crosses.
	var geoff = await _use(&"geoff", Vector2(120 * T, GY), 1.0)
	Input.action_press("move_right")
	var across := false
	for i in 200:
		await physics_frame
		if geoff.global_position.x > 131 * T and geoff.is_on_floor():
			across = true
			break
	_release_all()
	_check(across and not geoff.is_dead, "switch away: the bridge holds, Geoff walks across (x %.0f)" % geoff.global_position.x)
	await _use(&"nikki", Vector2(121 * T, GY), -1.0)
	Input.action_press("move_left")
	await _frames(10)
	_release_all()
	await _frames(400)
	_check(get_nodes_in_group(&"note_bridge").is_empty(), "back to Nikki and moving: the bridge stops and fades")
	# The poke: aim up-right at the rope behind the gate.
	var rope = hall.get_node("GateRope")
	var gate = hall.get_node("NikkiGate")
	nikki = await _use(&"nikki", Vector2(rope.global_position.x - (GY - 18.0 - rope.global_position.y) - 8.0, GY), 1.0)
	nikki.stamina.refill()
	Input.action_press("move_up")
	Input.action_press("move_right")
	await physics_frame
	await _tap("action_a")
	_release_all()
	await _frames(5)
	_check(rope.hit and not gate.solid, "A: Nikki pokes the rope up-right (10 tiles): the gate opens")


# --- Geoff ----------------------------------------------------------------------------

func _test_geoff() -> void:
	var bouncer = hall.get_node("Bouncer")
	var security = hall.get_node("Security")
	var sound = hall.get_node("SoundGuy")
	var rat = hall.get_node("Rat")
	rat.reset_state()
	rat.global_position = Vector2(3880, GY)
	rat.stun(5.0)
	var geoff = await _use(&"geoff", Vector2(3860, GY), 1.0)
	geoff.stamina.refill()
	await _tap("action_a")
	_check(geoff.stamina.current_stamina == geoff.stamina.max_stamina and rat.alive, "A: Geoff can't talk to a rat (nothing spent)")
	await _use(&"joep", bouncer.global_position + Vector2(-20, 0), 1.0)
	await _tap("interact")
	_check(not bouncer.persuaded, "the bouncer turns Joep away")
	geoff = await _use(&"geoff", bouncer.global_position + Vector2(-56, 0), 1.0)
	geoff.stamina.refill()
	await _tap("action_a")
	_check(bouncer.persuaded and geoff.stamina.current_stamina < geoff.stamina.max_stamina, "A: Geoff talks the bouncer round (from 2 tiles)")
	geoff = await _use(&"geoff", security.global_position + Vector2(-50, 0), 1.0)
	await _tap("action_a")
	geoff = await _use(&"geoff", sound.global_position + Vector2(-40, 0), 1.0)
	await _tap("action_a")
	_check(security.persuaded and sound.persuaded, "security and the sound guy too")
	rat.reset_state()
	rat.global_position = Vector2(3840, GY)
	# The crowd: pushes you back; the Showstopper (hold B, let go) clears it.
	var crowd = hall.get_node("Crowd")
	var joep = await _use(&"joep", Vector2(178 * T, GY), 1.0)
	joep.health.restore(5)
	Input.action_press("move_right")
	await _frames(60)
	_release_all()
	_check(joep.global_position.x < 181 * T and not crowd.gone, "the crowd pushes Joep back (x %.0f)" % joep.global_position.x)
	joep.health.restore(5)
	var charges: int = level.showstopper_charges
	geoff = await _use(&"geoff", Vector2(174 * T, GY), 1.0)
	geoff.stamina.refill()
	Input.action_press("action_b")
	await _frames(45)
	Input.action_release("action_b")
	await _frames(5)
	_check(crowd.gone and level.flag(&"hall_crowd") and level.showstopper_charges == charges - 1,
		"B, hold and let go: the Showstopper, the crowd runs for the bar (a charge used)")
	# Prices: the tip jar, then a beer at the bar.
	var game = root.get_node("Game")
	game.coins = 0
	await _walks_past(&"joep", 184 * T, 187 * T)
	_check(game.coins == 20, "the tip jar: +20 coins")
	var bar = hall.get_node("Bar")
	joep = await _use(&"joep", bar.global_position, 1.0)
	joep.inventory.clear()
	await _frames(2)
	await _tap("interact")
	_check(game.coins == 10 and joep.beers == 1, "Joep buys a beer: 10 coins")
	geoff = await _use(&"geoff", bar.global_position, 1.0)
	geoff.inventory.clear()
	await _frames(2)
	await _tap("interact")
	_check(game.coins == 3 and geoff.beers == 1, "Geoff buys one: 7 coins (better prices)")
	geoff.inventory.clear()
	joep.inventory.clear()
	var staff = hall.get_node("StaffDoor")
	await _use(&"joep", staff.global_position, 1.0)
	await _tap("interact")
	_check(staff.locked and level.room_of_member(band.active) == hall, "STAFF ONLY: Joep can't get in")
	geoff = await _use(&"geoff", staff.global_position + Vector2(-30, 0), 1.0)
	geoff.stamina.refill()
	await _tap("action_a")
	_check(not staff.locked, "Geoff talks the staff door open")


# --- Food -----------------------------------------------------------------------------

func _test_food() -> void:
	var jay = await _use(&"jay", Vector2(4700, GY), 1.0)
	jay.inventory.clear()
	jay.add_beer()
	jay.health.restore(2)
	await _tap("use_item")
	_check(jay.health.hp == 3 and jay.beers == 0, "R drinks the beer: +1 HP (%d)" % jay.health.hp)
	jay.add_item(load("res://resources/items/pizza.tres"))
	await _frames(2)
	jay.inventory.selected = jay.inventory.index_of(&"pizza")
	await _tap("use_item")
	_check(jay.health.hp == 4, "pizza: +2 HP, up to his max of 4 (%d)" % jay.health.hp)
	jay.inventory.clear()


# --- Helpers ----------------------------------------------------------------------------

## Switch to member `id`, put them at `pos` facing `facing`; the others are
## parked at the start, out of the way.
func _use(id: StringName, pos: Vector2, facing: float):
	_release_all()
	await _await_idle()
	var m = band.member_by_id(id)
	var index: int = band.members.find(m)
	band.switch_to(index, true)
	for i in band.members.size():
		if i != index:
			_place(band.members[i], Vector2(40 + i * 8, GY))
	_place(m, pos)
	m.facing = facing
	await _frames(3)
	return m


func _place(m, pos: Vector2) -> void:
	m.global_position = pos
	m.velocity = Vector2.ZERO


## Member walks right from x0 for up to 3 s; true if they pass x1 alive.
func _walks_past(id: StringName, x0: float, x1: float) -> bool:
	var m = await _use(id, Vector2(x0, GY), 1.0)
	Input.action_press("move_right")
	var ok := false
	for i in 180:
		await physics_frame
		if level.is_busy:
			break
		if m.global_position.x > x1:
			ok = true
			break
	Input.action_release("move_right")
	await _await_idle()
	return ok and not m.is_dead


## Hold right, jump (from the ground) at each x in `jumps`; true when past end_x on the floor.
func _run_and_jump(m, jumps: Array, end_x: float, max_frames: int) -> bool:
	var todo := jumps.duplicate()
	var hold := 0
	Input.action_press("move_right")
	var ok := false
	for i in max_frames:
		await physics_frame
		if level.is_busy:
			break
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("jump")
		if not todo.is_empty() and m.global_position.x >= todo[0] and m.is_on_floor() and hold == 0:
			todo.pop_front()
			Input.action_press("jump")
			hold = 20
		if m.global_position.x >= end_x and m.is_on_floor():
			ok = true
			break
	_release_all()
	return ok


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
	_release_all()
	await _frames(30)


func _await_idle() -> void:
	var n := 0
	while (level.is_busy or paused) and n < 600:
		await physics_frame
		n += 1


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame


func _release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failures += 1
