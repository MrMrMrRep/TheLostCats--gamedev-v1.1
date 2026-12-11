@tool
class_name RewirePuzzle
extends Resource
## One board of Joep's Signal Rewire (SignalRewireMinigame): a grid with nodes
## that each need an exact number of wires. Rules (RewireGrid): wires run
## straight across or down to the next node in line, never cross, at most
## `max_wires_per_link` between the same two nodes, and every node ends up in
## one network. Stored as .tres in resources/minigames/rewire_puzzles/
## (made by tools/make_rewire_puzzles.gd; tests/test_signal_rewire.gd checks
## each has exactly one solution).

@export var title := "SIGNAL REWIRE"
@export var difficulty_tag := "simple"      ## simple / single-network / medium / medium-hard / hardest
@export var grid_width := 3
@export var grid_height := 3
## Each: {"grid_pos": Vector2i, "required_wires": int}
@export var nodes: Array[Dictionary] = []
@export var max_wire_length := 0           ## 0: unlimited; else a wire spans at most this many grid steps
@export var allow_diagonal := false
@export var require_single_network := true
@export var max_wires_per_link := 2


## Build one from rows of text: a digit is a node needing that many wires, "." is empty.
static func from_rows(rows: PackedStringArray, tag := "simple") -> RewirePuzzle:
	var p := RewirePuzzle.new()
	p.difficulty_tag = tag
	p.grid_height = rows.size()
	p.grid_width = 0
	for y in rows.size():
		p.grid_width = maxi(p.grid_width, rows[y].length())
		for x in rows[y].length():
			var c := rows[y][x]
			if c != "." and c != " ":
				p.nodes.append({"grid_pos": Vector2i(x, y), "required_wires": int(c)})
	return p


## The board as rows of text (the inverse of from_rows; for logs and tests).
func to_rows() -> PackedStringArray:
	var out := PackedStringArray()
	for y in grid_height:
		var row := ""
		for x in grid_width:
			var c := "."
			for n: Dictionary in nodes:
				if n.grid_pos == Vector2i(x, y):
					c = str(n.required_wires)
			row += c
		out.append(row)
	return out
