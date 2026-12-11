class_name RewireGrid
extends RefCounted
## The rules of Signal Rewire, without any drawing (SignalRewireMinigame draws
## it; the tests play it directly). A RewirePuzzle's nodes, the links between
## nodes next to each other in a line, and the wires on each link.
##   - a wire runs across or down to the NEXT node in line (no diagonals unless
##     the puzzle allows them), at most `max_wire_length` steps if set
##   - at most `max_wires_per_link` wires on one link (none -> one -> two -> none)
##   - wires never cross
##   - solved: every node has exactly its number, and (require_single_network)
##     all nodes form one network
## Undo / redo / restart keep a history; hint() sets one wire of the solution.

enum Result { OK, NOT_IN_LINE, CROSSES, TOO_LONG, LOCKED }

var puzzle: RewirePuzzle
var cells: Array[Vector2i] = []             # grid cell of each node
var need: PackedInt32Array = []             # wires each node needs
var links: Array[Vector2i] = []             # node index pairs that can be wired
var wires: PackedInt32Array = []            # wires on each link
var hint_link := -1                         # the link the last hint set
var _undo: Array[PackedInt32Array] = []
var _redo: Array[PackedInt32Array] = []
var _solution := PackedInt32Array()
var _crossing: Array = []                   # link -> links it crosses


func _init(p: RewirePuzzle = null) -> void:
	if p:
		load_puzzle(p)


func load_puzzle(p: RewirePuzzle) -> void:
	puzzle = p
	cells.clear()
	need = PackedInt32Array()
	for n: Dictionary in p.nodes:
		cells.append(n.grid_pos)
		need.append(int(n.required_wires))
	links.clear()
	var dirs: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN]
	if p.allow_diagonal:
		dirs.append_array([Vector2i(1, 1), Vector2i(-1, 1)])
	for a in cells.size():
		for d in dirs:
			var b := next_node(a, d)
			if b >= 0 and _length(a, b) <= _max_len():
				links.append(Vector2i(a, b))
	_crossing.clear()
	for e in links.size():
		var row: Array[int] = []
		for f in links.size():
			if f != e and _segments_cross(e, f):
				row.append(f)
		_crossing.append(row)
	wires = PackedInt32Array()
	wires.resize(links.size())
	_undo.clear()
	_redo.clear()
	_solution = PackedInt32Array()
	hint_link = -1


func size() -> Vector2i:
	return Vector2i(puzzle.grid_width, puzzle.grid_height)


func _max_len() -> int:
	return puzzle.max_wire_length if puzzle.max_wire_length > 0 else 1 << 20


func _length(a: int, b: int) -> int:
	var d := cells[b] - cells[a]
	return maxi(absi(d.x), absi(d.y))


## The node at a grid cell (-1: none).
func node_at(cell: Vector2i) -> int:
	return cells.find(cell)


## The next node from node `a` going `dir` (-1: none before the edge).
func next_node(a: int, dir: Vector2i) -> int:
	var p := cells[a] + dir
	var g := size()
	while p.x >= 0 and p.y >= 0 and p.x < g.x and p.y < g.y:
		var i := cells.find(p)
		if i >= 0:
			return i
		p += dir
	return -1


func link_between(a: int, b: int) -> int:
	for i in links.size():
		if (links[i].x == a and links[i].y == b) or (links[i].x == b and links[i].y == a):
			return i
	return -1


## Why a wire between `a` and `b` can't go in (Result.OK if it can).
func check(a: int, b: int) -> Result:
	if a < 0 or b < 0 or a == b:
		return Result.NOT_IN_LINE
	var e := link_between(a, b)
	if e < 0:
		var d := cells[b] - cells[a]
		var straight := d.x == 0 or d.y == 0 or (puzzle.allow_diagonal and absi(d.x) == absi(d.y))
		if straight and _length(a, b) > _max_len():
			var dir := Vector2i(signi(d.x), signi(d.y))
			if next_node(a, dir) == b:
				return Result.TOO_LONG
		return Result.NOT_IN_LINE
	if wires[e] < puzzle.max_wires_per_link:
		for f: int in _crossing[e]:
			if wires[f] > 0:
				return Result.CROSSES
	return Result.OK


## Add a wire between nodes `a` and `b` (none -> one -> two -> none). Returns
## why not (and changes nothing) if it can't.
func toggle(a: int, b: int) -> Result:
	var r := check(a, b)
	if r != Result.OK:
		return r
	var e := link_between(a, b)
	_push()
	wires[e] = (wires[e] + 1) % (puzzle.max_wires_per_link + 1)
	hint_link = -1
	return Result.OK


## Set a link straight to `count` wires (drag-to-remove, hints). Returns why not.
func set_wires(e: int, count: int) -> Result:
	if count > 0:
		for f: int in _crossing[e]:
			if wires[f] > 0:
				return Result.CROSSES
	_push()
	wires[e] = clampi(count, 0, puzzle.max_wires_per_link)
	return Result.OK


func _push() -> void:
	_undo.append(wires.duplicate())
	_redo.clear()


func can_undo() -> bool:
	return not _undo.is_empty()


func undo() -> bool:
	if _undo.is_empty():
		return false
	_redo.append(wires.duplicate())
	wires = _undo.pop_back()
	hint_link = -1
	return true


func redo() -> bool:
	if _redo.is_empty():
		return false
	_undo.append(wires.duplicate())
	wires = _redo.pop_back()
	return true


## Every wire off (undo brings them back).
func restart() -> void:
	if wires.count(0) == wires.size():
		return
	_push()
	wires.fill(0)
	hint_link = -1


func wires_at(i: int) -> int:
	var n := 0
	for e in links.size():
		if links[e].x == i or links[e].y == i:
			n += wires[e]
	return n


## -1 under its number, 0 exactly, +1 over.
func state_of(i: int) -> int:
	return signi(wires_at(i) - need[i])


func nodes_left() -> int:
	var n := 0
	for i in cells.size():
		if wires_at(i) != need[i]:
			n += 1
	return n


func is_solved() -> bool:
	return nodes_left() == 0 and (not puzzle.require_single_network or is_connected_net(wires))


## How many separate networks the wired nodes make (unwired nodes count alone).
func networks(w: PackedInt32Array = wires) -> int:
	var seen := {}
	var count := 0
	for s in cells.size():
		if seen.has(s):
			continue
		count += 1
		var stack := [s]
		seen[s] = true
		while not stack.is_empty():
			var n: int = stack.pop_back()
			for e in links.size():
				if w[e] == 0:
					continue
				var o := links[e].y if links[e].x == n else (links[e].x if links[e].y == n else -1)
				if o >= 0 and not seen.has(o):
					seen[o] = true
					stack.append(o)
	return count


func is_connected_net(w: PackedInt32Array) -> bool:
	return cells.is_empty() or networks(w) == 1


# --- Solving (hints, and the puzzle checks) ---------------------------------------

## The board's solution (wires per link), or empty if it has none.
func solution() -> PackedInt32Array:
	if _solution.is_empty():
		var out: Array = []
		_solve(out, 1)
		if not out.is_empty():
			_solution = out[0]
	return _solution


## How many solutions (stops counting at `limit`).
func count_solutions(limit := 2) -> int:
	var out: Array = []
	_solve(out, limit)
	return out.size()


func _solve(out: Array, limit: int) -> void:
	var w := PackedInt32Array()
	w.resize(links.size())
	var deg := PackedInt32Array()
	deg.resize(cells.size())
	var last := PackedInt32Array()          # the last link touching each node
	last.resize(cells.size())
	last.fill(-1)
	for e in links.size():
		last[links[e].x] = e
		last[links[e].y] = e
	_search(0, w, deg, last, out, limit)


func _search(e: int, w: PackedInt32Array, deg: PackedInt32Array, last: PackedInt32Array, out: Array, limit: int) -> void:
	if out.size() >= limit:
		return
	if e == links.size():
		for i in cells.size():
			if deg[i] != need[i]:
				return
		if not puzzle.require_single_network or is_connected_net(w):
			out.append(w.duplicate())
		return
	var a := links[e].x
	var b := links[e].y
	for k in puzzle.max_wires_per_link + 1:
		if deg[a] + k > need[a] or deg[b] + k > need[b]:
			break
		if k > 0:
			var blocked := false
			for f: int in _crossing[e]:
				if f < e and w[f] > 0:
					blocked = true
					break
			if blocked:
				break
		w[e] = k
		deg[a] += k
		deg[b] += k
		# A node whose last link this was must be done now.
		var ok := (last[a] != e or deg[a] == need[a]) and (last[b] != e or deg[b] == need[b])
		if ok:
			_search(e + 1, w, deg, last, out, limit)
		deg[a] -= k
		deg[b] -= k
		w[e] = 0


## Put one wire right: the first link that differs from the solution, clearing
## anything that would cross it. Returns the link, or -1 (solved, or no solution).
func hint() -> int:
	var sol := solution()
	if sol.is_empty() or is_solved():
		return -1
	for e in links.size():
		if wires[e] != sol[e]:
			_push()
			if sol[e] > 0:
				for f: int in _crossing[e]:
					wires[f] = 0
			wires[e] = sol[e]
			hint_link = e
			return e
	return -1


# --- Geometry --------------------------------------------------------------------

## Do links e and f cross (not just share an end)?
func _segments_cross(e: int, f: int) -> bool:
	var p1 := Vector2(cells[links[e].x])
	var p2 := Vector2(cells[links[e].y])
	var q1 := Vector2(cells[links[f].x])
	var q2 := Vector2(cells[links[f].y])
	if links[e].x in [links[f].x, links[f].y] or links[e].y in [links[f].x, links[f].y]:
		return false
	var d1 := (p2 - p1).cross(q1 - p1)
	var d2 := (p2 - p1).cross(q2 - p1)
	var d3 := (q2 - q1).cross(p1 - q1)
	var d4 := (q2 - q1).cross(p2 - q1)
	if ((d1 > 0.0 and d2 < 0.0) or (d1 < 0.0 and d2 > 0.0)) and ((d3 > 0.0 and d4 < 0.0) or (d3 < 0.0 and d4 > 0.0)):
		return true
	# Collinear overlap (two wires along the same line): only possible past a
	# node, which next_node() never allows, so nothing to do.
	return false
