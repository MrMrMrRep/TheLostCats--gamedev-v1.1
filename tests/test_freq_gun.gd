extends SceneTree
## Headless checks for the frequency gun (ItemData.gun, GunHand, FreqShot):
## it lies by the broken-down van on the Static map, walking over it picks it
## up (into the holster), R draws it and puts it back, drawn the attack button
## fires (held: again and again), 8 ways with the arrows, a shot knocks out a
## rat in the practice hall, the gun comes along into the next scene (and is
## gone from the van then), dropping it gives it up.
## Run: godot --headless --path . --script res://tests/test_freq_gun.gd
## Game classes stay untyped (see test_level.gd).

const EXPECTED_CHECKS := 16
const MAP := "res://scenes/world/static_map.tscn"
const HALL := "res://scenes/levels/abilities_test.tscn"
const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "jump", "action_a", "action_b", "use_item", "drop_item"]
const GY := 288.0
const T := 24.0

var failures := 0
var checks := 0
var game


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	game.set_flag(&"static_map_arrived", true)
	game.set_flag(&"gun_holder", &"")
	await _test_pick_up()
	await _test_rat_and_carry()
	await _test_gone_from_the_van_and_drop()
	_release_all()
	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func _test_pick_up() -> void:
	var map = await _load(MAP)
	var van = map.get_node("Rooms/Road/Van")
	var pickup = map.get_node("Rooms/Road/FreqGun")
	_check(pickup.item.gun and pickup.visible and absf(pickup.global_position.x - van.global_position.x) < 200.0,
		"the frequency gun lies by the broken-down van (%.0f px)" % (pickup.global_position.x - van.global_position.x))
	var m = map.band.active
	m.inventory.clear()
	m.global_position = pickup.global_position + Vector2(-2, 0)
	m.velocity = Vector2.ZERO
	await _frames(4)
	_check(m.inventory.has(&"freq_gun") and pickup.collected and m.gun_hand != null and not m.gun_hand.drawn,
		"walk over it: picked up, in the holster")
	_check(game.get_flag(&"gun_holder") == m.profile.id, "the game remembers who carries it (%s)" % game.get_flag(&"gun_holder"))
	_check(not m.gun_hand.drawn and m.gun_hand._gun_transform().origin.y < -8.0, "holstered: on the hip")
	m.inventory.selected = m.inventory.index_of(&"freq_gun")
	m.facing = 1.0
	await _tap("action_a")
	_check(_shots(map).is_empty(), "holstered, the attack button doesn't fire it")
	await _tap("use_item")
	_check(m.gun_hand.drawn and m.gun_hand._gun_transform().origin.x * m.facing > 0.0, "R: drawn, in the fist in front of them")
	await _frames(10)
	await _tap("action_a")
	var shots := _shots(map)
	_check(shots.size() == 1 and shots[0].dir == Vector2.RIGHT, "drawn, A fires one shot ahead")
	await _frames(60)
	_check(_shots(map).is_empty(), "the shot flies and is gone (range or a wall)")

	# 8 ways: the arrows aim
	var ways := {
		"": Vector2.RIGHT, "move_up": Vector2.UP, "move_down": Vector2.DOWN, "move_left": Vector2.LEFT,
		"move_right": Vector2.RIGHT, "move_right+move_up": Vector2(1, -1).normalized(),
		"move_right+move_down": Vector2(1, 1).normalized(), "move_left+move_up": Vector2(-1, -1).normalized(),
		"move_left+move_down": Vector2(-1, 1).normalized()}
	var wrong := []
	for keys: String in ways:
		m.global_position = pickup.global_position + Vector2(0, -60)   # in the air: no crouching
		m.velocity = Vector2.ZERO
		m.facing = 1.0
		for k in keys.split("+", false):
			Input.action_press(k)
		await _frames(2)
		Input.action_press("action_a")
		await _frames(1)
		Input.action_release("action_a")
		var shot = _shots(map).back() if not _shots(map).is_empty() else null
		if shot == null or not shot.dir.is_equal_approx(ways[keys]):
			wrong.append("%s -> %s" % [keys, shot.dir if shot else "nothing"])
		_release_all()
		await _frames(20)
	_check(wrong.is_empty(), "8 ways: ahead, up, down, left, right and the diagonals %s" % [wrong])

	# held: it keeps firing
	await _frames(60)
	m.global_position = pickup.global_position
	m.velocity = Vector2.ZERO
	var fired := [0]
	var count := func(n: Node) -> void:
		if n.get_script() and n.get_script().get_global_name() == &"FreqShot":
			fired[0] += 1
	map.child_entered_tree.connect(count)
	Input.action_press("action_a")
	await _frames(45)
	Input.action_release("action_a")
	map.child_entered_tree.disconnect(count)
	_check(fired[0] >= 3, "hold A: it keeps firing (%d shots in 0.75 s)" % fired[0])
	await _frames(60)
	await _tap("use_item")
	await _frames(20)
	await _tap("action_a")
	_check(not m.gun_hand.drawn and _shots(map).is_empty(), "R again: back in the holster; A is their own attack again")
	map.queue_free()
	await _frames(3)


func _test_rat_and_carry() -> void:
	var level = await _load(HALL)
	var joep = level.band.member_by_id(game.get_flag(&"gun_holder"))
	_check(joep != null and joep.inventory.has(&"freq_gun") and joep.gun_hand != null,
		"into the next scene: the one who carried it still has it")
	level.band.switch_to(level.band.members.find(joep), true)
	var rat = level.get_node("Rooms/Hall/PenRat")
	rat.reset_state()
	rat.global_position = Vector2(23 * T, GY)
	rat.stun(3.0)
	joep.global_position = Vector2(23 * T - 72, GY)
	joep.velocity = Vector2.ZERO
	joep.facing = 1.0
	joep.inventory.selected = joep.inventory.index_of(&"freq_gun")
	await _frames(3)
	joep.gun_hand.set_drawn(true, true)
	await _frames(10)
	await _tap("action_a")
	await _frames(30)
	_check(not rat.alive, "a shot knocks the rat out from 3 tiles")
	level.queue_free()
	await _frames(3)


func _test_gone_from_the_van_and_drop() -> void:
	var map = await _load(MAP)
	var pickup = map.get_node("Rooms/Road/FreqGun")
	var holder = map.band.member_by_id(game.get_flag(&"gun_holder"))
	_check(not pickup.visible and holder != null and holder.inventory.has(&"freq_gun"),
		"back on the map: it's not by the van any more, the holder has it")
	map.band.switch_to(map.band.members.find(holder), true)
	for o in map.band.members:              # the others out of the way (a follower picks up what's dropped)
		if o != holder:
			o.global_position = holder.global_position + Vector2(-400, 0)
	await _frames(3)
	holder.inventory.selected = holder.inventory.index_of(&"freq_gun")
	await _tap("drop_item")
	await _frames(3)
	var dropped: Array = map.find_children("*", "Area2D", true, false).filter(
		func(p): return p != pickup and p.get(&"item") != null and p.item.gun)
	_check(holder.gun_hand == null and game.get_flag(&"gun_holder") == &"" and dropped.size() == 1,
		"V drops it: no holster, nobody carries it, it lies on the road")
	_check(load("res://resources/items/freq_gun.tres").icon != null, "the gun has its SpriteCook art")
	map.queue_free()
	await _frames(3)


func _shots(scene: Node) -> Array:
	return scene.get_children().filter(func(n): return n.get_script() and n.get_script().get_global_name() == &"FreqShot")


func _load(path: String):
	var l = load(path).instantiate()
	root.add_child(l)
	await _frames(5)
	return l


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
