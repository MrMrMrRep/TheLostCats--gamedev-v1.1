extends SceneTree
## One-off (2026-12-10), kept for the record: builds scenes/levels/storage.tscn,
## the band's storage (chapter B, "loading the van"). In through the gate
## (Joep hacked its keypad on the map), every member's skill is needed:
##   DOCK      the yard: the van backed up to the loading bay, Geordie by it.
##             The goods lift up on the dock is dead: Joep hacks it (K).
##   FLOOR2    the long corridor of storage units (40 tiles): the caretaker won't let a band
##             past (Geoff talks him round), unit 13 is locked (Beth has the
##             key), pallets block the way (The Germ), the floor's broken for
##             8 tiles (Nikki's bridge), and Beth's hidden hatch is up on a
##             ledge 4 tiles high (Jay throws a mate up).
##   BETHROOM  Beth, counting t-shirts: the key to unit 13. Optional: a
##             Monster up on the shelf, for Geordie.
##   UNIT      unit 13: the five instruments, one each (InstrumentPickup).
## Back down to the van with them (VanDock), all together to Geordie, and off.
## Run: godot --headless --path . --script res://tools/scene_edits/2026_12_10_make_storage.gd
## It overwrites the level: after that, edit it in the editor.
## (2026-12-11: the caretaker and Geoff's mic case are gone from the scene:
## tools/scene_edits/2026_12_11_story_swap.py. The chapters swapped round.)

const PATH := "res://scenes/levels/storage.tscn"
const T := 24
const GY := 288.0
const COLS := 24
const STEP := 1200                          # room spacing (x)
const F2 := 40                              # the second floor is a long corridor (40 tiles)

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
	_floor2(_room(rooms, backs, "Floor2", STEP, [[0, 20], [29, F2 - 1]], F2))
	_beth(_room(rooms, backs, "BethRoom", STEP * 2))
	_unit(_room(rooms, backs, "Unit", STEP * 3))
	scene.set("start_room", NodePath("Rooms/Dock"))
	scene.set("start_spawn", NodePath("Rooms/Dock/FromGate"))
	scene.set("party_only", false)          # the whole band loads the van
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
	_sign(room, ox + 330, 150, "LOADING BAY", "The goods lift is dead: Joep hacks it (K).\nOur instruments are in unit 13, upstairs.\nOne each, into the back of the van.")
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
	_sign(room, ox + 300, 140, "SECOND FLOOR", "Caretaker: Geoff talks (K).\nPallets: The Germ (K).\nBroken floor: Nikki (K).\nBeth's hatch: Jay throws (K).")
	var care := _node(room, "res://scripts/enemies/bouncer.gd", "Caretaker", Vector2(ox + 5 * T + 12, GY), Area2D)
	care.set("role", "Caretaker")
	care.set("refusal", "Residents only up here. Who are you lot?")
	care.set("agreement", "Oh, the band! Go on then, don't scuff the floor.")
	var unit := _door(room, "UnitDoor", Vector2(ox + 7 * T + 12, GY), "../../Unit/FromCorridor")
	unit.set("locked", true)
	unit.set("key_id", &"storage_key")
	_sign(room, ox + 7 * T + 12, 196, "UNIT 13", "")
	_solid(room, ox, 11, 0, 11, 7, S.CONCRETE)     # a beam down to the pallets
	var pallets := _node(room, "res://scripts/props/breakable.gd", "Pallets", Vector2(ox + 11 * T + 12, GY), StaticBody2D)
	pallets.set("substance", 2)
	pallets.set("size", Vector2(24, 96))
	# The broken floor: columns 21-28 (8 tiles), more than any jump.
	_solid(room, ox, 33, 8, 36, 8, S.STEEL)        # the ledge, 4 tiles up
	_door(room, "ToBeth", Vector2(ox + 35 * T + 12, 8 * T), "../../BethRoom/FromHatch")
	var rat := _node(room, "res://scripts/enemies/rat.gd", "Rat", Vector2(ox + 37 * T, GY), CharacterBody2D)
	rat.set("start_dir", -1.0)


func _beth(room: Node2D) -> void:
	var ox := STEP * 2
	_door(room, "FromHatch", Vector2(ox + 60, GY), "../../Floor2/ToBeth")
	_sign(room, ox + 130, 150, "MERCH", "Beth counts the t-shirts.\nShe has the key to unit 13.")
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
	_sign(room, ox + 150, 150, "UNIT 13", "One each: walk into your own case.\nThen down to the van in the yard.")
	var ids := ["joep", "jay", "nikki", "germ", "geoff"]
	var items := ["keys_case", "bass_case", "guitar_case", "drum_case", "mic_case"]
	for i in ids.size():
		var p := _node(room, "res://scripts/story/instrument_pickup.gd", "Case_" + ids[i],
			Vector2(ox + (9 + i * 2) * T + 12, GY), Area2D)
		p.set("item", load("res://resources/items/%s.tres" % items[i]))
	_solid(room, ox, 20, 7, 22, 7, S.WOOD)         # shelves with old gear
	_solid(room, ox, 20, 10, 22, 11, S.BOARDS)


# --- helpers ------------------------------------------------------------------

## A room at x `ox`: brick storage wall behind, concrete floor (in `floor`
## spans of columns, default the whole width), side walls, camera bounds.
func _room(rooms: Node, backs: Node, room_name: String, ox: int, floor := [[0, COLS - 1]], cols := COLS) -> Node2D:
	var a := Node2D.new()
	a.set_script(load("res://scripts/base/base_room_art.gd"))
	a.position = Vector2(ox, 0)
	a.set("size", Vector2(cols * T, 312))
	a.set("floor_y", GY)
	_add(backs, a, room_name + "Wall")
	var room := Node2D.new()
	room.set_script(load("res://scripts/levels/room.gd"))
	room.set("bounds", Rect2i(ox, 0, cols * T, 312))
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
