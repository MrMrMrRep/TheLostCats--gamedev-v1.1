extends SceneTree
## Headless checks for Joep's Signal Rewire (scripts/minigames/signal_rewire/,
## resources/minigames/rewire_puzzles/): every board in the level has exactly
## one solution and they get harder; the rules (straight to the next node,
## none -> one -> two -> none, no crossing, wire length caps, one network);
## undo / redo / restart / hint; and the modal itself: it pauses the game,
## takes mouse drags, two clicks, keys and gamepad buttons, says
## hack_completed(true) when solved and hack_completed(false) on Back.
## Run: godot --headless --path . --script res://tests/test_signal_rewire.gd
## Game classes stay untyped (see test_level.gd).

const EXPECTED_CHECKS := 29
const DIR := "res://resources/minigames/rewire_puzzles/"
const ORDER := ["r1_split_frequency", "r2_carrier_lock", "r3_echo_sync", "r4_phase_gauntlet", "finale_master_sync"]

var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_boards()
	_test_rules()
	await _test_modal()
	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func _grid(p):
	return load("res://scripts/minigames/signal_rewire/rewire_grid.gd").new(p)


func _rows(rows: Array, tag := "simple"):
	return load("res://scripts/minigames/signal_rewire/rewire_puzzle.gd").from_rows(PackedStringArray(rows), tag)


func _test_boards() -> void:
	var counts := []
	var unique := true
	for f: String in ORDER:
		var p = load(DIR + f + ".tres")
		_check(p != null and p.nodes.size() > 0, "%s loads (%d nodes)" % [f, p.nodes.size() if p else 0])
		var n: int = _grid(p).count_solutions(3) if p else 0
		unique = unique and n == 1
		counts.append(p.nodes.size() if p else 0)
	_check(unique, "every board has exactly one solution")
	var rising := true
	for i in range(1, counts.size()):
		rising = rising and counts[i] >= counts[i - 1]
	_check(rising, "the boards get bigger through the level %s" % str(counts))
	var r1 = load(DIR + "r1_split_frequency.tres")
	var fin = load(DIR + "finale_master_sync.tres")
	_check(r1.grid_width == 3 and r1.grid_height == 3, "R1's optional hack is a 3x3")
	_check(fin.grid_width <= 5 and fin.max_wire_length > 0 and fin.require_single_network and not fin.allow_diagonal,
		"the finale: 5x5 at most, one network plus a wire-length cap")


func _test_rules() -> void:
	var R = load("res://scripts/minigames/signal_rewire/rewire_grid.gd").Result
	# "21." / ".12" / "2.2": nodes 0:(0,0) 1:(1,0) 2:(1,1) 3:(2,1) 4:(0,2) 5:(2,2)
	var g = _grid(_rows(["21.", ".12", "2.2"]))
	_check(g.toggle(0, 2) == R.NOT_IN_LINE and g.toggle(0, 3) == R.NOT_IN_LINE, "no diagonals, only to the next node in line")
	_check(g.toggle(0, 1) == R.OK and g.wires_at(0) == 1 and g.toggle(0, 1) == R.OK and g.wires_at(0) == 2
		and g.toggle(0, 1) == R.OK and g.wires_at(0) == 0, "a wire cycles none, one, two, none")
	g.toggle(0, 1)
	g.undo()
	var undone: bool = g.wires_at(0) == 0
	g.redo()
	_check(undone and g.wires_at(0) == 1, "undo and redo")
	g.restart()
	var cleared: bool = g.wires_at(0) == 0
	g.undo()
	_check(cleared and g.wires_at(0) == 1, "restart clears the board (and undo brings it back)")
	# Crossing: a plus shape; across and down through the middle can't both go in.
	var plus = _grid(_rows([".1.", "1.1", ".1."]))
	var across: int = plus.link_between(plus.node_at(Vector2i(0, 1)), plus.node_at(Vector2i(2, 1)))
	var down: int = plus.link_between(plus.node_at(Vector2i(1, 0)), plus.node_at(Vector2i(1, 2)))
	plus.toggle(plus.links[across].x, plus.links[across].y)
	_check(plus.toggle(plus.links[down].x, plus.links[down].y) == R.CROSSES, "wires can't cross")
	# Length cap: two nodes three steps apart.
	var far = _rows(["1..1"])
	far.max_wire_length = 2
	var fg = _grid(far)
	_check(fg.toggle(0, 1) == R.TOO_LONG, "a capped board refuses a wire that's too long")
	# One network: two separate pairs meet their numbers but aren't solved.
	var pairs = _grid(_rows(["11", "..", "11"]))
	pairs.toggle(pairs.node_at(Vector2i(0, 0)), pairs.node_at(Vector2i(1, 0)))
	pairs.toggle(pairs.node_at(Vector2i(0, 2)), pairs.node_at(Vector2i(1, 2)))
	_check(pairs.nodes_left() == 0 and pairs.networks() == 2 and not pairs.is_solved(), "numbers met in two networks: not solved")
	var h = _grid(load(DIR + "r3_echo_sync.tres"))
	for i in 60:
		if h.is_solved() or h.hint() < 0:
			break
	_check(h.is_solved(), "hints wire up a whole board")


func _test_modal() -> void:
	var M = load("res://scripts/minigames/signal_rewire/signal_rewire_minigame.gd")
	var pad = root.get_node_or_null("TouchPad")
	var m = M.open(root, _rows(["21.", ".12", "2.2"]))
	await _frames(2)
	_check(paused and m.grid != null, "the minigame pauses the game")
	_check(pad == null or pad.suspended, "the touch pad steps aside while it's open")
	# Mouse: drag node 0 -> node 1.
	_mouse(m, m.node_pos(0), true)
	_motion(m, m.node_pos(1))
	_mouse(m, m.node_pos(1), false)
	_check(m.grid.wires_at(0) == 1, "a mouse drag between nodes lays a wire")
	# Two clicks: node 0, then node 4 (straight down).
	_mouse(m, m.node_pos(0), true)
	_mouse(m, m.node_pos(0), false)
	_mouse(m, m.node_pos(4), true)
	_mouse(m, m.node_pos(4), false)
	_check(m.grid.wires_at(4) == 1, "two clicks lay a wire")
	# A refused wire flashes and changes nothing.
	_mouse(m, m.node_pos(0), true)
	_mouse(m, m.node_pos(2), false)
	_check(m.grid.wires_at(2) == 0 and m._err > 0.0, "a diagonal is refused with an error flash")
	# Keys: cursor on node 2, pick, right -> node 3.
	m.cursor = 2
	_key(m, KEY_SPACE)
	_key(m, KEY_RIGHT)
	_check(m.grid.wires_at(3) == 1 and m.cursor == 3, "keys: pick a node, an arrow wires it that way")
	_key(m, KEY_ESCAPE)                     # drop the pick
	_key(m, KEY_Z)
	_check(m.grid.wires_at(3) == 0 and not m.done, "Z undoes, Esc first only drops the pick")
	# Gamepad: A picks, d-pad down wires, X undoes, Y hints.
	m.cursor = 3
	_joy(m, JOY_BUTTON_A)
	_joy(m, JOY_BUTTON_DPAD_DOWN)
	var padded: bool = m.grid.wires_at(5) == 1
	_joy(m, JOY_BUTTON_X)
	_check(padded and m.grid.wires_at(5) == 0, "gamepad: A picks, the d-pad wires, X undoes")
	var got := [null]
	m.hack_completed.connect(func(ok): got[0] = ok)
	for i in 20:
		if m.solved_at >= 0.0:
			break
		_joy(m, JOY_BUTTON_Y)
	_check(m.solved_at >= 0.0 and got[0] == null, "Y hints until it's solved (and it holds the glow a moment)")
	await _seconds(1.7)
	_check(got[0] == true and not paused and not is_instance_valid(m), "solved: hack_completed(true), closed, the game runs on")
	_check(pad == null or not pad.suspended, "the touch pad is back")
	var m2 = M.open(root, load(DIR + "r1_split_frequency.tres"))
	got = [null]
	m2.hack_completed.connect(func(ok): got[0] = ok)
	await _frames(2)
	_key(m2, KEY_ESCAPE)
	await _frames(2)
	_check(got[0] == false and not paused, "Esc backs out: hack_completed(false)")


func _mouse(m, pos: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = pos
	m._on_board_input(e)


func _motion(m, pos: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	m._on_board_input(e)


func _key(m, code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	m._unhandled_input(e)


func _joy(m, button: JoyButton) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	m._unhandled_input(e)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s, true).timeout


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("  ok   " + label)
	else:
		print("  FAIL " + label)
		failures += 1
