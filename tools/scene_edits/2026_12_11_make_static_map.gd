extends SceneTree
## One-off (2026-12-11), kept for the record: builds scenes/world/static_map.tscn,
## the Static's overworld. Same view as the city's world map (sky, the far
## side, the road the band walks, a mirror of water below), its colours from
## the user's references ("Static overworld map1/2", docs/art-style.md §3b),
## drawn by SpriteCook (StaticScenery, preset "map"). One long room: the van
## and Geordie where the static dropped them (west), the road east past the
## eye in the sea, the transmitter tower at the end; its doorway is the way
## into Sync Signal (Room 1, by the van: Geordie drives it round).
## Run: godot --headless --path . --script res://tools/scene_edits/2026_12_11_make_static_map.gd
## It overwrites the map: after that, edit it in the editor.

const PATH := "res://scenes/world/static_map.tscn"
const T := 24
const COLS := 200                           # 4800 px: a walk
const ROWS := 15
const FLOOR_ROW := 9                        # the road's walking line: y 216
const SYNC_SIGNAL := "res://scenes/levels/sync_signal.tscn"

var scene: Node2D
var tm: TileMapLayer
var room: Node2D


func _initialize() -> void:
	scene = Node2D.new()
	scene.name = "StaticMap"
	scene.set_script(load("res://scripts/levels/level.gd"))
	var w := COLS * T
	var art := Node2D.new()
	art.set_script(load("res://scripts/fx/static_scenery.gd"))
	art.set("rect", Rect2(0, 0, w, ROWS * T))
	art.set("preset", &"map")
	_add(scene, art, "Scenery")
	tm = TileMapLayer.new()
	tm.tile_set = load("res://resources/tiles/amwoods_tileset.tres")
	tm.visible = false
	_add(scene, tm, "Ground")
	for c in COLS:
		for r in range(FLOOR_ROW, ROWS):
			tm.set_cell(Vector2i(c, r), 0, Vector2i(12, 0))
	for r in FLOOR_ROW:                     # the ends: the void (west), the tower's foot (east)
		tm.set_cell(Vector2i(0, r), 0, Vector2i(12, 0))
		tm.set_cell(Vector2i(COLS - 1, r), 0, Vector2i(12, 0))
	var rooms := _add(scene, Node2D.new(), "Rooms")
	room = Node2D.new()
	room.set_script(load("res://scripts/levels/room.gd"))
	room.set("bounds", Rect2i(0, 0, w, ROWS * T))
	_add(rooms, room, "Road")
	var floor_y := FLOOR_ROW * T
	var van := _obj("res://scripts/props/static/static_van.gd", "Van", Vector2(150, floor_y), Node2D)
	van.z_index = -1
	_obj("res://scripts/story/level_npc.gd", "Geordie", Vector2(236, floor_y), Area2D, {"speaker": "Geordie",
		"frames": load("res://assets/sprites/characters/npc_geordie/npc_geordie_frames.tres"), "face_left": false,
		"lines": PackedStringArray(["Engine's fine. Radio's dead. The road's the only thing out here that goes anywhere.",
			"See the tower at the end? That's where the signal comes from. Walk it, I'll bring the van round.",
			"And don't look at the eye in the water. It looks back."])})
	var start := Marker2D.new()
	start.position = Vector2(320, floor_y)
	_add(room, start, "Start")
	var door_x := w - 240.0 + StaticSceneryPresets.MAP_TOWER_DOOR.x
	_obj("res://scripts/levels/door.gd", "TowerDoor", Vector2(door_x, floor_y), Area2D, {"target_scene": SYNC_SIGNAL,
		"set_flag": &"static_map_walked", "draw_frame": false})
	var water := ColorRect.new()
	water.set_script(load("res://scripts/fx/static_water.gd"))
	water.position = Vector2(0, StaticSceneryPresets.MAP_WATER)
	water.size = Vector2(w, ROWS * T - StaticSceneryPresets.MAP_WATER)
	water.z_index = 30                      # after the band: the mirror shows them
	_add(scene, water, "Water")
	scene.set("start_room", NodePath("Rooms/Road"))
	scene.set("start_spawn", NodePath("Rooms/Road/Start"))
	scene.set("party_only", false)
	scene.set("music", &"static_ambient")
	scene.set("camera_zoom", Vector2.ONE)   # the city map's wide shot (levels are 2x)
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


func _obj(script: String, node_name: String, pos: Vector2, type, props := {}) -> Node:
	var n: Node = type.new()
	n.set_script(load(script))
	n.position = pos
	for k: String in props:
		n.set(k, props[k])
	return _add(room, n, node_name)


func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node, true)
	node.owner = scene
	return node
