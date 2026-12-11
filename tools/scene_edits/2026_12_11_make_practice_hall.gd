extends SceneTree
## One-off (2026-12-11), kept for the record: rebuilds the practice hall
## scenes/levels/abilities_test.tscn for skills v3 (docs/skills.md). One long
## hall, a station per member, plus a staff-only green room:
##   BASICS  pillars 1, 2 and 3 high (who jumps what), mic stand + rat pen
##   JOEP    a hack panel (A, a second's channel) opens his gate; a 5-tile
##           shelf (double jump); a low beam he crawls under
##   JAY     glass and a thin wall (slap), a flight case to push to a 3-tile ledge
##   GERM    crates (punch), a cracked floor over a pocket (stomp), a thick
##           wall: Four + Slap with Jay (or a boosted hit)
##   NIKKI   a 6-tile pit (bridge), a rope behind a gate (poke, aim up-right)
##   GEOFF   a rat (not for talking), bouncer, security, sound guy (A: talk),
##           a crowd only the Showstopper (B: hold, let go) moves, tip jar +
##           bar (Geoff pays less), staff-only door to the green room
## Run: godot --headless --path . --script res://tools/scene_edits/2026_12_11_make_practice_hall.gd
## It overwrites the level: after that, edit it in the editor.
## (Replaces tools/scene_edits/2026_10_28_make_abilities_test.gd.)

const PATH := "res://scenes/levels/abilities_test.tscn"
const T := 24
const GY := 288.0
const HALL_COLS := 200
const GREEN_X := 5040
const GREEN_COLS := 20
const SC := "res://scripts/props/soundcheck/"

var scene: Node2D
var tm: TileMapLayer


func _initialize() -> void:
	scene = Node2D.new()
	scene.name = "AbilitiesTest"
	scene.set_script(load("res://scripts/levels/level.gd"))
	var backs := _add(scene, Node2D.new(), "Backdrops")
	tm = TileMapLayer.new()
	tm.tile_set = load("res://resources/tiles/amwoods_tileset.tres")
	tm.visible = false
	_add(scene, tm, "Ground")
	var rooms := _add(scene, Node2D.new(), "Rooms")

	var hall := _room(rooms, backs, "Hall", 0, HALL_COLS, [[104, 106], [124, 129]])
	_basics(hall)
	_joep(hall)
	_jay(hall)
	_germ(hall)
	_nikki(hall)
	_geoff(hall)
	var green := _room(rooms, backs, "GreenRoom", GREEN_X, GREEN_COLS, [])
	_green_room(green)

	scene.set("start_room", NodePath("Rooms/Hall"))
	scene.set("start_spawn", NodePath("Rooms/Hall/Start"))
	_add(scene, load("res://scenes/characters/band.tscn").instantiate(), "Band")
	_add(scene, load("res://scenes/ui/hud.tscn").instantiate(), "HUD")
	_add(scene, load("res://scenes/ui/debug_overlay.tscn").instantiate(), "DebugOverlay")
	_dev_hint()
	var ps := PackedScene.new()
	var err := ps.pack(scene)
	if err == OK:
		err = ResourceSaver.save(ps, PATH)
	print("saved %s: %s" % [PATH, error_string(err)])
	scene.free()
	quit(0 if err == OK else 1)


# --- stations -----------------------------------------------------------------

func _basics(room: Node2D) -> void:
	_marker(room, "Start", Vector2(72, GY))
	_sign(room, 40, 120, "BASICS", "Arrows walk, Space jumps. 1-5 switch member.\nA (J): their attack. B (K): their special.\nJoep and Nikki jump 3 tiles, Geoff and\nthe Germ 2.5, Jay 2. Mic stand: J swings it.")
	_solid(room, 0, 9, 11, 9, 11, 1)             # pillars: 1, then 2 and 3 high with a step
	_solid(room, 0, 12, 10, 12, 11, 1)
	_solid(room, 0, 13, 9, 14, 11, 1)
	var mic := _node(room, "res://scripts/props/item_pickup.gd", "MicStand", Vector2(17 * T + 12, GY), Area2D)
	mic.set("item", load("res://resources/items/mic_stand.tres"))
	_solid(room, 0, 19, 11, 19, 11, 1)           # rat pen walls (1 tile: everyone hops them)
	_solid(room, 0, 27, 11, 27, 11, 1)
	_node(room, "res://scripts/enemies/rat.gd", "PenRat", Vector2(23 * T, GY), CharacterBody2D)


func _joep(room: Node2D) -> void:
	_sign(room, 30 * T, 120, "JOEP", "A (J): hack (stand still a second).\nB (K): boost a mate within 3 tiles.\nDouble jump, wall jump, and he crawls\n(hold down) where nobody else fits.")
	var panel := _node(room, "res://scripts/props/switch_panel.gd", "HackPanel", Vector2(40 * T + 12, GY), Area2D)
	panel.set("kind", 1)
	panel.set("targets", _paths(["../JoepGate"]))
	_solid(room, 0, 44, 0, 44, 5, 0)             # the gate's frame: no way over
	var gate := _node(room, "res://scripts/props/gate.gd", "JoepGate", Vector2(44 * T + 12, GY), StaticBody2D)
	gate.set("size", Vector2(24, 144))
	_solid(room, 0, 48, 7, 50, 7, 2)             # 5 tiles up: the double jump
	_node(room, "res://scripts/props/item_pickup.gd", "ShelfBeer", Vector2(49 * T + 12, 7 * T), Area2D)
	_solid(room, 0, 54, 10, 56, 10, 0)           # the low beam: Joep crawls under, the rest hop over


func _jay(room: Node2D) -> void:
	_sign(room, 60 * T, 120, "JAY", "A or B (J / K): slap, 3 tiles: glass, thin\nwalls, enemies. Hold K and switch away: armed\n(Four + Slap). Pushes heavy cases (Power 4).")
	var glass := _node(room, "res://scripts/props/breakable.gd", "GlassWall", Vector2(64 * T + 12, GY), StaticBody2D)
	glass.set("substance", 0)
	glass.set("size", Vector2(24, 72))
	_solid(room, 0, 64, 0, 64, 8, 0)
	var wall := _node(room, "res://scripts/props/breakable.gd", "ThinWall", Vector2(69 * T + 12, GY), StaticBody2D)
	wall.set("substance", 1)
	wall.set("size", Vector2(24, 72))
	_solid(room, 0, 69, 0, 69, 8, 0)
	_node(room, "res://scripts/props/flight_case.gd", "FlightCase", Vector2(73 * T, GY), CharacterBody2D)
	_solid(room, 0, 78, 9, 88, 11, 1)            # the 3-tile ledge (the case as a step)


func _germ(room: Node2D) -> void:
	_sign(room, 90 * T, 120, "THE GERM", "A (J): punch (the third hit's harder).\nB (K): stomp: cracked floors, everyone near.\nHold down: guard. A thick wall needs\nFour + Slap with Jay, or Joep's boost.")
	var crates := _node(room, "res://scripts/props/breakable.gd", "Crates", Vector2(94 * T + 12, GY), StaticBody2D)
	crates.set("size", Vector2(24, 72))
	_solid(room, 0, 94, 0, 94, 8, 0)
	_node(room, "res://scripts/enemies/rat.gd", "Rat1", Vector2(98 * T, GY), CharacterBody2D)
	var r2 := _node(room, "res://scripts/enemies/rat.gd", "Rat2", Vector2(101 * T, GY), CharacterBody2D)
	r2.set("start_dir", -1.0)
	var slab := _node(room, "res://scripts/props/breakable.gd", "CrackedSlab", Vector2(105.5 * T, 13 * T), StaticBody2D)
	slab.set("substance", 3)
	slab.set("size", Vector2(72, 24))
	_node(room, "res://scripts/props/item_pickup.gd", "PocketBeer", Vector2(105 * T + 12, 14 * T), Area2D)
	_solid(room, 0, 104, 14, 106, 14, 0)         # the pocket's floor, 2 tiles down
	var thick := _node(room, "res://scripts/props/breakable.gd", "ThickWall", Vector2(112 * T + 12, GY), StaticBody2D)
	thick.set("substance", 4)
	thick.set("size", Vector2(24, 144))
	_solid(room, 0, 112, 0, 112, 5, 0)


func _nikki(room: Node2D) -> void:
	_sign(room, 116 * T, 120, "NIKKI", "A (J): poke, 10 tiles (arrows aim).\nB (K): a bridge of notes, 6 tiles (up/down:\na step). Switch away: it keeps playing.")
	var spikes := _node(room, "res://scripts/props/hazard.gd", "PitSpikes", Vector2(127 * T, 14.5 * T), Area2D)
	spikes.set("width", 6.0 * T)
	var rope := _node(room, SC + "poke_target.gd", "GateRope", Vector2(140 * T + 12, 6 * T), Node2D)
	rope.set("label", "rope")
	rope.set("targets", _paths(["../NikkiGate"]))
	_solid(room, 0, 144, 0, 144, 5, 0)
	var gate := _node(room, "res://scripts/props/gate.gd", "NikkiGate", Vector2(144 * T + 12, GY), StaticBody2D)
	gate.set("size", Vector2(24, 144))


func _geoff(room: Node2D) -> void:
	_sign(room, 150 * T, 120, "GEOFF", "A (J): talk them round: bouncers, security,\nsound guys, staff doors. Not rats.\nB (K): hold, let go: the Showstopper.\nAnd Geoff buys cheaper.")
	_node(room, "res://scripts/enemies/rat.gd", "Rat", Vector2(160 * T, GY), CharacterBody2D)
	_human(room, "Bouncer", 168, "Bouncer", "Members only, mate.", "Alright Geoff... go on.", false)
	_human(room, "Security", 174, "Security", "Move along.", "...fine. Quick, though.", true)
	_human(room, "SoundGuy", 179, "Sound guy", "Don't touch my desk!", "Geoff! Love your work. Go on.", false)
	var crowd := _node(room, SC + "crowd_blocker.gd", "Crowd", Vector2(180 * T, 9 * T), Area2D)
	crowd.set("size", Vector2(4 * T, 3 * T))
	crowd.set("sets_flag", &"hall_crowd")
	var jar := _node(room, "res://scripts/props/coin_pickup.gd", "TipJar", Vector2(186 * T, GY), Area2D)
	jar.set("coins", 20)
	_node(room, "res://scripts/props/vendor.gd", "Bar", Vector2(189 * T, GY), Area2D)
	var staff := _door(room, "StaffDoor", Vector2(192 * T, GY), "../../GreenRoom/FromHall")
	staff.set("locked", true)
	staff.set("charm_lock", true)
	var exit := _node(room, "res://scripts/levels/door.gd", "Exit", Vector2(197 * T, GY), Area2D)
	exit.set("target_scene", "res://scenes/world/world_map.tscn")
	exit.set("target_spawn", &"StudioDoor")


func _green_room(room: Node2D) -> void:
	var ox := GREEN_X
	_sign(room, ox + 100, 150, "GREEN ROOM", "Staff only. Free beer for the charming.")
	_door(room, "FromHall", Vector2(ox + 60, GY), "../../Hall/StaffDoor")
	_node(room, "res://scripts/props/item_pickup.gd", "Beer1", Vector2(ox + 260, GY), Area2D)
	_node(room, "res://scripts/props/item_pickup.gd", "Beer2", Vector2(ox + 300, GY), Area2D)
	_human(room, "Manager", (ox + 400) / T, "Manager", "Who let you in here?", "Geoff, darling! Help yourself.", false)


# --- helpers ------------------------------------------------------------------

## A room `cols` tiles wide at x `ox`: floor (minus the `pits` column ranges),
## side walls, camera bounds and the back wall art.
func _room(rooms: Node, backs: Node, room_name: String, ox: int, cols: int, pits: Array) -> Node2D:
	var art := Node2D.new()
	art.set_script(load("res://scripts/base/base_room_art.gd"))
	art.position = Vector2(ox, 0)
	art.set("size", Vector2(cols * T, 360))
	_add(backs, art, room_name + "Wall")
	var room := Node2D.new()
	room.set_script(load("res://scripts/levels/room.gd"))
	room.set("bounds", Rect2i(ox, 0, cols * T, 360))
	_add(rooms, room, room_name)
	var c := 0
	while c < cols:                             # floor runs between the pits
		var c1 := c
		while c1 + 1 < cols and not _in_pit(c1 + 1, pits):
			c1 += 1
		if not _in_pit(c, pits):
			_solid(room, ox, c, 12, c1, 14, 0)
		c = c1 + 1
		while c < cols and _in_pit(c, pits):
			c += 1
	_solid(room, ox, 0, 0, 0, 11, 0)
	_solid(room, ox, cols - 1, 0, cols - 1, 11, 0)
	return room


func _in_pit(c: int, pits: Array) -> bool:
	for p in pits:
		if c >= p[0] and c <= p[1]:
			return true
	return false


func _human(room: Node, node_name: String, col: int, role: String, refusal: String, agreement: String, distractible: bool) -> void:
	var h := _node(room, "res://scripts/enemies/bouncer.gd", node_name, Vector2(col * T, GY), Area2D)
	h.set("role", role)
	h.set("refusal", refusal)
	h.set("agreement", agreement)
	h.set("distractible", distractible)
	if distractible:
		h.set("tint", Color(0.28, 0.32, 0.42))


## Solid tiles from (c0, r0) to (c1, r1) (room-relative columns) + how they look.
func _solid(room: Node2D, ox: int, c0: int, r0: int, c1: int, r1: int, style: int) -> void:
	var base := ox / T
	for c in range(c0, c1 + 1):
		for r in range(r0, r1 + 1):
			tm.set_cell(Vector2i(base + c, r), 0, Vector2i(12, 0))
	var b := Node2D.new()
	b.set_script(load("res://scripts/venue/venue_block.gd"))
	b.position = Vector2(ox + c0 * T, r0 * T)
	b.set("size", Vector2((c1 - c0 + 1) * T, (r1 - r0 + 1) * T))
	b.set("style", style)
	_add(room, b, "Block%d_%d" % [base + c0, r0])


func _node(parent: Node, script: String, node_name: String, pos: Vector2, type) -> Node:
	var n: Node = type.new()
	n.set_script(load(script))
	n.position = pos
	return _add(parent, n, node_name)


func _marker(parent: Node, node_name: String, pos: Vector2) -> void:
	var m := Marker2D.new()
	m.position = pos
	_add(parent, m, node_name)


func _door(room: Node, node_name: String, pos: Vector2, target: String) -> Node:
	var d := _node(room, "res://scripts/levels/door.gd", node_name, pos, Area2D)
	d.set("target_door", NodePath(target))
	return d


func _sign(room: Node, x: float, y: float, title: String, hint: String) -> void:
	var s := _node(room, "res://scripts/venue/venue_sign.gd", "Sign" + title.replace(" ", ""), Vector2(x, y), Node2D)
	s.set("title", title)
	s.set("hint", hint)


func _dev_hint() -> void:
	var layer := CanvasLayer.new()
	_add(scene, layer, "DevHint")
	var l := Label.new()
	l.position = Vector2(8, 344)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 3)
	l.text = "Move: arrows/WASD  Space: jump  J: attack (A)  K: special (B)  L: instrument  E: door/talk  R/T/F/V: item  1-5/Tab: switch  G: gather  Esc: pause"
	_add(layer, l, "Hint")


func _paths(list: Array) -> Array[NodePath]:
	var out: Array[NodePath] = []
	for p in list:
		out.append(NodePath(p))
	return out


func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node, true)
	node.owner = scene
	return node
