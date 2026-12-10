class_name HackPuzzle
extends CanvasLayer
## Joep's hack: a wiring puzzle on a green circuit board. Every node shows how
## many wires it needs; wires run straight (across or down) to the next node in
## line, at most two between the same pair, never crossing; and all the nodes
## have to end up in one powered circuit. Solve every board (LEVELS) and the
## lock opens (`finished(true)`); Back gives up (`finished(false)`).
##
## Mouse / touch: drag from a node to the next one in line (or click one, then
## the other) to add a wire: none -> one -> two -> none. Keys: arrows move the
## cursor, E / Space / Enter picks a node and then an arrow wires it that way,
## Z undo, Y redo, H hint, Esc back. The game is paused while it's open.

signal finished(success: bool)

## The boards, easy first. Rows of the grid: a digit is a node needing that
## many wires, "." is empty. Each has exactly one solution (tests/test_story.gd).
const LEVELS := [
	["21.", ".12", "2.2"],
	[".3432", ".1.3.", "...31", "...1.", "..3.2"],
]
const BOARD := Rect2(36, 44, 288, 288)      # base-screen px
const NODE_R := 13.0
const MAX_WIRES := 2

const BG := WorldPalette.G0
const TRACE := WorldPalette.G1
const GLOW := WorldPalette.G3
const LIT := WorldPalette.G4
const INK := WorldPalette.T0
const WIRE := WorldPalette.T6
const WIRE_HOT := WorldPalette.T7
const BAD := WorldPalette.B2

var level := 0
var nodes: Array[Vector2i] = []             # grid cells of the nodes
var need: PackedInt32Array = []             # wires each node needs
var edges: Array[Vector2i] = []             # node index pairs that can be wired (next in line)
var wires: PackedInt32Array = []            # wires on each edge (0..MAX_WIRES)
var cursor := 0                             # keyboard cursor (node index)
var picked := -1                            # node picked with the keys / a click
var solved_at := -1.0                       # seconds since this board was solved (-1: not yet)

var _undo: Array[PackedInt32Array] = []
var _redo: Array[PackedInt32Array] = []
var _levels: Array = []
var _board: Control
var _title: Label
var _status: Label
var _drag_from := -1
var _drag_at := Vector2.ZERO
var _flash := 0.0                           # a refused wire flashes red
var _flash_edge := Vector2.ZERO
var _hint_edge := -1
var _hint_time := 0.0
var _t := 0.0
var _was_paused := false
var _done := false


## Open the puzzle over `parent`'s scene (pauses the game).
static func open(parent: Node, levels: Array = LEVELS) -> HackPuzzle:
	var p := HackPuzzle.new()
	p._levels = levels
	parent.add_child(p)
	return p


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _levels.is_empty():
		_levels = LEVELS
	_was_paused = get_tree().paused
	get_tree().paused = true
	var dim := ColorRect.new()
	dim.color = Color(INK, 0.96)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_board = Control.new()
	_board.position = Vector2.ZERO
	_board.size = ScreenFit.BASE
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.draw.connect(_draw_board)
	_board.gui_input.connect(_on_board_input)
	add_child(_board)
	ScreenFit.pin(_board, 0.5)
	_title = _label("", Vector2(348, 40), 14, LIT, 260)
	_label("MATCH EVERY NUMBER", Vector2(348, 74), 10, GLOW, 260)
	_label("Each node tells you exactly how many\nwires it needs.", Vector2(348, 88), 8, WIRE, 260)
	_label("ONE POWERED CIRCUIT", Vector2(348, 120), 10, GLOW, 260)
	_label("Connect every node into a single\nnetwork.", Vector2(348, 134), 8, WIRE, 260)
	_label("STRAIGHT LINES. NO CROSSING", Vector2(348, 166), 10, GLOW, 260)
	_label("Only across or down to the next node,\nat most two wires between two nodes.", Vector2(348, 180), 8, WIRE, 260)
	_status = _label("", Vector2(348, 214), 9, LIT, 260)
	_label("Drag between nodes (or click one, then the\nother). Keys: arrows + E.  Z undo  Y redo\nH hint  Esc back", Vector2(348, 236), 7, Color(WIRE, 0.75), 270)
	var x := 348.0
	for b: Array in [["UNDO", undo], ["REDO", redo], ["HINT", hint], ["BACK", give_up]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.position = Vector2(x, 292)
		btn.size = Vector2(60, 22)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 9)
		btn.add_theme_color_override("font_color", LIT)
		var box := StyleBoxFlat.new()
		box.bg_color = TRACE
		box.border_color = GLOW
		box.set_border_width_all(1)
		btn.add_theme_stylebox_override("normal", box)
		var hover := box.duplicate()
		hover.bg_color = WorldPalette.G2
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
		btn.pressed.connect(b[1])
		add_child(btn)
		ScreenFit.pin(btn, 0.5)
		x += 66.0
	load_level(0)


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().paused = _was_paused


func _label(text: String, pos: Vector2, size: int, color: Color, width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = Vector2(width, size + 6)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	ScreenFit.pin(l, 0.5)
	return l


# --- The puzzle ------------------------------------------------------------

func load_level(i: int) -> void:
	level = i
	nodes.clear()
	need.clear()
	edges.clear()
	var rows: Array = _levels[i]
	for y in rows.size():
		for x in rows[y].length():
			var c: String = rows[y][x]
			if c != ".":
				nodes.append(Vector2i(x, y))
				need.append(int(c))
	for a in nodes.size():
		for dir: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var b := _next_node(a, dir)
			if b >= 0:
				edges.append(Vector2i(a, b))
	wires = PackedInt32Array()
	wires.resize(edges.size())
	_undo.clear()
	_redo.clear()
	cursor = 0
	picked = -1
	solved_at = -1.0
	_hint_edge = -1
	_title.text = "CIRCUIT %d / %d" % [i + 1, _levels.size()]
	_refresh()


func grid_size() -> Vector2i:
	var rows: Array = _levels[level]
	var w := 0
	for r: String in rows:
		w = maxi(w, r.length())
	return Vector2i(w, rows.size())


## The next node from node `a` going `dir` (-1: none).
func _next_node(a: int, dir: Vector2i) -> int:
	var g := grid_size()
	var p := nodes[a] + dir
	while p.x >= 0 and p.y >= 0 and p.x < g.x and p.y < g.y:
		var i := nodes.find(p)
		if i >= 0:
			return i
		p += dir
	return -1


func edge_between(a: int, b: int) -> int:
	for i in edges.size():
		if (edges[i].x == a and edges[i].y == b) or (edges[i].x == b and edges[i].y == a):
			return i
	return -1


func _crosses(e: int, f: int) -> bool:
	var a1 := nodes[edges[e].x]
	var a2 := nodes[edges[e].y]
	var b1 := nodes[edges[f].x]
	var b2 := nodes[edges[f].y]
	var a_flat := a1.y == a2.y
	var b_flat := b1.y == b2.y
	if a_flat == b_flat:
		return false
	if not a_flat:
		var t := [a1, a2]
		a1 = b1
		a2 = b2
		b1 = t[0]
		b2 = t[1]
	return mini(a1.x, a2.x) < b1.x and b1.x < maxi(a1.x, a2.x) \
		and mini(b1.y, b2.y) < a1.y and a1.y < maxi(b1.y, b2.y)


## Wires on node `i` right now.
func wires_at(i: int) -> int:
	var n := 0
	for e in edges.size():
		if edges[e].x == i or edges[e].y == i:
			n += wires[e]
	return n


## Add a wire between nodes `a` and `b` (none -> one -> two -> none). False if
## they aren't next to each other in a line, or a wire would cross another.
func toggle(a: int, b: int) -> bool:
	if solved_at >= 0.0 or a < 0 or b < 0 or a == b:
		return false
	var e := edge_between(a, b)
	if e < 0:
		return false
	var next := (wires[e] + 1) % (MAX_WIRES + 1)
	if next > 0:
		for f in edges.size():
			if wires[f] > 0 and _crosses(e, f):
				_flash = 0.4
				_flash_edge = Vector2(a, b)
				Audio.sfx(&"locked")
				return false
	_undo.append(wires.duplicate())
	_redo.clear()
	wires[e] = next
	_hint_edge = -1
	Audio.sfx(&"hack" if next > 0 else &"switch")
	_check_solved()
	_refresh()
	return true


func undo() -> void:
	if _undo.is_empty() or solved_at >= 0.0:
		return
	_redo.append(wires.duplicate())
	wires = _undo.pop_back()
	_refresh()


func redo() -> void:
	if _redo.is_empty() or solved_at >= 0.0:
		return
	_undo.append(wires.duplicate())
	wires = _redo.pop_back()
	_check_solved()
	_refresh()


## All numbers met and one network.
func is_solved() -> bool:
	for i in nodes.size():
		if wires_at(i) != need[i]:
			return false
	return _connected(wires)


func _connected(w: PackedInt32Array) -> bool:
	if nodes.is_empty():
		return true
	var seen := {0: true}
	var stack := [0]
	while not stack.is_empty():
		var n: int = stack.pop_back()
		for e in edges.size():
			if w[e] == 0:
				continue
			var o := -1
			if edges[e].x == n:
				o = edges[e].y
			elif edges[e].y == n:
				o = edges[e].x
			if o >= 0 and not seen.has(o):
				seen[o] = true
				stack.append(o)
	return seen.size() == nodes.size()


## The board's one solution (wires per edge), by search.
func solution() -> PackedInt32Array:
	var w := PackedInt32Array()
	w.resize(edges.size())
	var deg := PackedInt32Array()
	deg.resize(nodes.size())
	var out: Array = []
	_search(0, w, deg, out)
	return out[0] if not out.is_empty() else PackedInt32Array()


## How many solutions the board has (stops counting at `limit`).
func count_solutions(limit := 2) -> int:
	var w := PackedInt32Array()
	w.resize(edges.size())
	var deg := PackedInt32Array()
	deg.resize(nodes.size())
	var out: Array = []
	_search(0, w, deg, out, limit)
	return out.size()


func _search(e: int, w: PackedInt32Array, deg: PackedInt32Array, out: Array, limit := 1) -> void:
	if out.size() >= limit:
		return
	if e == edges.size():
		for i in nodes.size():
			if deg[i] != need[i]:
				return
		if _connected(w):
			out.append(w.duplicate())
		return
	var a := edges[e].x
	var b := edges[e].y
	for k in MAX_WIRES + 1:
		if deg[a] + k > need[a] or deg[b] + k > need[b]:
			break
		if k > 0:
			var blocked := false
			for f in e:
				if w[f] > 0 and _crosses(e, f):
					blocked = true
					break
			if blocked:
				break
		w[e] = k
		deg[a] += k
		deg[b] += k
		var ok := true
		for n: int in [a, b]:           # a node with no edges left must be done
			if deg[n] != need[n] and not _has_edge_after(n, e):
				ok = false
		if ok:
			_search(e + 1, w, deg, out, limit)
		deg[a] -= k
		deg[b] -= k
		w[e] = 0


func _has_edge_after(n: int, e: int) -> bool:
	for f in range(e + 1, edges.size()):
		if edges[f].x == n or edges[f].y == n:
			return true
	return false


## Show one wire the way the solution has it (and set it).
func hint() -> void:
	if solved_at >= 0.0:
		return
	var sol := solution()
	if sol.is_empty():
		return
	for e in edges.size():                  # first: a wire that's wrong
		if wires[e] != sol[e]:
			_undo.append(wires.duplicate())
			_redo.clear()
			# Clear any wire that would cross the right one first.
			for f in edges.size():
				if f != e and wires[f] > 0 and sol[e] > 0 and _crosses(e, f):
					wires[f] = 0
			wires[e] = sol[e]
			_hint_edge = e
			_hint_time = 1.2
			Audio.sfx(&"hack")
			_check_solved()
			_refresh()
			return


func give_up() -> void:
	_finish(false)


func _check_solved() -> void:
	if solved_at < 0.0 and is_solved():
		solved_at = 0.0
		Audio.sfx(&"unlock")


func _finish(success: bool) -> void:
	if _done:
		return
	_done = true
	get_tree().paused = _was_paused
	finished.emit(success)
	queue_free()


func _refresh() -> void:
	if solved_at >= 0.0:
		_status.text = "POWER ON!" if level == _levels.size() - 1 else "CIRCUIT CLOSED. NEXT..."
	else:
		var left := 0
		for i in nodes.size():
			if wires_at(i) != need[i]:
				left += 1
		_status.text = "%d node%s to go" % [left, "" if left == 1 else "s"] if left > 0 else "Not one circuit yet"
	_board.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	_hint_time = maxf(_hint_time - delta, 0.0)
	if solved_at >= 0.0:
		solved_at += delta
		if solved_at > 1.3:
			if level + 1 < _levels.size():
				load_level(level + 1)
			else:
				_finish(true)
				return
	_board.queue_redraw()


# --- Input -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _done or not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction):
		return
	if not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if event.is_action("ui_cancel") or event.is_action("pause"):
		if picked >= 0:
			picked = -1
		else:
			give_up()
	elif event is InputEventKey and event.keycode == KEY_Z:
		undo()
	elif event is InputEventKey and event.keycode == KEY_Y:
		redo()
	elif event is InputEventKey and event.keycode == KEY_H:
		hint()
	elif event.is_action("interact") or event.is_action("ui_accept") or event.is_action("jump"):
		picked = -1 if picked == cursor else cursor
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
			var to := _next_node(picked if picked >= 0 else cursor, dir)
			if picked >= 0:
				if to >= 0:
					toggle(picked, to)
					cursor = to
					picked = to
			elif to >= 0:
				cursor = to
			else:
				cursor = _nearest_towards(cursor, dir)
	_board.queue_redraw()


## No node straight that way: the nearest one roughly that way.
func _nearest_towards(from: int, dir: Vector2i) -> int:
	var best := from
	var best_d := INF
	for i in nodes.size():
		var d := Vector2(nodes[i] - nodes[from])
		if d.dot(Vector2(dir)) <= 0.0:
			continue
		var score := d.length() + absf(d.cross(Vector2(dir))) * 2.0
		if score < best_d:
			best_d = score
			best = i
	return best


func _on_board_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var at := _node_at(event.position)
		if event.pressed:
			_drag_from = at
			_drag_at = event.position
		else:
			if _drag_from >= 0 and at >= 0 and at != _drag_from:
				toggle(_drag_from, at)
				picked = -1
			elif at >= 0 and at == _drag_from:
				if picked >= 0 and picked != at:
					toggle(picked, at)
					picked = -1
				else:
					picked = -1 if picked == at else at
				cursor = at
			_drag_from = -1
		_board.queue_redraw()
	elif event is InputEventMouseMotion and _drag_from >= 0:
		_drag_at = event.position
		_board.queue_redraw()


# --- Drawing ---------------------------------------------------------------

func spacing() -> float:
	var g := grid_size()
	return (BOARD.size.x - 2.0 * 34.0) / float(maxi(maxi(g.x, g.y) - 1, 1))


func node_pos(i: int) -> Vector2:
	var g := grid_size()
	var s := spacing()
	var span := Vector2(g - Vector2i.ONE) * s
	return BOARD.get_center() - span / 2.0 + Vector2(nodes[i]) * s


func _node_at(p: Vector2) -> int:
	for i in nodes.size():
		if node_pos(i).distance_to(p) <= NODE_R + 6.0:
			return i
	return -1


func _draw_board() -> void:
	var c := _board
	var font := c.get_theme_default_font()
	# The board: dark green with faint traces and solder pads.
	c.draw_rect(BOARD.grow(6), TRACE)
	c.draw_rect(BOARD, BG)
	var step := 12.0
	var y := BOARD.position.y + 6.0
	var row := 0
	while y < BOARD.end.y:
		var x0 := BOARD.position.x + fmod(row * 37.0, 60.0)
		while x0 < BOARD.end.x - 20.0:
			c.draw_line(Vector2(x0, y), Vector2(minf(x0 + 26.0, BOARD.end.x - 4.0), y), Color(TRACE, 0.6), 1.0)
			c.draw_rect(Rect2(x0 - 1, y - 1, 3, 3), Color(TRACE, 0.9))
			x0 += 60.0
		y += step * 2.0
		row += 1
	# Grid dots where nodes could be.
	var g := grid_size()
	var s := spacing()
	var origin := BOARD.get_center() - Vector2(g - Vector2i.ONE) * s / 2.0
	for gy in g.y:
		for gx in g.x:
			c.draw_rect(Rect2(origin + Vector2(gx, gy) * s - Vector2.ONE, Vector2(2, 2)), Color(GLOW, 0.25))
	# Wires.
	var pulse := 0.75 + 0.25 * sin(_t * 5.0)
	for e in edges.size():
		if wires[e] == 0:
			continue
		var a := node_pos(edges[e].x)
		var b := node_pos(edges[e].y)
		var n := (b - a).normalized().orthogonal()
		var col := WIRE_HOT if solved_at >= 0.0 or (e == _hint_edge and _hint_time > 0.0) else WIRE
		var offs: Array = [0.0] if wires[e] == 1 else [-3.0, 3.0]
		for o: float in offs:
			c.draw_line(a + n * o, b + n * o, Color(GLOW, 0.35 * pulse), 5.0)
			c.draw_line(a + n * o, b + n * o, col, 2.0)
	# A drag in progress.
	if _drag_from >= 0:
		var a := node_pos(_drag_from)
		var d := _drag_at - a
		var end := a + (Vector2(d.x, 0) if absf(d.x) > absf(d.y) else Vector2(0, d.y))
		c.draw_line(a, end, Color(WIRE_HOT, 0.6), 2.0)
	if _flash > 0.0:
		var fa := node_pos(int(_flash_edge.x))
		var fb := node_pos(int(_flash_edge.y))
		c.draw_line(fa, fb, Color(BAD, _flash * 2.0), 3.0)
	# Nodes.
	for i in nodes.size():
		var p := node_pos(i)
		var have := wires_at(i)
		var ring := GLOW
		if have == need[i]:
			ring = LIT
		elif have > need[i]:
			ring = BAD
		if have == need[i] or solved_at >= 0.0:
			c.draw_circle(p, NODE_R + 5.0, Color(LIT, 0.18 * pulse))
		c.draw_circle(p, NODE_R, INK)
		c.draw_arc(p, NODE_R, 0.0, TAU, 24, ring, 2.0)
		var txt := str(need[i])
		var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		c.draw_string(font, p + Vector2(-ts.x / 2.0, 5.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ring)
		if i == picked:
			c.draw_arc(p, NODE_R + 4.0, 0.0, TAU, 24, WIRE_HOT, 1.0)
		if i == cursor and solved_at < 0.0:
			var r := NODE_R + 7.0
			for k in 4:
				var ang := k * PI / 2.0 + PI / 4.0
				var q := p + Vector2(cos(ang), sin(ang)) * r
				c.draw_rect(Rect2(q - Vector2(1.5, 1.5), Vector2(3, 3)), WIRE_HOT)
