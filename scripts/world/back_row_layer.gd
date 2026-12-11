class_name BackRowLayer
extends Node2D
## The darker row of houses behind a kit row (CityBlock). Every block's back
## row lives on one shared node (back_host: "BackRows", just before
## "Buildings" in the map), so all of them are drawn behind every front row
## and landmark: a back house never slides over a neighbouring block, a
## church or the Waag.
## - only whole houses: a back house stands where the row in front is low
##   over all its width, plus the parallax slide on either side, so its gable
##   and both its sides always show. It never shows as a sliver through a slot
##   between two tall gables, or with a side cut through its windows,
## - parallax: it slides along with the camera (PARALLAX of the camera's
##   distance to the row), so it reads as a street further back,
## - its lit windows at night (only where they show over the front row).
## Origin: the block's (set by CityBlock, plus the parallax slide).

const PARALLAX := 0.05                      # of the camera's x distance to the row's middle
const MAX_SHIFT := 10.0                     # world px either way
const MIN_SHOW := 18                        # art px of it every column shows over the row in front (both sides read) ...
const MEAN_SHOW := 40                       # ... and on average, or it isn't worth standing there
const GAP := 20                             # art px at least between two back houses
const STEP := 4                             # art px: how finely the stretch is searched

var items: Array = []                       # [name, art x, 0] like CanalRow.fill
var origin := Vector2.ZERO                  # world position of the block's origin
var _centre := 0.0                          # world x of the row's middle
var _glow: NightGlow
var _cam: Camera2D


func _ready() -> void:
	_glow = NightGlow.attach(self)
	position = origin


## The node every back row hangs from: "BackRows" right before "Buildings"
## (made the first time it's asked for).
static func back_host(root: Node) -> Node2D:
	var host := root.get_node_or_null(^"BackRows") as Node2D
	if host:
		return host
	host = Node2D.new()
	host.name = "BackRows"
	var buildings := root.get_node_or_null(^"Buildings")
	if root.is_node_ready():
		root.add_child(host)
		if buildings:
			root.move_child(host, buildings.get_index())
	else:
		root.add_child.call_deferred(host)
		if buildings:
			root.move_child.call_deferred(host, buildings.get_index())
	return host


## The row in front as a skyline: for each art x from `lo` to `hi`, the top
## of the highest facade standing there (art y, street line 0, up negative;
## 0 where none stands).
static func skyline(front: Array, lo: int, hi: int) -> PackedInt32Array:
	var sky := PackedInt32Array()
	sky.resize(maxi(hi - lo, 0))
	sky.fill(0)
	for it: Array in front:
		var n: StringName = it[0]
		var a: int = it[1]
		var tops := CanalRow.column_tops(n)
		var top := -CanalRow.height(n) - CanalRow.LIFT
		for x in range(maxi(a, lo), mini(a + CanalRow.width(n), hi)):
			sky[x - lo] = mini(sky[x - lo], top + tops[x - a])
	return sky


## The skyline as seen by something sliding `s` art px either way: the
## highest point within s of each column.
static func _reach(sky: PackedInt32Array, s: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(sky.size())
	for x in sky.size():
		var best := 0
		for k in range(maxi(x - s, 0), mini(x + s + 1, sky.size())):
			best = mini(best, sky[k])
		out[x] = best
	return out


## What a back house in the stretch [lo, hi] has to show over (index 0 =
## art x `lo`): the skyline in front, as reached by the parallax slide.
## Beyond the stretch stand the neighbours (another block, a landmark):
## nothing may slide out over them, so its ends count as tall.
static func reach_for(front: Array, lo: int, hi: int) -> PackedInt32Array:
	var s := int(MAX_SHIFT * 2.0)
	var reach := _reach(skyline(front, lo, hi), s)
	for x in mini(s, reach.size()):
		reach[x] = -10000
		reach[reach.size() - 1 - x] = -10000
	return reach


## Whether back facade `n` at art x `ax` (relative to the stretch's `lo`)
## shows whole over the row in front (`reach`: _reach of its skyline).
static func fits(n: StringName, ax: int, reach: PackedInt32Array) -> bool:
	var w := CanalRow.width(n)
	if ax < 0 or ax + w > reach.size():
		return false
	var tops := CanalRow.column_tops(n)
	var top := -CanalRow.height(n) - CanalRow.LIFT - CanalRow.BACK_RAISE
	for x in [0, w - 1, w / 2]:             # its sides and middle first: most places fail there
		if reach[ax + x] - (top + tops[x]) < MIN_SHOW:
			return false
	var sum := 0
	var cols := 0
	for x in range(0, w, 2):
		var shown := reach[ax + x] - (top + tops[x])
		if shown < MIN_SHOW:
			return false
		sum += shown
		cols += 1
	return sum >= MEAN_SHOW * cols


## Where the back houses stand: the stretch [lo, hi] (art px, the block's)
## is searched west to east, and a facade that shows whole there goes in the
## middle of the room it fits in. The facades come from `back` (CityBlock's
## back_row, in order) and then `pool` (the district's); the least used one
## that fits goes first, so a block's back houses differ. [] where the row
## in front is tall all along.
static func placed(back: Array, front: Array, lo: int, hi: int, pool: Array = []) -> Array:
	var names: Array[StringName] = []
	for it: Array in back:
		if not names.has(it[0]):
			names.append(it[0])
	if names.is_empty() or hi <= lo:
		return []
	for n: StringName in pool:
		if not names.has(n) and not CanalRow._stands_apart(n):
			names.append(n)
	var used := {}
	var reach := reach_for(front, lo, hi)
	var out := []
	var x := 0
	var k := 0
	var recent: Array[StringName] = []      # the last two picked: never the same house twice in a few doors
	while x < reach.size():
		var pick := &""
		var best := 1 << 20
		for j in names.size():
			var n: StringName = names[(k + j) % names.size()]
			if recent.has(n):
				continue
			var score: int = used.get(n, 0)
			if score < best and fits(n, x, reach):
				pick = n
				best = score
				if score == 0:
					break
		if pick == &"":
			x += STEP
			continue
		var x1 := x
		while fits(pick, x1 + STEP, reach):
			x1 += STEP
		var ax := (x + x1) / 2
		ax -= ax % 2                        # whole world half-px
		if not fits(pick, ax, reach):
			ax = x
		out.append([pick, lo + ax, 0])
		used[pick] = used.get(pick, 0) + 1
		recent.append(pick)
		if recent.size() > 2:
			recent.pop_front()
		k += 1
		x = ax + CanalRow.width(pick) + GAP
	return out


func setup(back: Array, front: Array, lo: int, hi: int, centre_x: float, pool: Array = []) -> void:
	items = placed(back, front, lo, hi, pool)
	_centre = centre_x
	if _glow:
		_glow.clear()
		CanalRow.add_back_glow(_glow, items, front, int(MAX_SHIFT * 2.0))
		_glow.queue_redraw()
	queue_redraw()


func _process(_delta: float) -> void:
	if items.is_empty():
		return
	if _cam == null or not is_instance_valid(_cam):
		_cam = get_viewport().get_camera_2d()
		if _cam == null:
			return
	var dx := _cam.get_screen_center_position().x - _centre
	var s := clampf(dx * PARALLAX, -MAX_SHIFT, MAX_SHIFT)
	s = roundf(s * 2.0) * 0.5               # whole art px: no shimmer
	var p := origin + Vector2(s, 0.0)
	if p != position:
		position = p


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
	CanalRow.draw_back(self, items)
	draw_set_transform(Vector2.ZERO)
