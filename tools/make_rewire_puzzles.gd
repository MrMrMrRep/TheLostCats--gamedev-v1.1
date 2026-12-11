extends SceneTree
## Builds the Signal Rewire boards for "Sync Signal" (resources/minigames/
## rewire_puzzles/*.tres): grows a random wired network on the grid (straight
## wires to the next node, never crossing, one or two per link), reads each
## node's number off it, and keeps it only if the numbers have exactly one
## solution. Seeded, so a re-run gives the same boards.
## Run: godot --headless --path . --script res://tools/make_rewire_puzzles.gd

const OUT := "res://resources/minigames/rewire_puzzles/"
## file, title, tag, width, height, nodes (min, max), max wire length, doubles share, seed
const BOARDS := [
	["r1_split_frequency", "STABILISE THE FLOOR", "simple", 3, 3, [5, 6], 0, 0.35, 11],
	["r2_carrier_lock", "WIDEN THE WINDOW", "single-network", 4, 4, [7, 8], 0, 0.4, 23],
	["r3_echo_sync", "KILL A SPAWNER", "medium", 5, 5, [9, 11], 0, 0.45, 37],
	["r4_phase_gauntlet", "WEAKEN THE EMITTER", "medium-hard", 5, 5, [12, 13], 0, 0.5, 41],
	["finale_master_sync", "ARM THE POWER NODE", "hardest", 5, 5, [14, 15], 2, 0.55, 59],
]
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var ok := true
	for b: Array in BOARDS:
		var p := _make(b)
		if p == null:
			print("FAILED: %s" % b[0])
			ok = false
			continue
		p.title = b[1]
		var err := ResourceSaver.save(p, OUT + b[0] + ".tres")
		print("%s (%s, %d nodes, %s):\n  %s" % [b[0], b[2], p.nodes.size(), error_string(err), "\n  ".join(p.to_rows())])
	quit(0 if ok else 1)


func _make(b: Array) -> RewirePuzzle:
	rng.seed = b[8]
	for attempt in 4000:
		var p := _grow(b[3], b[4], rng.randi_range(b[5][0], b[5][1]), b[6], b[7])
		if p == null:
			continue
		p.difficulty_tag = b[2]
		var g := RewireGrid.new(p)
		if g.count_solutions(2) == 1 and _interesting(p):
			return p
	return null


## No node needs 0, and some need 3+ (else it's too easy).
func _interesting(p: RewirePuzzle) -> bool:
	var big := 0
	for n: Dictionary in p.nodes:
		if n.required_wires == 0:
			return false
		if n.required_wires >= 3:
			big += 1
	return big >= maxi(1, p.nodes.size() / 4)


## A random tree of wires plus a few extra links, as a puzzle (or null).
func _grow(w: int, h: int, count: int, max_len: int, doubles: float) -> RewirePuzzle:
	var nodes: Array[Vector2i] = [Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))]
	var covered := {}                        # cells a wire passes over
	var wired := {}                          # Vector2i(a, b) (a < b) -> wires
	var tries := 0
	while nodes.size() < count and tries < 400:
		tries += 1
		var a := rng.randi_range(0, nodes.size() - 1)
		var d: Vector2i = DIRS[rng.randi_range(0, 3)]
		var steps := rng.randi_range(1, max_len if max_len > 0 else maxi(w, h))
		var to := nodes[a] + d * steps
		if to.x < 0 or to.y < 0 or to.x >= w or to.y >= h or nodes.has(to) or covered.has(to):
			continue
		var clear := true
		for s in range(1, steps):
			var c := nodes[a] + d * s
			if nodes.has(c) or covered.has(c):
				clear = false
				break
		if not clear:
			continue
		for s in range(1, steps):
			covered[nodes[a] + d * s] = true
		nodes.append(to)
		wired[Vector2i(a, nodes.size() - 1)] = 2 if rng.randf() < doubles else 1
	if nodes.size() < count:
		return null
	# A few extra links between nodes already in line (loops make it harder).
	var p := RewirePuzzle.new()
	p.grid_width = w
	p.grid_height = h
	p.max_wire_length = max_len
	for n in nodes:
		p.nodes.append({"grid_pos": n, "required_wires": 0})
	var g := RewireGrid.new(p)
	for key: Vector2i in wired:
		var e := g.link_between(key.x, key.y)
		if e < 0:
			return null
		g.wires[e] = wired[key]
	for e in g.links.size():
		if g.wires[e] == 0 and rng.randf() < 0.25 and g.check(g.links[e].x, g.links[e].y) == RewireGrid.Result.OK:
			g.wires[e] = 2 if rng.randf() < doubles else 1
	for i in nodes.size():
		p.nodes[i].required_wires = g.wires_at(i)
	return p
