extends SceneTree
## One-off (2026-12-11), kept for the record: rebuilds scenes/levels/storage.tscn
## for skills v3 (chapter A, "the gear": the four of them, Geoff's still lost).
## Replaces 2026_12_10_make_storage.gd + the story swap + the six-tile gap.
##   DOCK      the yard: the van backed up to the loading bay, Geordie by it.
##             The goods lift is dead: Joep hacks it (A, hold still).
##   FLOOR2    the corridor of storage units (40 tiles):
##             a stud wall (Jay's slap) -> the fire shutter: it only stays up
##             while someone heavy (Jay or the Germ) stands on its plate; Joep
##             slips under and hacks the shutter motor on the far side, which
##             jams it open for everyone -> 6 tiles of broken floor (Nikki's
##             Riff bridge, held while the others cross) -> a cracked floor
##             over Beth's hidden room (the Germ stomps through) -> a high
##             shelf with a beer (Joep's double jump).
##   BETHROOM  Beth, counting t-shirts: the key to unit 13. Optional: a
##             Monster up on the shelf (Joep), for Geordie.
##   UNIT      unit 13, crammed: everyone digs out their own instrument.
##             Joep's keys on the top shelf (double jump), the Germ's drums
##             under a cracked floor (stomp), Nikki's guitar in a cage (poke
##             the release pin), Jay's bass behind a thick wall (Joep boosts
##             Jay's slap, or Four + Slap).
## Back down to the van with them (VanDock), all together to Geordie, and off.
## Run: godot --headless --path . --script res://tools/scene_edits/2026_12_11_make_storage_v3.gd
const PATH := "res://scenes/levels/storage.tscn"
const T := 24
const GY := 288.0
const COLS := 24
const STEP := 1200                          # room spacing (x)
const F2 := 40                              # the second floor is a long corridor (40 tiles)
const P_SC := "res://scripts/props/soundcheck/"

enum S { CONCRETE, WOOD, STEEL, STAGE, HIDDEN, MAHOGANY, STAIR, MOSAIC, CARPET, BOARDS }

var scene: Node2D
var tm: TileMapLayer


func _initialize() -> void:
	scene = Node2D.new()
	scene.name = "Storage"
	scene.set_script(load("res://scripts/levels/level.gd"))
	var backs := _add(scene, Node2D.new(), "Backdrops")
	tm = TileMapLayer.new()
	tm.tile_set = load("res://resources/tiles/amwoods_tileset.tres")
	tm.visible = false
	_add(scene, tm, "Ground")
	var rooms := _add(scene, Node2D.new(), "Rooms")
	_dock(_room(rooms, backs, "Dock", 0))
	_floor2(_room(rooms, backs, "Floor2", STEP, [[0, 20], [27, 30], [33, F2 - 1]], F2, 360))
	_beth(_room(rooms, backs, "BethRoom", STEP * 2))
	_unit(_room(rooms, backs, "Unit", STEP * 3, [[0, 10], [13, COLS - 1]], COLS, 360))
	scene.set("start_room", NodePath("Rooms/Dock"))
	scene.set("start_spawn", NodePath("Rooms/Dock/FromGate"))
	scene.set("party_only", false)          # the whole band loads the van
	scene.set("hide_missing", true)         # Geoff's still lost
	scene.set("hide_missing", true)
	scene.set("music", &"level_tense")
	_add(scene, load("res://scenes/characters/band.tscn").instantiate(), "Band")
	_add(scene, load("res://scenes/ui/hud.tscn").instantiate(), "HUD")
	_add(scene, load("res://scenes/ui/debug_overlay.tscn").instantiate(), "DebugOverlay")
	var ps := PackedScene.new()
	var err := ps.pack(scene)
	if err == OK:
		err = ResourceSaver.save(ps, PATH)
	print("saved %s: %s" % [PATH, error_string(err)])
	scene.free()
	quit(0 if err == OK else 1)


# --- rooms --------------------------------------------------------------------

func _dock(room: Node2D) -> void:
	var ox := 0
	var dock := _node(room, "res://scripts/story/van_dock.gd", "VanDock", Vector2(ox + 100, GY), Area2D)
	dock.set("geordie", NodePath("../Geordie"))
	dock.set("garage_sign", NodePath("../GarageSign"))
	var g := _node(room, "res://scripts/story/level_npc.gd", "Geordie", Vector2(ox + 228, GY), Area2D)
	g.set("speaker", "Geordie")
	g.set("frames", load("res://assets/sprites/characters/npc_geordie/npc_geordie_frames.tres"))
	g.set("face_left", true)
	g.set("dock", NodePath("../VanDock"))
	g.set("wants_item", &"monster_can")
	g.set("thanks_line", "A Monster! You absolute legend. Here, for the petrol.")
	g.set("reward_coins", 25)
	var from := _door(room, "FromGate", Vector2(ox + 276, GY), "")
	from.set("target_scene", "res://scenes/world/world_map.tscn")
	from.set("target_spawn", &"StorageGate")
	_sign(room, ox + 330, 150, "LOADING BAY", "The goods lift is dead: Joep hacks it (A).\nOur instruments are in unit 13, upstairs.\nOne each, into the back of the van.")
	var garage := _node(room, "res://scripts/venue/venue_sign.gd", "GarageSign", Vector2(ox + 150, 120), Node2D)
	garage.set("title", "THE GARAGE")
	garage.set("hint", "Coming soon: paint and upgrade\nthe van, unlock new instruments.")
	_solid(room, ox, 13, 11, COLS - 2, 11, S.STEEL)   # the loading dock, a step up
	var lift := _door(room, "ToFloor2", Vector2(ox + 21 * T + 12, 11 * T), "../../Floor2/FromLift")
	lift.set("locked", true)
	lift.set("hack_lock", true)
	_node(room, "res://scripts/enemies/rat.gd", "Rat", Vector2(ox + 17 * T, 11 * T), CharacterBody2D)


func _floor2(room: Node2D) -> void:
	var ox := STEP
	_door(room, "FromLift", Vector2(ox + 60, GY), "../../Dock/ToFloor2")
	_sign(room, ox + 200, 140, "SECOND FLOOR", "Stud wall: Jay (A).\nFire shutter: someone heavy on the plate,\nJoep hacks its motor on the other side.\nBroken floor: Nikki's bridge (K).")
	var unit := _door(room, "UnitDoor", Vector2(ox + 5 * T + 12, GY), "../../Unit/FromCorridor")
	unit.set("locked", true)
	unit.set("key_id", &"storage_key")
	_sign(room, ox + 5 * T + 12, 196, "UNIT 13", "")
	# The stud wall: Jay's slap.
	_solid(room, ox, 9, 0, 9, 7, S.CONCRETE)
	var wall := _node(room, "res://scripts/props/breakable.gd", "StudWall", Vector2(ox + 9 * T + 12, GY), StaticBody2D)
	wall.set("substance", 1)
	wall.set("size", Vector2(24, 96))
	# The fire shutter: held up by the plate, jammed open by Joep's hack.
	var plate := _node(room, P_SC + "pressure_plate.gd", "ShutterPlate", Vector2(ox + 13 * T + 12, GY), Area2D)
	plate.set("min_power", 4)
	plate.set("width", 48.0)
	plate.set("targets", _paths(["../Shutter"]))
	_solid(room, ox, 16, 0, 16, 5, S.STEEL)
	var shutter := _node(room, "res://scripts/props/gate.gd", "Shutter", Vector2(ox + 16 * T + 12, GY), StaticBody2D)
	shutter.set("size", Vector2(24, 144))
	shutter.set("open_flag", &"shutter_jammed")
	var motor := _node(room, "res://scripts/props/switch_panel.gd", "ShutterMotor", Vector2(ox + 18 * T + 12, GY), Area2D)
	motor.set("kind", 1)
	motor.set("sets_flag", &"shutter_jammed")
	# The broken floor: columns 21-26 (6 tiles), more than any jump.
	var rat := _node(room, "res://scripts/enemies/rat.gd", "Rat", Vector2(ox + 29 * T, GY), CharacterBody2D)
	rat.set("start_dir", -1.0)
	# Beth's hidden room is under the cracked floor (columns 31-32): the Germ.
	var crack := _node(room, "res://scripts/props/breakable.gd", "CrackedFloor", Vector2(ox + 32 * T, GY + T), StaticBody2D)
	crack.set("substance", 3)
	crack.set("size", Vector2(48, 24))
	_solid(room, ox, 30, 13, 30, 13, S.CONCRETE)   # the pocket's sides
	_solid(room, ox, 33, 13, 33, 13, S.CONCRETE)
	_solid(room, ox, 30, 14, 33, 14, S.CONCRETE)   # its floor, 2 tiles down
	_door(room, "ToBeth", Vector2(ox + 32 * T, 14 * T), "../../BethRoom/FromHatch")
	# A high shelf (5 tiles): Joep's double jump.
	_solid(room, ox, 36, 7, 38, 7, S.WOOD)
	var beer := _node(room, "res://scripts/props/item_pickup.gd", "ShelfBeer", Vector2(ox + 37 * T + 12, 7 * T), Area2D)
	beer.set("item", load("res://resources/items/beer.tres"))


func _beth(room: Node2D) -> void:
	var ox := STEP * 2
	_door(room, "FromHatch", Vector2(ox + 60, GY), "../../Floor2/ToBeth")
	_sign(room, ox + 130, 150, "MERCH", "Beth counts the t-shirts.\nShe has the key to unit 13.\nA Monster up on the shelf: Joep.")
	var beth := _node(room, "res://scripts/story/level_npc.gd", "Beth", Vector2(ox + 300, GY), Area2D)
	beth.set("speaker", "Beth")
	beth.set("tint", Color(0.95, 0.72, 0.62))
	beth.set("face_left", true)
	beth.set("counting", true)
	beth.set("gives_item", load("res://resources/items/storage_key.tres"))
	beth.set("given_flag", &"beth_key")
	beth.set("given_line", "...three hundred and- oh! Hi! The key to 13? Here, love.")
	beth.set("lines", PackedStringArray(["Shh, I'm counting. ...where was I?",
		"Merch table at the gig? I'll be there!"]))
	_solid(room, ox, 13, 10, 16, 11, S.BOARDS)     # boxes of t-shirts
	_solid(room, ox, 18, 8, 21, 8, S.WOOD)         # the shelf
	var can := _node(room, "res://scripts/props/item_pickup.gd", "Monster", Vector2(ox + 20 * T, 8 * T), Area2D)
	can.set("item", load("res://resources/items/monster_can.tres"))


func _unit(room: Node2D) -> void:
	var ox := STEP * 3
	_door(room, "FromCorridor", Vector2(ox + 60, GY), "../../Floor2/UnitDoor")
	_sign(room, ox + 100, 130, "UNIT 13", "Dig out your own instrument:\nkeys up top, drums under the floor,\nguitar in the cage, bass behind the wall.\nThen down to the van in the yard.")
	# Joep's keys on the top shelf (5 tiles).
	_solid(room, ox, 6, 7, 8, 7, S.WOOD)
	_case(room, "joep", "keys_case", Vector2(ox + 7 * T + 12, 7 * T))
	# The Germ's drums under the cracked floor (columns 11-12).
	var crack := _node(room, "res://scripts/props/breakable.gd", "CrackedFloor", Vector2(ox + 12 * T, GY + T), StaticBody2D)
	crack.set("substance", 3)
	crack.set("size", Vector2(48, 24))
	_solid(room, ox, 10, 13, 10, 13, S.CONCRETE)
	_solid(room, ox, 13, 13, 13, 13, S.CONCRETE)
	_solid(room, ox, 10, 14, 13, 14, S.CONCRETE)
	_case(room, "germ", "drum_case", Vector2(ox + 12 * T, 14 * T))
	# Nikki's guitar in a cage: poke the release pin.
	_solid(room, ox, 15, 0, 15, 7, S.STEEL)
	var cage := _node(room, "res://scripts/props/gate.gd", "Cage", Vector2(ox + 15 * T + 12, GY), StaticBody2D)
	cage.set("size", Vector2(24, 96))
	var cord := _node(room, P_SC + "poke_target.gd", "CagePin", Vector2(ox + 14 * T + 4, GY - 12), Node2D)
	cord.set("label", "pin")
	cord.set("targets", _paths(["../Cage"]))
	_case(room, "nikki", "guitar_case", Vector2(ox + 17 * T + 12, GY))
	# Jay's bass behind a thick wall: a boosted slap, or Four + Slap.
	_solid(room, ox, 19, 0, 19, 7, S.CONCRETE)
	var thick := _node(room, "res://scripts/props/breakable.gd", "ThickWall", Vector2(ox + 19 * T + 12, GY), StaticBody2D)
	thick.set("substance", 4)
	thick.set("size", Vector2(24, 96))
	_case(room, "jay", "bass_case", Vector2(ox + 21 * T + 12, GY))


func _case(room: Node, id: String, item: String, pos: Vector2) -> void:
	var p := _node(room, "res://scripts/story/instrument_pickup.gd", "Case_" + id, pos, Area2D)
	p.set("item", load("res://resources/items/%s.tres" % item))


func _paths(a: Array) -> Array[NodePath]:
	var out: Array[NodePath] = []
	for x in a:
		out.append(NodePath(x))
	return out


# --- helpers ------------------------------------------------------------------

## A room at x `ox`: brick storage wall behind, concrete floor (in `floor`
## spans of columns, default the whole width), side walls, camera bounds.
func _room(rooms: Node, backs: Node, room_name: String, ox: int, floor := [[0, COLS - 1]], cols := COLS, height := 312) -> Node2D:
	var a := Node2D.new()
	a.set_script(load("res://scripts/base/base_room_art.gd"))
	a.position = Vector2(ox, 0)
	a.set("size", Vector2(cols * T, height))
	a.set("floor_y", GY)
	_add(backs, a, room_name + "Wall")
	var room := Node2D.new()
	room.set_script(load("res://scripts/levels/room.gd"))
	room.set("bounds", Rect2i(ox, 0, cols * T, height))
	_add(rooms, room, room_name)
	for span: Array in floor:
		_solid(room, ox, span[0], 12, span[1], 12, S.CONCRETE)
	_solid(room, ox, 0, 0, 0, 11, S.CONCRETE)
	_solid(room, ox, cols - 1, 0, cols - 1, 11, S.CONCRETE)
	return room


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


func _door(room: Node, node_name: String, pos: Vector2, target: String) -> Node:
	var d := _node(room, "res://scripts/levels/door.gd", node_name, pos, Area2D)
	if target != "":
		d.set("target_door", NodePath(target))
	return d


func _sign(room: Node, x: float, y: float, title: String, hint: String) -> void:
	var s := _node(room, "res://scripts/venue/venue_sign.gd", "Sign", Vector2(x, y), Node2D)
	s.set("title", title)
	s.set("hint", hint)


func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node, true)
	node.owner = scene
	return node
