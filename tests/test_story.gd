extends SceneTree
## Headless checks for the story, chapter A (exits 1 on failure): Joep's
## wiring puzzle (HackPuzzle: one solution per board, its rules, undo, hints,
## both boards to open the lock); the intro film at the storage (and skipping
## it); Geordie's gate code and the broken keypad (only Joep hacks it); the
## storage level without Geoff (he's still lost), every member's one skill on
## the way to unit 13, Beth's key, the four instruments one each into the van,
## Geordie's Monster; all together to Geordie, out beside the van and in:
## chapter B, off to get Geoff (the rest: tests/test_world.gd).
## Run: godot --headless --path . --script res://tests/test_story.gd
## Game classes stay untyped: naming them here would compile them before the
## autoloads exist in --script mode.

const EXPECTED_CHECKS := 79
const GY := 288.0
const STEP := 1200.0
const T := 24.0
const ACTIONS := ["move_left", "move_right", "move_up", "jump", "action_b", "instrument", "interact"]

var failures := 0
var checks := 0
var game
var router
var story
var map
var level
var band


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	router = root.get_node("SceneRouter")
	story = load("res://scripts/story/story.gd")
	await _test_puzzle()
	await _test_intro()
	await _test_gate()
	await _test_storage()
	await _test_off_to_get_geoff()
	await _test_lost_key()
	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


# --- Joep's hack: the wiring puzzle -----------------------------------------

func _test_puzzle() -> void:
	var hp = load("res://scripts/ui/hack_puzzle.gd")
	var p = hp.open(root)
	await _frames(2)
	_check(paused, "the puzzle pauses the game")
	var unique := true
	for i in hp.LEVELS.size():
		p.load_level(i)
		unique = unique and p.count_solutions(3) == 1
	_check(unique, "every board has exactly one solution")
	p.load_level(0)
	# Board 1: "21." / ".12" / "2.2"  (nodes 0:(0,0) 1:(1,0) 2:(1,1) 3:(2,1) 4:(0,2) 5:(2,2))
	_check(not p.toggle(0, 2) and not p.toggle(0, 3), "no diagonal wires, only to the next node in line")
	_check(p.toggle(0, 1) and p.wires_at(0) == 1 and p.toggle(0, 1) and p.wires_at(0) == 2
		and p.toggle(0, 1) and p.wires_at(0) == 0, "a click adds a wire: none, one, two, none")
	p.toggle(0, 1)
	p.undo()
	_check(p.wires_at(0) == 0, "undo")
	p.redo()
	_check(p.wires_at(0) == 1, "redo")
	# Crossing: on board 2 find two wires that would cross.
	p.load_level(1)
	var pair := []
	for e in p.edges.size():
		for f in p.edges.size():
			if pair.is_empty() and p._crosses(e, f):
				pair = [e, f]
	var refused := false
	if not pair.is_empty():
		var a = p.edges[pair[0]]
		var b = p.edges[pair[1]]
		p.toggle(a.x, a.y)
		refused = not p.toggle(b.x, b.y)
	_check(not pair.is_empty() and refused, "wires can't cross")
	p.load_level(0)
	var got := [null]
	p.finished.connect(func(ok): got[0] = ok)
	for i in 30:                            # hints, one wire at a time
		if p.solved_at >= 0.0:
			break
		p.hint()
	_check(p.is_solved() and p.level == 0, "hints wire up board 1: every number met, one circuit")
	await _seconds(1.6)
	_check(p.level == 1 and got[0] == null, "solved: on to board 2")
	p.wires = p.solution()
	p._check_solved()
	await _seconds(1.6)
	_check(got[0] == true and not paused, "board 2 solved: the lock opens, the game runs on")
	p = hp.open(root)
	got = [null]
	p.finished.connect(func(ok): got[0] = ok)
	await _frames(2)
	p.give_up()
	await _frames(2)
	_check(got[0] == false and not paused, "Back gives up")


# --- Chapter A: the intro at the storage ------------------------------------

func _test_intro() -> void:
	game.party.assign(game.MEMBERS)
	game.set_flag(&"intro_pending")
	router.pending_spawn = &"StorageGate"
	map = await _load_map()
	await _frames(3)
	var intro = map.get_node_or_null("Intro")
	var ids: Array = map.party.map(func(m): return m.profile.id)
	_check(intro != null and map.cutscene and not ids.has(&"geoff") and ids.size() == 4,
		"a new tour opens on the intro film: four of them (no Geoff)")
	var jay = _member(&"jay")
	var x0: float = jay.global_position.x
	await _seconds(5.0)
	_check(jay.global_position.x > x0 + 200.0 and map.riding_sprite(jay) and map.zoom < 2.0 and map.zoom > 1.5,
		"Jay cycles in, the camera eases out from close up (zoom %.2f)" % map.zoom)
	var cam_x: float = map.band.camera.get_screen_center_position().x
	_check(absf(jay.global_position.x - cam_x) < 30.0,
		"the camera keeps Jay in the middle (%.0f px off)" % (jay.global_position.x - cam_x))
	var joep = _member(&"joep")
	var nikki = _member(&"nikki")
	_check(joep.sprite.animation == nikki.sprite.animation and joep.sprite.frame != nikki.sprite.frame,
		"Joep and Nikki walk out of step (frames %d, %d)" % [joep.sprite.frame, nikki.sprite.frame])
	var back_lane: Array = map.find_children("*", "WorldTraffic", true, false).filter(
		func(t): return t.lane == 0)   # Lane.BACK: westbound, the van's lane
	_check(not back_lane.is_empty() and back_lane.all(func(t): return t.quiet),
		"no new cars down the van's lane during the film")
	await _tap("interact")                  # skip
	await _frames(40)
	_check(map.dialogue.is_open, "skipped: straight to Geordie's mission")
	_check(map.zoom * game.view_zoom >= 2.25, "the conversation in close-up (%.0f%% of the street view)"
		% (map.zoom * game.view_zoom / map.cam_cfg.zoom_walk * 100.0))
	await _finish_talk()
	var gate = map.get_node("Places/Storage/StorageGate")
	var bikes = null
	var van = null
	for v in map.vehicles():
		if v.kind == 0:
			bikes = v
		else:
			van = v
	_check(game.get_flag(&"intro_seen") and game.get_flag(&"quest_geoff", "") == "" and not map.cutscene,
		"after the film: the gear first (chapter A)")
	_check(absf(bikes.global_position.x - gate.global_position.x) < 100.0 and absf(van.global_position.x - gate.global_position.x) < 260.0
		and map.get_node("Places/Storage/Geordie").visible, "the bikes by the gate, the van parked, Geordie there")
	_check(map.hud._objective.text.contains("Geordie"), "objective: %s" % map.hud._objective.text)
	# Traffic again, and it drives past the parked van (at the kerb) instead of queueing behind it.
	_check(back_lane.all(func(t): return not t.quiet), "the traffic comes back after the film")
	var tr = back_lane[0]
	var cx: float = van.global_position.x - tr.global_position.x + 70.0
	tr._cars = [[cx, -1.0, 40.0, 0, Color.WHITE, 0.0, 7, 0, 40.0, 1.0]]   # a car, westbound, left lane
	for i in 30:
		tr._follow(0.05)
	_check(not van.occupied and tr._cars[0][2] > 35.0, "a car drives past the parked van (%.0f px/s)" % tr._cars[0][2])
	tr._cars.clear()
	_check(map.radio.play_title("Drums Motif") and map.radio.now_playing().contains("Drums Motif"),
		"the van's radio plays the band's Drums Motif (%s)" % map.radio.now_playing())
	map.radio.power(false)


# --- Chapter A: the code and the keypad -------------------------------------

func _test_gate() -> void:
	map.queue_free()
	await _frames(2)
	router.pending_spawn = &"StorageGate"
	map = await _load_map()
	_check(map.hud._objective.text.contains("Geordie") and map.party.size() == 4, "four of them (no Geoff yet): to Geordie (%s)" % map.hud._objective.text)
	var gate = map.get_node("Places/Storage/StorageGate")
	await _place_leader(gate.global_position.x)
	map.switch_leader(_member(&"jay"))
	await _frames(25)
	await _tap("interact")
	await _frames(5)
	_check(not gate.is_open() and not map.talking, "no code yet: the keypad stays shut")
	var geordie = map.get_node("Places/Storage/Geordie")
	await _place_leader(geordie.global_position.x)
	await _tap("interact")
	await _finish_talk()
	_check(game.get_flag(&"gate_code") and map.hud._objective.text.contains("keypad"), "Geordie gives the code (%s)" % map.hud._objective.text)
	await _place_leader(gate.global_position.x)
	await _tap("interact")
	await _frames(5)
	_check(not gate.is_open() and not map.talking and _puzzle() == null, "the keypad's broken: only Joep can hack it")
	map.switch_leader(_member(&"joep"))
	await _place_leader(gate.global_position.x)
	for i in 3:
		await _tap("interact")
		await _frames(2)
		if map.talking:
			break
	await _seconds(1.2)
	var p = _puzzle()
	_check(p != null and map.talking, "Joep at the keypad: the wiring puzzle")
	for i in 2:
		p.wires = p.solution()
		p._check_solved()
		await _seconds(1.6)
	await _seconds(1.5)
	_check(gate.is_open() and not map.talking and not geordie.visible, "solved: ACCESS GRANTED, Geordie's in the yard")
	var target := [""]
	router.transition_started.connect(func(path): target[0] = path, CONNECT_ONE_SHOT)
	await _tap("interact")
	await _frames(3)
	_check(target[0] == "res://scenes/levels/storage.tscn", "the open gate leads into the storage")
	await _frames(60)
	for n in root.get_children():
		if n.name != "Game" and n.name != "SceneRouter" and n.name != "Audio" and n != map and n.get_class() != "CanvasLayer":
			if n.scene_file_path != "":
				n.queue_free()
	router.is_transitioning = false
	map.queue_free()
	await _frames(5)


# --- Chapter A: the storage level (Geoff's still lost) ----------------------

func _test_storage() -> void:
	game.party.assign(game.MEMBERS)
	level = load("res://scenes/levels/storage.tscn").instantiate()
	root.add_child(level)
	await _frames(8)
	band = level.band
	var rooms = level.get_node("Rooms")
	var names: Array = rooms.get_children().map(func(r): return String(r.name))
	_check(names == ["Dock", "Floor2", "BethRoom", "Unit"], "rooms: %s" % [names])
	var doors_ok := true
	for d in ["Dock/ToFloor2", "Floor2/FromLift", "Floor2/UnitDoor", "Floor2/ToBeth", "BethRoom/FromHatch", "Unit/FromCorridor"]:
		var door = rooms.get_node(d)
		doors_ok = doors_ok and door.get_node_or_null(door.target_door) != null
	_check(doors_ok, "every door leads somewhere")
	var dock = rooms.get_node("Dock")
	_check(band.members.size() == 4 and band.member_by_id(&"geoff") == null and level.members_in(dock).size() == 4,
		"the four of them in the yard, by the van (Geoff's still lost)")
	for r in get_nodes_in_group(&"rat"):    # rats are timing, not gates
		r.defeat()
	var geordie = dock.get_node("Geordie")
	geordie.interact(band.active, level)
	_check(geordie.said.contains("unit 13"), "Geordie: the instruments are up in unit 13")

	# The dock: Joep hacks the goods lift.
	var lift = dock.get_node("ToFloor2")
	var jay = await _use(&"jay", lift.global_position + Vector2(-24, 0), 1.0)
	lift.interact(jay, level)
	await _frames(2)
	_check(lift.locked, "the lift is dead")
	var joep = await _use(&"joep", lift.global_position + Vector2(-24, 0), 1.0)
	await _tap("action_a")
	await _frames(75)                       # a hack takes a second
	_check(not lift.locked, "Joep hacks the lift (J, a second's channel)")
	await _gather(lift.global_position)
	lift.interact(band.active, level)
	await _idle()
	var floor2 = rooms.get_node("Floor2")
	_check(level.members_in(floor2).size() == 4 and floor2.get_node_or_null("Caretaker") == null,
		"up to the second floor, all four (no caretaker: only Geoff could talk him round)")
	var unit_door = floor2.get_node("UnitDoor")
	joep = await _use(&"joep", unit_door.global_position, 1.0)
	unit_door.interact(joep, level)
	_check(unit_door.locked, "unit 13 is locked (Beth has the key)")

	# The stud wall: Jay's slap.
	var wall = floor2.get_node("StudWall")
	jay = await _use(&"jay", wall.global_position + Vector2(-30, 0), 1.0)
	jay.stamina.refill()
	await _tap("action_a")
	await _frames(20)
	_check(wall.is_broken, "Jay slaps through the stud wall (J)")

	# The fire shutter: someone heavy on the plate, Joep jams the motor.
	var shutter = floor2.get_node("Shutter")
	var plate = floor2.get_node("ShutterPlate")
	_check(shutter.solid, "the fire shutter's down")
	var germ = await _use(&"germ", plate.global_position + Vector2(0, -2), 1.0)
	await _frames(10)
	_check(not shutter.solid, "the Germ on the plate holds the shutter up")
	joep = await _use(&"joep", shutter.global_position + Vector2(-40, 0), 1.0)
	Input.action_press("move_right")
	await _walk_until(joep, func(): return joep.global_position.x > STEP + 18 * T + 12)
	Input.action_release("move_right")
	_check(joep.global_position.x > shutter.global_position.x + 20.0, "Joep slips under it")
	joep = await _use(&"joep", floor2.get_node("ShutterMotor").global_position, 1.0)
	await _tap("action_a")
	await _frames(75)
	_check(level.flag(&"shutter_jammed"), "Joep hacks the shutter motor: jammed open")
	germ = await _use(&"germ", plate.global_position + Vector2(-60, 0), 1.0)
	await _frames(10)
	_check(not shutter.solid, "it stays up when the Germ steps off")

	# The broken floor (6 tiles): Nikki's bridge.
	var nikki = await _use(&"nikki", Vector2(STEP + 21 * T - 11, GY), 1.0)
	nikki.stamina.refill()
	await _bridge()
	_check(get_nodes_in_group(&"note_bridge").size() == 1, "Nikki plays a bridge over the broken floor (K)")
	var walker = await _use(&"germ", Vector2(STEP + 20 * T, GY), 1.0)
	Input.action_press("move_right")       # to the end of the notes, and a hop
	await _walk_until(walker, func(): return walker.global_position.x > STEP + 26 * T - 24)
	await _hold("jump", 10)
	await _walk_until(walker, func(): return walker.global_position.x > STEP + 28 * T and walker.is_on_floor())
	Input.action_release("move_right")
	_check(walker.global_position.x > STEP + 27 * T and walker.is_on_floor() and not walker.is_dead,
		"The Germ walks across it (x %.0f)" % walker.global_position.x)
	for id in [&"joep", &"jay", &"nikki"]:  # the others follow him over
		var m = band.member_by_id(id)
		m.global_position = Vector2(STEP + 27.5 * T + [&"joep", &"jay", &"nikki"].find(id) * 12, GY)
		m.velocity = Vector2.ZERO
	await _frames(40)

	# Beth's room is under the cracked floor: the Germ stomps through.
	var crack = floor2.get_node("CrackedFloor")
	germ = await _use(&"germ", Vector2(STEP + 30 * T + 12, GY), 1.0)
	germ.stamina.refill()
	await _tap("action_b")
	await _frames(20)
	_check(crack.is_broken, "the Germ's Four on the Floor caves in the cracked floor (K)")
	# The high shelf: Joep's double jump for the beer.
	joep = await _use(&"joep", Vector2(STEP + 35.5 * T, GY), 1.0)
	await _double_jump_up(joep, 7 * T, STEP + 37.5 * T)
	_check(floor2.get_node("ShelfBeer").collected, "Joep double-jumps up to the shelf (a beer)")
	joep.inventory.clear()                  # drunk: Joep has only 2 slots (the key, the Monster)
	var hatch = floor2.get_node("ToBeth")
	joep = await _use(&"joep", hatch.global_position + Vector2(0, -2), 1.0)
	await _frames(10)
	hatch.interact(joep, level)
	await _idle()
	var beth_room = rooms.get_node("BethRoom")
	_check(level.room_of_member(joep) == beth_room, "down the hole: Beth's hidden merch room")
	var beth = beth_room.get_node("Beth")
	await _frames(120)
	_check(beth._count > 312 and beth.said.contains("..."), "Beth's counting t-shirts")
	joep = await _use(&"joep", beth.global_position + Vector2(-24, 0), 1.0)
	beth.interact(joep, level)
	_check(joep.inventory.has(&"storage_key"), "Beth gives Joep the key to unit 13")
	# Optional: the Monster up on the shelf.
	joep = await _use(&"joep", Vector2(STEP * 2 + 15 * T, 240), 1.0)
	await _frames(10)
	Input.action_press("move_right")
	Input.action_press("jump")
	await _frames(24)
	Input.action_release("jump")
	await _frames(20)
	Input.action_release("move_right")
	await _frames(20)
	_check(joep.inventory.has(&"monster_can"), "a Monster on Beth's shelf (for Geordie)")
	var back = beth_room.get_node("FromHatch")
	joep = await _use(&"joep", back.global_position, 1.0)
	back.interact(joep, level)
	await _idle()
	_check(level.room_of_member(joep) == floor2, "back up out of the hole")

	# Back over the broken floor (Nikki again, facing the other way), to unit 13.
	nikki = await _use(&"nikki", Vector2(STEP + 27 * T + 11, GY), -1.0)
	nikki.stamina.refill()
	await _bridge()
	walker = await _use(&"germ", Vector2(STEP + 28 * T, GY), -1.0)
	Input.action_press("move_left")
	await _walk_until(walker, func(): return walker.global_position.x < STEP + 22 * T + 24)
	await _hold("jump", 10)
	await _walk_until(walker, func(): return walker.global_position.x < STEP + 20 * T and walker.is_on_floor())
	Input.action_release("move_left")
	_check(walker.global_position.x < STEP + 21 * T and not walker.is_dead, "and back across on a new bridge (x %.0f)" % walker.global_position.x)
	for id in [&"joep", &"jay", &"nikki"]:
		var m = band.member_by_id(id)
		m.global_position = Vector2(STEP + 15 * T + [&"joep", &"jay", &"nikki"].find(id) * 14, GY)
		m.velocity = Vector2.ZERO
	await _frames(40)
	await _gather(unit_door.global_position)
	unit_door.interact(band.member_by_id(&"joep"), level)
	await _idle()
	var unit = rooms.get_node("Unit")
	_check(not unit_door.locked and level.members_in(unit).size() == 4, "Beth's key opens unit 13: all four in")

	# Unit 13: everyone digs out their own.
	var cases := {}
	for c in unit.get_children():
		if String(c.name).begins_with("Case_"):
			cases[StringName(String(c.name).trim_prefix("Case_"))] = c
	_check(cases.size() == 4 and not cases.has(&"geoff"), "four cases in unit 13 (Geoff has his mic with him)")
	jay = await _use(&"jay", cases[&"joep"].global_position + Vector2(0, -2), 1.0)
	await _frames(5)
	_check(not jay.inventory.has(&"keys_case") and not cases[&"joep"].collected, "Jay can't take Joep's keyboard")
	jay.global_position = Vector2(STEP * 3 + 4 * T, GY)
	joep = await _use(&"joep", Vector2(STEP * 3 + 5.5 * T, GY), 1.0)
	await _double_jump_up(joep, 7 * T, STEP * 3 + 7 * T + 12)
	_check(joep.inventory.has(&"keys_case"), "Joep double-jumps to his keys on the top shelf")
	var ucrack = unit.get_node("CrackedFloor")
	germ = await _use(&"germ", Vector2(STEP * 3 + 10 * T + 12, GY), 1.0)
	germ.stamina.refill()
	await _tap("action_b")
	await _frames(20)
	_check(ucrack.is_broken, "the Germ stomps through to his drums")
	germ = await _use(&"germ", cases[&"germ"].global_position + Vector2(0, -2), 1.0)
	await _frames(5)
	_check(germ.inventory.has(&"drum_case"), "...and takes them")
	var cage = unit.get_node("Cage")
	nikki = await _use(&"nikki", Vector2(STEP * 3 + 13 * T + 12, GY), 1.0)
	nikki.stamina.refill()
	await _frames(40)
	await _tap("action_a")
	await _frames(5)
	_check(not cage.solid, "Nikki pokes the cage's release pin")
	nikki = await _use(&"nikki", cases[&"nikki"].global_position, 1.0)
	await _frames(5)
	_check(nikki.inventory.has(&"guitar_case"), "...and takes her guitar")
	var thick = unit.get_node("ThickWall")
	jay = await _use(&"jay", thick.global_position + Vector2(-30, 0), 1.0)
	jay.stamina.refill()
	await _tap("action_a")
	await _frames(20)
	_check(not thick.is_broken, "a plain slap only cracks the thick wall")
	nikki.global_position = Vector2(STEP * 3 + 3 * T, GY)   # out of the way: the boost goes to the nearest
	joep = await _use(&"joep", thick.global_position + Vector2(-56, 0), 1.0)
	await _tap("action_b")
	await _frames(5)
	_check(jay.boosted_left > 0.0, "Joep boosts Jay (K)")
	jay = await _use(&"jay", thick.global_position + Vector2(-30, 0), 1.0)
	await _frames(30)
	await _tap("action_a")
	await _frames(20)
	_check(thick.is_broken, "Jay's boosted slap breaks the thick wall")
	jay = await _use(&"jay", cases[&"jay"].global_position, 1.0)
	await _frames(5)
	var all_have := true
	for id in cases:
		all_have = all_have and band.member_by_id(id).inventory.has(story.instrument_id(id))
	_check(all_have, "everyone has their own instrument")

	# Down to the van.
	for d in ["Unit/FromCorridor", "Floor2/FromLift"]:
		var door = rooms.get_node(d)
		await _gather(door.global_position)
		door.interact(band.active, level)
		await _idle()
	_check(level.members_in(dock).size() == 4, "back down in the yard with the instruments")
	geordie.interact(band.member_by_id(&"germ"), level)
	_check(geordie.said.contains("unit 13"), "Geordie: nothing in yet")
	var van = dock.get_node("VanDock")
	for id in cases:
		var m = await _use(id, van.global_position + Vector2(van.doors_x + 8, 0), -1.0)
		await _frames(4)
	_check(story.loaded_count() == 4 and story.all_loaded() and game.get_flag(&"loaded_nikki"), "the four instruments go into the back of the van")
	_check(map_objective().contains("4/4"), "objective: %s" % map_objective())
	band.member_by_id(&"jay").global_position = Vector2(500, 264)
	await _frames(10)
	var coins: int = game.coins
	joep = await _use(&"joep", geordie.global_position + Vector2(-20, 0), 1.0)
	geordie.interact(joep, level)
	_check(game.coins == coins + 25 and not joep.inventory.has(&"monster_can"), "Geordie loves the Monster (+25)")
	var target := [""]
	router.transition_started.connect(func(path): target[0] = path, CONNECT_ONE_SHOT)
	geordie.interact(joep, level)
	await _frames(3)
	_check(target[0] == "" and not game.get_flag(&"van_loaded"), "not without everyone")
	await _gather(geordie.global_position)
	geordie.interact(band.active, level)
	await _seconds(1.8)
	_check(game.get_flag(&"van_loaded") and game.get_flag(&"storage_unlocked") and game.get_flag(&"quest_geoff", "") == ""
		and target[0] == "res://scenes/world/world_map.tscn", "all together: Everybody in the van! (out to the van on the map)")
	await _frames(60)
	for n in root.get_children():
		if n.name != "Game" and n.name != "SceneRouter" and n.name != "Audio" and n.scene_file_path != "":
			n.queue_free()
	router.is_transitioning = false
	level.queue_free()
	await _frames(5)


func _test_off_to_get_geoff() -> void:
	# (The router already opened a map above, which took the flag: as if arriving again.)
	game.set_flag(&"by_the_van")
	router.pending_spawn = &"StorageGate"
	map = await _load_map()
	var van = null
	for v in map.vehicles():
		if v.kind == 1:
			van = v
	_check(map.vehicle == null and map.party.size() == 4 and absf(map.leader.global_position.x - van.global_position.x) < 80.0
		and map.hud._objective.text.contains("in the van"), "out on the street beside the van: get in (%s)" % map.hud._objective.text)
	map.board(van)
	_check(map.vehicle == van and game.get_flag(&"quest_geoff", "") == "searching" and map.hud._objective.text.contains("International"),
		"everybody in: chapter B, off to get Geoff (%s)" % map.hud._objective.text)
	map.queue_free()
	await _frames(3)
	var again = load("res://scenes/levels/storage.tscn").instantiate()
	root.add_child(again)
	await _frames(8)
	var dock = again.get_node("Rooms/Dock")
	_check(not dock.get_node("VanDock").visible and dock.get_node("GarageSign").visible,
		"the storage afterwards: the van's gone, the garage is coming")
	again.queue_free()
	await _frames(3)


## Beth's key is lost with the level (restart level, or out and back in) but
## her flag stays: she hands over the spare, or unit 13 could never be opened.
func _test_lost_key() -> void:
	game.set_flag(&"beth_key")              # she gave it on an earlier try
	var lv = load("res://scenes/levels/storage.tscn").instantiate()
	root.add_child(lv)
	await _frames(8)
	var joep = lv.band.member_by_id(&"joep")
	var beth = lv.get_node("Rooms/BethRoom/Beth")
	beth.interact(joep, lv)
	_check(joep.inventory.has(&"storage_key"), "the key lost on a restart: Beth hands over the spare")
	beth.interact(joep, lv)
	_check(joep.inventory.count(&"storage_key") == 1, "but only one while somebody has it")
	lv.queue_free()
	await _frames(3)


func map_objective() -> String:
	return story.objective()


# --- Helpers ---------------------------------------------------------------

func _load_map():
	var m = load("res://scenes/world/world_map.tscn").instantiate()
	root.add_child(m)
	await _frames(5)
	return m


func _member(id: StringName):
	for m in map.party:
		if m.profile.id == id:
			return m
	return null


func _puzzle():
	for n in map.get_children():
		if n.get_script() and n.get_script().get_global_name() == &"HackPuzzle":
			return n
	return null


func _place_leader(x: float) -> void:
	for a in ACTIONS:
		Input.action_release(a)
	map.place_band(x, 1.0)
	await _frames(25)


func _finish_talk() -> void:
	var n := 0
	while map.dialogue.is_open and n < 30:
		await _tap("interact")
		await _frames(2)
		n += 1
	await _frames(25)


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


## Everyone in the active member's room stands at `pos` (a door).
func _gather(pos: Vector2) -> void:
	for a in ACTIONS:
		Input.action_release(a)
	await _idle()
	var room = level.room_of_member(band.active)
	var i := 0
	for m in band.members:
		if level.room_of_member(m) == room:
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


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame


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


func _hold(action: String, n: int) -> void:
	Input.action_press(action)
	await _frames(n)
	Input.action_release(action)


## Joep straight up to a shelf whose top is at `top` (y): the first jump
## held to its apex, then the double jump, then drift right to `x`.
func _double_jump_up(m, top: float, x: float) -> void:
	Input.action_press("jump")
	for i in 40:
		await physics_frame
		if i > 3 and m.velocity.y >= -20.0:
			break
	Input.action_release("jump")
	await physics_frame
	Input.action_press("jump")
	var drifting := false
	for i in 90:
		await physics_frame
		if not drifting and m.global_position.y < top - 4.0:
			Input.action_press("move_right")
			drifting = true
		if drifting and m.is_on_floor():
			break
	Input.action_release("jump")
	if m.is_on_floor() and m.global_position.y < top + 2.0:   # up: walk on along the shelf
		Input.action_press("move_right")
		for i in 60:
			await physics_frame
			if m.global_position.x >= x:
				break
	Input.action_release("move_right")
	await _frames(10)


## Nikki's K (a one-frame tap can fall between two physics steps: try again).
func _bridge() -> void:
	var before := get_nodes_in_group(&"note_bridge").size()
	for i in 3:
		await _tap("action_b")
		await physics_frame
		if get_nodes_in_group(&"note_bridge").size() > before:
			return


## Keep walking (the direction already held) until `done` or 4 s.
func _walk_until(m, done: Callable) -> void:
	for i in 240:
		if done.call() or m.is_dead:
			break
		await physics_frame


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _seconds(s: float) -> void:
	var t := Time.get_ticks_msec() + s * 1000.0
	while Time.get_ticks_msec() < t:
		await process_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failures += 1
