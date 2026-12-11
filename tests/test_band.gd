extends SceneTree
## Headless checks for the M4 band: switching, input isolation, camera blend,
## gather (arrive, wall, ledge). Exits 1 on failure.
## Game classes stay untyped here: naming Band at compile time would compile
## band.gd before the autoloads (Game) exist in --script mode.
## Run: Summer --headless --path . --script res://tests/test_band.gd

const ACTIONS := ["move_left", "move_right", "move_down", "jump", "switch_next", "switch_prev", "gather",
	"select_1", "select_2", "select_3", "select_4", "select_5"]

const J := 3                         # Joep's index: the band is Geoff, Nikki, Jay, Joep, the Germ (keys 1-5)

var failures := 0
var checks := 0
const EXPECTED_CHECKS := 24          # a crashed check must not look like a pass


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var room := _load_room("res://scenes/dev/baseline.tscn")
	await _frames(10)
	var band = room.get_node("Band")
	await _test_switching(band)
	await _test_input_isolation(band)
	await _test_speeds(band)
	await _test_camera_blend(band)
	await _test_gather_arrive(band)
	await _test_gather_wall(band)
	room.queue_free()

	room = _load_room("res://scenes/dev/movement_test.tscn")
	await _frames(10)
	await _test_gather_ledge(room.get_node("Band"))
	room.queue_free()

	room = _load_room("res://scenes/levels/abilities_test.tscn")
	await _frames(10)
	await _test_gather_deadly_pit(room)

	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func _test_switching(band) -> void:
	_check(band.members.size() == 5, "5 band members")
	var names: Array = band.members.map(func(m): return m.profile.display_name)
	_check(names == ["Geoff", "Nikki", "Jay", "Joep", "The Germ"], "order Geoff, Nikki, Jay, Joep, The Germ (keys 1-5)")
	_check(band.active_index == J and band.active.is_active, "Joep starts active")
	var hp: Array = band.members.map(func(m): return m.health.max_hp)
	_check(hp == [2, 3, 4, 2, 5], "HP = Power: Geoff 2, Nikki 3, Jay 4, Joep 2, the Germ 5 %s" % [hp])
	await _tap("select_3")
	_check(band.active_index == 2 and root.get_node("Game").active_member == 2, "key 3 selects Jay (Game.active_member synced)")
	_check(band.members.filter(func(m): return m.is_active).size() == 1, "exactly one member is active")
	await _tap("select_5")
	await _tap("switch_next")
	_check(band.active_index == 0, "Tab after the 5th wraps to the 1st")
	await _tap("switch_prev")
	_check(band.active_index == 4, "Q before the 1st wraps to the 5th")
	await _tap("select_4")


func _test_input_isolation(band) -> void:
	var before: Array = band.members.map(func(m): return m.position.x)
	Input.action_press("move_right")
	await _frames(20)
	Input.action_release("move_right")
	await _frames(10)
	var moved: Array = band.members.map(func(m): return m.position.x - before[band.members.find(m)])
	_check(moved[J] > 40.0, "active Joep moved (%.0f px)" % moved[J])
	var rest: Array = moved.duplicate()
	rest.remove_at(J)
	_check(rest.all(func(d): return absf(d) < 0.5), "inactive members stayed put")
	# Switching mid-run: the previous member stops by itself.
	Input.action_press("move_right")
	await _frames(10)
	await _tap("select_2")
	await _frames(10)
	Input.action_release("move_right")
	_check(absf(band.members[J].velocity.x) < 1.0, "Joep stops after switching away mid-run")
	await _tap("select_4")


func _test_speeds(band) -> void:
	var dist := {}
	for i in [2, 3]:                         # Jay (5.9 t/s) vs Joep (7.9 t/s)
		await _tap("select_%d" % (i + 1))
		var m = band.active
		m.global_position = Vector2(60, 144)
		m.velocity = Vector2.ZERO
		await _frames(5)
		var x0: float = m.global_position.x
		Input.action_press("move_right")
		await _frames(20)
		Input.action_release("move_right")
		dist[i] = m.global_position.x - x0
		await _frames(10)
	_check(dist[3] > dist[2] * 1.2, "Joep outruns Jay (%.0f vs %.0f px in 1/3 s)" % [dist[3], dist[2]])
	await _tap("select_4")


func _test_camera_blend(band) -> void:
	var cam = band.camera
	band.members[J].global_position = Vector2(60, 144)
	band.members[4].global_position = Vector2(300, 144)
	await _frames(20)
	await _tap("select_5")
	var target: Vector2 = band.members[4].global_position + band.camera.target_offset
	_check(cam.global_position.distance_to(target) > 20.0, "camera blends (not a cut) after switching")
	await _frames(20)
	_check(cam.global_position.distance_to(target) < 1.0, "camera reaches the new member within 0.25 s")
	await _tap("select_4")


func _test_gather_arrive(band) -> void:
	_spread(band, 40.0)
	band.members[J].global_position = Vector2(300, 144)
	await _frames(5)
	Input.action_press("gather")
	await _frames(180)
	var xs: Array = _others(band).map(func(m): return m.global_position.x)
	var near: bool = xs.all(func(x): return x > 300.0 - 14.0 * 4 - 8.0 and x <= 300.0)
	_check(near, "hold G: everyone comes to Joep %s" % [xs.map(func(x): return int(x))])
	var sorted_xs := xs.duplicate()
	sorted_xs.sort()
	var spaced := true
	for i in sorted_xs.size() - 1:
		spaced = spaced and sorted_xs[i + 1] - sorted_xs[i] > 8.0
	_check(spaced, "gather: they line up in a row instead of stacking")
	Input.action_release("gather")
	await _frames(2)
	_check(band.members.all(func(m): return not band.is_gathering(m) and m.ai_dir == 0.0), "release G: everyone stops")
	# Let go halfway: they stop where they are.
	_spread(band, 40.0)
	band.members[J].global_position = Vector2(320, 144)
	await _frames(5)
	Input.action_press("gather")
	await _frames(25)
	Input.action_release("gather")
	await _frames(8)
	var mid: Array = _others(band).map(func(m): return m.global_position.x)
	await _frames(30)
	var later: Array = _others(band).map(func(m): return m.global_position.x)
	_check(mid == later and mid.any(func(x): return x < 250.0), "release G halfway: they stop where they are")


func _test_gather_wall(band) -> void:
	# 1-tile step at x 336..360: everyone hops it.
	_spread(band, 40.0)
	band.members[J].global_position = Vector2(420, 144)
	await _frames(5)
	Input.action_press("gather")
	await _frames(300)
	Input.action_release("gather")
	var xs: Array = _others(band).map(func(m): return m.global_position.x)
	_check(xs.all(func(x): return x > 360.0), "gather: everyone hops the 1-tile step %s" % [xs.map(func(x): return int(x))])
	# 2-tile block at x 480..528: Geoff, Nikki and the Germ (2.5+ tiles) get
	# over; Jay (2.15, a 0.75x jump) waits in front of it.
	for i in band.members.size():
		band.members[i].global_position = Vector2(600 if i == J else 380 + i * 18, 144)
		band.members[i].velocity = Vector2.ZERO
	await _frames(5)
	Input.action_press("gather")
	await _frames(300)
	var jay = band.members[2]
	var over: Array = _others(band).filter(func(m): return m != jay).map(func(m): return m.global_position.x)
	_check(over.all(func(x): return x > 528.0), "gather: Geoff, Nikki and the Germ jump the 2-tile block %s" % [over.map(func(x): return int(x))])
	_check(jay.global_position.x < 480.0 and jay.ai_dir == 0.0, "gather: Jay waits in front of it instead of running into it")
	Input.action_release("gather")
	await _frames(2)


func _test_gather_ledge(band) -> void:
	# Movement test room: a 1-tile gap with floor 1 tile down at x 672..696.
	for i in band.members.size():
		band.members[i].global_position = Vector2(800 if i == J else 590 + i * 10, 288)
	await _frames(5)
	Input.action_press("gather")
	await _frames(240)
	Input.action_release("gather")
	var ms: Array = _others(band)
	_check(ms.all(func(m): return m.global_position.x > 696.0 and not m.is_dead),
		"gather: they cross the shallow trench %s" % [ms.map(func(m): return int(m.global_position.x))])


func _test_gather_deadly_pit(room) -> void:
	# The practice hall: Nikki's 6-tile pit (cols 124-129, x 2976..3120) with
	# no floor; the leader across it, the others on the near side.
	var band = room.get_node("Band")
	var deaths := [0]
	room.member_died.connect(func(_m, _c): deaths[0] += 1)
	for i in band.members.size():
		band.members[i].global_position = Vector2(3170 if i == J else 2860 + i * 12, 288)
		band.members[i].velocity = Vector2.ZERO
	await _frames(5)
	Input.action_press("gather")
	await _frames(200)
	Input.action_release("gather")
	var ms: Array = _others(band)
	_check(ms.all(func(m): return m.global_position.x < 2976.0), "gather: they wait at the edge of a deadly pit")
	_check(deaths[0] == 0, "gather: nobody jumps to their death")


# --- Helpers ---------------------------------------------------------------

func _load_room(path: String) -> Node:
	var room: Node = load(path).instantiate()
	root.add_child(room)
	return room


## Everyone but Joep (the leader in these checks).
func _others(band) -> Array:
	return band.members.filter(func(m): return m != band.members[J])


func _spread(band, x0: float) -> void:
	for i in band.members.size():
		band.members[i].global_position = Vector2(x0 + i * 18, 144)
		band.members[i].velocity = Vector2.ZERO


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
