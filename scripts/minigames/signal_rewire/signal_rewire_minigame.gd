class_name SignalRewireMinigame
extends CanvasLayer
## Joep's Signal Rewire: a modal wiring puzzle over the game (it pauses the
## tree). One RewirePuzzle; the rules are RewireGrid's: every node's number
## exactly, straight wires across or down to the next node, no crossing, one
## network. Solved: `hack_completed(true)` and it closes; Back: `hack_completed(false)`.
## Dark circuit board, neon cyan wires, nodes grey -> green (right) -> red
## (too many), the wire being dragged hot white, CRT scan lines on top.
##
## Mouse / touch: drag from a node towards another (or click one, then the
## other) to add a wire: none -> one -> two -> none. Click a wire to cycle it.
## Keyboard: arrows move the cursor, Space / E / Enter picks a node and an
## arrow then wires it that way; Z undo, Y redo, H hint, R restart, Esc back.
## Gamepad: stick / d-pad, A pick, B back, X undo, Y hint, Back restart, RB redo.
## Open with SignalRewireMinigame.open(parent, puzzle).

signal hack_completed(success: bool)

const SCENE := "res://scenes/minigames/signal_rewire/signal_rewire_minigame.tscn"
const BOARD := Rect2(22, 38, 292, 292)     # base-screen px
const PAD := 30.0                           # board edge to the outer nodes
const SOLVED_HOLD := 1.4                    # the locked-in glow before it closes
const DRAG_MIN := 14.0                      # a drag this long picks a direction
const LINK_PICK := 7.0                      # click this close to a wire to cycle it
const JOY_RESTART := JOY_BUTTON_BACK
const JOY_REDO := JOY_BUTTON_RIGHT_SHOULDER

const REASONS := {
	RewireGrid.Result.NOT_IN_LINE: "Straight to the next node only",
	RewireGrid.Result.CROSSES: "Wires can't cross",
	RewireGrid.Result.TOO_LONG: "Too long: this board caps wire length",
}

@export var puzzle: RewirePuzzle

var grid: RewireGrid
var cursor := 0                             # keyboard / gamepad cursor (node index)
var picked := -1                            # node picked with a key or a click
var solved_at := -1.0                       # seconds since solved (-1: not yet)
var done := false

var _board: Control
var _nodes: Array[RewireNode] = []
var _title: Label
var _tag: Label
var _status: Label
var _rules: Label
var _crt: ColorRect
var _drag_from := -1
var _drag_at := Vector2.ZERO
var _drag_start := Vector2.ZERO
var _err_from := Vector2.ZERO               # a refused wire flashes red
var _err_to := Vector2.ZERO
var _err := 0.0
var _hint_glow := 0.0
var _t := 0.0
var _was_paused := false
var _message := ""
var _message_left := 0.0
var _stick_dir := Vector2i.ZERO


## Open the minigame for `p` over `parent`'s scene (pauses the game).
static func open(parent: Node, p: RewirePuzzle) -> SignalRewireMinigame:
	var m := (load(SCENE) as PackedScene).instantiate() as SignalRewireMinigame
	m.puzzle = p
	parent.add_child(m)
	return m


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	get_tree().paused = true
	_touch_pad(true)
	if puzzle == null:
		puzzle = RewirePuzzle.from_rows(PackedStringArray(["21.", ".12", "2.2"]))
	grid = RewireGrid.new(puzzle)
	_build()
	_rebuild_nodes()
	Audio.sfx(&"hack_start", 0.0)
	_refresh()


func _exit_tree() -> void:
	if not done and is_inside_tree():
		get_tree().paused = _was_paused
	_touch_pad(false)


func _touch_pad(on: bool) -> void:
	var pad := get_node_or_null("/root/TouchPad")
	if pad and "suspended" in pad:
		pad.suspended = on


# --- Building the screen ---------------------------------------------------------

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(StaticPalette.VOID, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	_board = Control.new()
	_board.size = ScreenFit.BASE
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_on_board_input)
	add_child(_board)
	ScreenFit.pin(_board, 0.5)
	var x := 332.0
	_label("SIGNAL REWIRE", Vector2(x, 34), 14, StaticPalette.CYAN, 290)
	_title = _label("", Vector2(x, 54), 9, StaticPalette.HOT, 290)
	_tag = _label("", Vector2(x, 68), 8, StaticPalette.MAGENTA, 290)
	_rules = _label("", Vector2(x, 88), 8, StaticPalette.SCAN, 290)
	_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status = _label("", Vector2(x, 196), 9, StaticPalette.GREEN, 290)
	_label("Drag between nodes, or click one then the other.\nClick a wire to cycle it.\n" +
		"Keys: arrows, Space picks. Z undo, Y redo, H hint,\nR restart, Esc back.\n" +
		"Pad: A pick, B back, X undo, Y hint, RB redo, Back restart.",
		Vector2(x, 218), 7, Color(StaticPalette.SCAN, 0.8), 290)
	var bx := x
	for b: Array in [["HINT", hint], ["UNDO", undo], ["RESTART", restart], ["BACK", cancel]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.position = Vector2(bx, 300)
		btn.size = Vector2(64, 22)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 9)
		btn.add_theme_color_override("font_color", StaticPalette.CYAN)
		btn.add_theme_color_override("font_hover_color", StaticPalette.HOT)
		var box := StyleBoxFlat.new()
		box.bg_color = StaticPalette.NIGHT
		box.border_color = StaticPalette.CYAN_DIM
		box.set_border_width_all(1)
		btn.add_theme_stylebox_override("normal", box)
		var hover := box.duplicate() as StyleBoxFlat
		hover.bg_color = StaticPalette.CYAN_DEEP
		hover.border_color = StaticPalette.CYAN
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		btn.pressed.connect(b[1])
		btn.name = "Btn" + b[0]
		add_child(btn)
		ScreenFit.pin(btn, 0.5)
		bx += 70.0
	_crt = ColorRect.new()
	_crt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/crt_signal.gdshader")
	_crt.material = mat
	add_child(_crt)


func _label(text: String, pos: Vector2, font_size: int, color: Color, width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, font_size + 6)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	ScreenFit.pin(l, 0.5)
	return l


func _rebuild_nodes() -> void:
	for n in _nodes:
		n.queue_free()
	_nodes.clear()
	for i in grid.cells.size():
		var n := RewireNode.new()
		n.index = i
		n.need = grid.need[i]
		_board.add_child(n)
		n.place(node_pos(i))
		_nodes.append(n)
	_title.text = puzzle.title
	_tag.text = "DIFFICULTY: %s" % puzzle.difficulty_tag.to_upper()
	var rules := "MATCH EVERY NUMBER: each node needs exactly that many wires.\n" + \
		"STRAIGHT LINES ONLY: across or down to the next node, up to %d between two nodes.\n" % puzzle.max_wires_per_link + \
		"NO CROSSING."
	if puzzle.require_single_network:
		rules += "\nONE NETWORK: every node powered from one circuit."
	if puzzle.max_wire_length > 0:
		rules += "\nSHORT WIRES: no wire longer than %d step%s." % [puzzle.max_wire_length, "" if puzzle.max_wire_length == 1 else "s"]
	_rules.text = rules


# --- Actions -----------------------------------------------------------------------

## Wire node `a` to node `b` (none -> one -> two -> none). False if refused.
func wire(a: int, b: int) -> bool:
	if solved_at >= 0.0 or done:
		return false
	var r := grid.toggle(a, b)
	if r != RewireGrid.Result.OK:
		_refuse(a, b, r)
		return false
	var e := grid.link_between(a, b)
	Audio.sfx(&"wire_click" if grid.wires[e] > 0 else &"switch")
	_after_change()
	return true


func undo() -> void:
	if solved_at < 0.0 and grid.undo():
		Audio.sfx(&"switch")
		_after_change()


func redo() -> void:
	if solved_at < 0.0 and grid.redo():
		Audio.sfx(&"switch")
		_after_change()


func restart() -> void:
	if solved_at < 0.0:
		grid.restart()
		picked = -1
		Audio.sfx(&"switch")
		_after_change()


func hint() -> void:
	if solved_at >= 0.0:
		return
	if grid.hint() >= 0:
		_hint_glow = 1.2
		Audio.sfx(&"wire_click", 0.0)
		_after_change()


## Back out: the panel stays as it was (hack_completed(false)).
func cancel() -> void:
	_finish(false)


func _refuse(a: int, b: int, r: RewireGrid.Result) -> void:
	_err = 0.45
	_err_from = node_pos(a) if a >= 0 else Vector2.ZERO
	_err_to = node_pos(b) if b >= 0 else _err_from
	for i in [a, b]:
		if i >= 0 and i < _nodes.size():
			_nodes[i].flash = 0.45
	_say(REASONS.get(r, "Can't wire that"))
	Audio.sfx(&"wire_error", 0.0)


func _say(text: String) -> void:
	_message = text
	_message_left = 1.6
	_refresh()


func _after_change() -> void:
	if grid.is_solved():
		solved_at = 0.0
		picked = -1
		Audio.sfx(&"hack_success", 0.0)
	_refresh()


func _finish(success: bool) -> void:
	if done:
		return
	done = true
	get_tree().paused = _was_paused
	_touch_pad(false)
	hack_completed.emit(success)
	queue_free()


func _refresh() -> void:
	for i in _nodes.size():
		var n := _nodes[i]
		n.have = grid.wires_at(i)
		n.cursor = i == cursor
		n.picked = i == picked
		n.solved = solved_at >= 0.0
	if solved_at >= 0.0:
		_status.text = "SIGNAL LOCKED"
		_status.add_theme_color_override("font_color", StaticPalette.GREEN)
	elif _message_left > 0.0:
		_status.text = _message
		_status.add_theme_color_override("font_color", StaticPalette.RED)
	else:
		var left := grid.nodes_left()
		var over := 0
		for i in grid.cells.size():
			if grid.state_of(i) > 0:
				over += 1
		_status.add_theme_color_override("font_color", StaticPalette.CYAN)
		if over > 0:
			_status.text = "%d node%s over-wired (red)" % [over, "" if over == 1 else "s"]
		elif left > 0:
			_status.text = "%d node%s to go" % [left, "" if left == 1 else "s"]
		else:
			_status.text = "%d networks: join them into one" % grid.networks()
	_board.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_err = maxf(_err - delta, 0.0)
	_hint_glow = maxf(_hint_glow - delta, 0.0)
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_refresh()
	if solved_at >= 0.0:
		solved_at += delta
		if solved_at >= SOLVED_HOLD:
			_finish(true)
			return
	_board.queue_redraw()


# --- Keyboard and gamepad -------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if done or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventAction):
		return
	if event is InputEventJoypadMotion:
		_stick(event)
		return
	if not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if solved_at >= 0.0:
		return
	if event is InputEventKey:
		match event.keycode:
			KEY_Z, KEY_BACKSPACE:
				undo()
				return
			KEY_Y:
				redo()
				return
			KEY_H:
				hint()
				return
			KEY_R:
				restart()
				return
	if event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_X:
				undo()
				return
			JOY_BUTTON_Y:
				hint()
				return
			JOY_RESTART:
				restart()
				return
			JOY_REDO:
				redo()
				return
			JOY_BUTTON_B:
				_back()
				return
			JOY_BUTTON_A:
				_pick()
				return
	if event.is_action("ui_cancel") or event.is_action("pause"):
		_back()
	elif event.is_action("ui_accept") or event.is_action("jump") or event.is_action("interact"):
		_pick()
	else:
		var dir := Vector2i.ZERO
		if event.is_action("move_left") or event.is_action("ui_left"):
			dir = Vector2i.LEFT
		elif event.is_action("move_right") or event.is_action("ui_right"):
			dir = Vector2i.RIGHT
		elif event.is_action("move_up") or event.is_action("ui_up"):
			dir = Vector2i.UP
		elif event.is_action("move_down") or event.is_action("ui_down"):
			dir = Vector2i.DOWN
		if dir != Vector2i.ZERO:
			step(dir)



## The analog stick: one step per push past half-way.
func _stick(e: InputEventJoypadMotion) -> void:
	if e.axis != JOY_AXIS_LEFT_X and e.axis != JOY_AXIS_LEFT_Y:
		return
	get_viewport().set_input_as_handled()
	var v := Vector2(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y))
	var d := Vector2i.ZERO
	if v.length() > 0.5:
		d = Vector2i(signi(roundi(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, signi(roundi(v.y)))
	if d != _stick_dir:
		_stick_dir = d
		if d != Vector2i.ZERO and solved_at < 0.0:
			step(d)


func _pick() -> void:
	picked = -1 if picked == cursor else cursor
	_refresh()


func _back() -> void:
	if picked >= 0:
		picked = -1
		_refresh()
	else:
		cancel()


## An arrow: wires the picked node that way, else moves the cursor.
func step(dir: Vector2i) -> void:
	var from := picked if picked >= 0 else cursor
	var to := grid.next_node(from, dir)
	if picked >= 0:
		if to >= 0 and wire(picked, to):
			cursor = to
			picked = to if solved_at < 0.0 else -1
		elif to < 0:
			_refuse(picked, -1, RewireGrid.Result.NOT_IN_LINE)
	elif to >= 0:
		cursor = to
	else:
		cursor = _nearest_towards(cursor, dir)
	_refresh()


## No node straight that way: the nearest one roughly that way.
func _nearest_towards(from: int, dir: Vector2i) -> int:
	var best := from
	var best_d := INF
	for i in grid.cells.size():
		var d := Vector2(grid.cells[i] - grid.cells[from])
		if d.dot(Vector2(dir)) <= 0.0:
			continue
		var score := d.length() + absf(d.cross(Vector2(dir))) * 2.0
		if score < best_d:
			best_d = score
			best = i
	return best


# --- Mouse and touch ----------------------------------------------------------------

func _on_board_input(event: InputEvent) -> void:
	if done or solved_at >= 0.0:
		return
	var pos := Vector2.ZERO
	var pressed := false
	var released := false
	var moved := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenTouch:
		pos = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseMotion or event is InputEventScreenDrag:
		pos = event.position
		moved = true
	else:
		return
	if pressed:
		_drag_from = node_at(pos)
		_drag_at = pos
		_drag_start = pos
		if _drag_from < 0:
			var e := link_at(pos)
			if e >= 0:
				wire(grid.links[e].x, grid.links[e].y)
	elif moved and _drag_from >= 0:
		_drag_at = pos
	elif released:
		var at := node_at(pos)
		if _drag_from >= 0:
			if at >= 0 and at != _drag_from:
				wire(_drag_from, at)
				picked = -1
			elif at == _drag_from:
				if picked >= 0 and picked != at:
					wire(picked, at)
					picked = -1
				else:
					picked = -1 if picked == at else at
				cursor = at
			elif (pos - _drag_start).length() >= DRAG_MIN:
				var d := pos - _drag_start         # let go between nodes: the next one that way
				var dir := Vector2i(signi(roundi(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, signi(roundi(d.y)))
				var to := grid.next_node(_drag_from, dir)
				if to >= 0:
					wire(_drag_from, to)
				else:
					_refuse(_drag_from, -1, RewireGrid.Result.NOT_IN_LINE)
				picked = -1
		_drag_from = -1
	_refresh()


# --- Geometry and drawing ------------------------------------------------------------

func spacing() -> float:
	var g := grid.size()
	return (BOARD.size.x - 2.0 * PAD) / float(maxi(maxi(g.x, g.y) - 1, 1))


func node_pos(i: int) -> Vector2:
	var g := grid.size()
	var s := spacing()
	return BOARD.get_center() - Vector2(g - Vector2i.ONE) * s / 2.0 + Vector2(grid.cells[i]) * s


func node_at(p: Vector2) -> int:
	for i in grid.cells.size():
		if node_pos(i).distance_to(p) <= RewireNode.R + 7.0:
			return i
	return -1


## The wired link under `p` (-1: none).
func link_at(p: Vector2) -> int:
	for e in grid.links.size():
		if grid.wires[e] == 0:
			continue
		var a := node_pos(grid.links[e].x)
		var b := node_pos(grid.links[e].y)
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) <= LINK_PICK and q.distance_to(a) > RewireNode.R and q.distance_to(b) > RewireNode.R:
			return e
	return -1


func _draw_board() -> void:
	var c := _board
	var solved := solved_at >= 0.0
	# The board: a deep panel, faint circuit traces, grid pads.
	c.draw_rect(BOARD.grow(8), StaticPalette.CYAN_DEEP)
	c.draw_rect(BOARD.grow(7), StaticPalette.NIGHT)
	c.draw_rect(BOARD, StaticPalette.VOID)
	var y := BOARD.position.y + 9.0
	var row := 0
	while y < BOARD.end.y - 4.0:
		var x0 := BOARD.position.x + fmod(row * 41.0, 70.0)
		while x0 < BOARD.end.x - 24.0:
			var x1 := minf(x0 + 30.0, BOARD.end.x - 6.0)
			c.draw_line(Vector2(x0, y), Vector2(x1, y), Color(StaticPalette.CYAN_DEEP, 0.9), 1.0)
			c.draw_line(Vector2(x1, y), Vector2(x1 + 6.0, y + 6.0), Color(StaticPalette.CYAN_DEEP, 0.9), 1.0)
			c.draw_rect(Rect2(x0 - 1, y - 1, 3, 3), StaticPalette.CYAN_DEEP)
			x0 += 70.0
		y += 22.0
		row += 1
	var g := grid.size()
	var s := spacing()
	var origin := BOARD.get_center() - Vector2(g - Vector2i.ONE) * s / 2.0
	for gy in g.y:
		for gx in g.x:
			c.draw_rect(Rect2(origin + Vector2(gx, gy) * s - Vector2.ONE, Vector2(2, 2)), Color(StaticPalette.CYAN_DIM, 0.5))
	# Wires: a soft glow under a bright core; a signal pulse runs along each.
	var pulse := 0.7 + 0.3 * sin(_t * 5.0)
	for e in grid.links.size():
		var n := grid.wires[e]
		if n == 0:
			continue
		var a := node_pos(grid.links[e].x)
		var b := node_pos(grid.links[e].y)
		var side := (b - a).normalized().orthogonal()
		var col := StaticPalette.CYAN
		if solved:
			col = StaticPalette.GREEN
		elif e == grid.hint_link and _hint_glow > 0.0:
			col = StaticPalette.GREEN.lerp(StaticPalette.CYAN, 1.0 - _hint_glow / 1.2)
		var offs: Array = [0.0] if n == 1 else [-3.0, 3.0]
		for o: float in offs:
			c.draw_line(a + side * o, b + side * o, Color(col, 0.22 * pulse), 6.0)
			c.draw_line(a + side * o, b + side * o, col, 2.0)
		var k := fmod(_t * 0.9 + e * 0.37, 1.0)
		c.draw_rect(Rect2(a.lerp(b, k) - Vector2(1.5, 1.5), Vector2(3, 3)), StaticPalette.HOT)
	# The wire being dragged: straight along the stronger axis, hot white.
	if _drag_from >= 0:
		var a := node_pos(_drag_from)
		var d := _drag_at - a
		var end := a + (Vector2(d.x, 0) if absf(d.x) > absf(d.y) else Vector2(0, d.y))
		c.draw_line(a, end, Color(StaticPalette.HOT, 0.3), 6.0)
		c.draw_line(a, end, StaticPalette.HOT, 2.0)
	elif picked >= 0:
		var a := node_pos(picked)
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to := grid.next_node(picked, d)
			if to >= 0:
				c.draw_line(a, a.lerp(node_pos(to), 0.35), Color(StaticPalette.HOT, 0.35 + 0.2 * pulse), 1.0)
	if _err > 0.0:
		var to := _err_to if _err_to != _err_from else _err_from + Vector2(0, -1)
		c.draw_line(_err_from, to, Color(StaticPalette.RED, _err * 2.0), 3.0)
	if solved:
		var r := solved_at / SOLVED_HOLD
		c.draw_arc(BOARD.get_center(), 30.0 + r * 220.0, 0.0, TAU, 64, Color(StaticPalette.GREEN, 0.6 * (1.0 - r)), 3.0)
