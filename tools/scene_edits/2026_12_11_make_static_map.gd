extends SceneTree
## One-off (2026-12-11), kept for the record: builds scenes/world/static_map.tscn,
## the Static's overworld. Same view as the city's world map (sky, the far
## side, the road the band walks, a mirror of water below), its colours from
## the user's references ("Static overworld map1/2", docs/art-style.md §3b),
## drawn by SpriteCook (StaticScenery, preset "map"). One long room (9,600 px,
## doubled to the west 2026-12-12): the arrival (StaticArrival) drives the van
## in from the west until it breaks down at VAN_X; the band gets out there,
## Geordy stays at the bonnet; the road east past the eye in the sea, the
## transmitter tower at the end; its doorway is the way into Sync Signal
## (Room 1, by the van: Geordy got it going and drove it round).
## 2026-12-13: the road goes on east of the tower to 18,000 px for Chapter D
## (docs/plan-lost-cats-basecamp.md): the camp (Basecamp, `Camp`) round the
## Satellite Desk at CAMP_X, its plots, piles, rifts, fragments and Static
## Sally's booth. Before Chapter D the camp frees itself and the east wall at
## the tower stays (the road ends there, as before).
## 2026-12-13 (later): the map is 28,800 px, cut into ten zones (StaticStrip),
## each with its own ground and backdrop; the water comes up to the ground's
## front edge (StaticSceneryPresets.MAP_WATER); a few piles and a fragment
## out in the new zones east of the booth (the salt flats, the wire forest,
## the drowned town).
## Run: godot --headless --path . --script res://tools/scene_edits/2026_12_11_make_static_map.gd
## It overwrites the map: after that, edit it in the editor.

const PATH := "res://scenes/world/static_map.tscn"
const T := 24
const COLS := 1200                          # 28,800 px: the van crawls the west part, the band walks to the tower (9,600), Chapter D goes on east
const VAN_X := 2000.0                       # where the van breaks down (the arrival drives it here)
const ROWS := 15
const FLOOR_ROW := 9                        # the road's walking line: y 216
const SYNC_SIGNAL := "res://scenes/levels/sync_signal.tscn"
const TOWER_END := 9600.0                   # the tower's east side: the road ended here before Chapter D
const CAMP_X := 12600.0                     # the Satellite Desk
const SALLY_X := 17200.0                    # Static Sally's booth
const CAMP := "res://assets/static/camp/"
## [kind, x from the Desk] (BuildPlot): what can be built where
const PLOTS := [["vanbay", -260.0], ["lance", -400.0], ["antenna", -330.0], ["antenna", -135.0], ["cot", -80.0],
	["cot", 75.0], ["bench", 125.0], ["antenna", 215.0], ["lance", 330.0]]
## [kind, x from the Desk] (ScrapPile)
const PILES := [["scrap2", -1450.0], ["wire", -880.0], ["scrap", -620.0], ["scrap2", 560.0], ["tubes", 840.0],
	["scrap", 1500.0], ["wire", 2300.0], ["tubes", 3400.0],
	["scrap2", 7400.0], ["tubes", 10900.0], ["wire", 11600.0], ["scrap", 14300.0]]   # (the salt flats, the wire forest, the drowned town)
const FRAGMENTS := [-2100.0, 1750.0, 3000.0, 8600.0, 15600.0]
const RIFT := 1000.0                        # px each side of the Desk
const SALLY_LINES := ["...kssh... is someone out there? Hello? Can you hear me?",
	"My booth's wiring is fried. I'm stuck in the loop, love!",
	"Rewire that panel and get me out of here. You look like a man who knows his wires."]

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
	art.set("base_view", StaticSceneryPresets.MAP_VIEW)   # zoom crops one fixed picture
	var over := StaticSceneryPresets.MAP_OVERSCAN
	art.set("overscan", Vector2(over, over))
	_add(scene, art, "Scenery")
	tm = TileMapLayer.new()
	tm.tile_set = load("res://resources/tiles/amwoods_tileset.tres")
	tm.visible = false
	_add(scene, tm, "Ground")
	for c in COLS:
		for r in range(FLOOR_ROW, ROWS):
			tm.set_cell(Vector2i(c, r), 0, Vector2i(12, 0))
	for r in FLOOR_ROW:                     # the ends: the void (west), the end of the road (east)
		tm.set_cell(Vector2i(0, r), 0, Vector2i(12, 0))
		tm.set_cell(Vector2i(COLS - 1, r), 0, Vector2i(12, 0))
	var rooms := _add(scene, Node2D.new(), "Rooms")
	room = Node2D.new()
	room.set_script(load("res://scripts/levels/room.gd"))
	room.set("bounds", Rect2i(0, -int(over), w, ROWS * T + 2 * int(over)))   # the camera may see the overscan
	_add(rooms, room, "Road")
	var floor_y := FLOOR_ROW * T
	var van := _obj("res://scripts/props/static/static_van.gd", "Van", Vector2(VAN_X, floor_y), Node2D, {"broken": true, "lights": false})
	# (z 0: after the scenery, which is the scene's first child; before the band)
	var arrival := load("res://scripts/story/static_arrival.gd")
	_obj("res://scripts/story/level_npc.gd", "Geordie", Vector2(VAN_X + arrival.GEORDIE_AT, floor_y), Area2D, {"speaker": "Geordy",
		"frames": load("res://assets/sprites/characters/npc_geordie/npc_geordie_frames.tres"), "face_left": true,
		"lines": PackedStringArray(arrival.FIX_LINES)})
	# the frequency gun, in the road just ahead of the van (for now: "we'll find it somewhere")
	_obj("res://scripts/props/item_pickup.gd", "FreqGun", Vector2(VAN_X + 150.0, floor_y), Area2D,
		{"item": load("res://resources/items/freq_gun.tres")})
	var start := Marker2D.new()
	start.position = Vector2(VAN_X + 80.0, floor_y)
	_add(room, start, "Start")
	var door_x := StaticSceneryPresets.MAP_TOWER_X + StaticSceneryPresets.MAP_TOWER_DOOR.x
	_obj("res://scripts/levels/door.gd", "TowerDoor", Vector2(door_x, floor_y), Area2D, {"target_scene": SYNC_SIGNAL,
		"set_flag": &"static_map_walked", "draw_frame": false})
	# before Chapter D the road ends at the tower (the camp frees this in D)
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	var ws := CollisionShape2D.new()
	ws.shape = RectangleShape2D.new()
	(ws.shape as RectangleShape2D).size = Vector2(T, floor_y + over)
	ws.position = Vector2(T / 2.0, (floor_y - over) / 2.0)
	wall.position = Vector2(TOWER_END, 0)
	_add(room, wall, "EastWall")
	_add(wall, ws, "Shape")
	_camp(floor_y, door_x)
	var water := ColorRect.new()
	water.set_script(load("res://scripts/fx/static_water.gd"))
	water.position = Vector2(0, StaticSceneryPresets.MAP_WATER)
	water.size = Vector2(w, ROWS * T + over - StaticSceneryPresets.MAP_WATER)
	water.z_index = 30                      # after the band: the mirror shows them
	_add(scene, water, "Water")
	scene.set("start_room", NodePath("Rooms/Road"))
	scene.set("start_spawn", NodePath("Rooms/Road/Start"))
	scene.set("party_only", false)
	scene.set("music", &"static_ambient")
	scene.set("camera_zoom", Vector2.ONE)   # the city map's wide shot (levels are 2x)
	scene.set("camera_fixed_y", ROWS * T / 2.0)   # one picture: the view's middle stays at y 180
	scene.set("camera_min_zoom", 0.8)       # the pause menu's 50% / 65% stay at 80% here (the picture ends past that)
	_add(scene, load("res://scenes/characters/band.tscn").instantiate(), "Band")
	var intro := Node.new()
	intro.set_script(arrival)
	intro.set("van", NodePath("../Rooms/Road/Van"))
	intro.set("geordie", NodePath("../Rooms/Road/Geordie"))
	_add(scene, intro, "Arrival")
	_add(scene, load("res://scenes/ui/hud.tscn").instantiate(), "HUD")
	_add(scene, load("res://scenes/ui/debug_overlay.tscn").instantiate(), "DebugOverlay")
	var ps := PackedScene.new()
	var err := ps.pack(scene)
	if err == OK:
		err = ResourceSaver.save(ps, PATH)
	print("saved %s: %s" % [PATH, error_string(err)])
	scene.free()
	quit(0 if err == OK else 1)


func _obj(script: String, node_name: String, pos: Vector2, type, props := {}, parent: Node = null) -> Node:
	var n: Node = type.new()
	n.set_script(load(script))
	n.position = pos
	for k: String in props:
		n.set(k, props[k])
	return _add(parent if parent else room, n, node_name)


## Chapter D's camp (Basecamp), all of it under Rooms/Road/Camp.
func _camp(floor_y: float, door_x: float) -> void:
	var hide: Array[NodePath] = [NodePath("../Van"), NodePath("../Geordie"), NodePath("../FreqGun")]
	var to_camp: Array[NodePath] = [NodePath("..")]
	var camp: Node2D = _obj("res://scripts/basecamp/basecamp.gd", "Camp", Vector2.ZERO, Node2D, {
		"desk": NodePath("Desk"), "west_rift": NodePath("WestRift"), "east_rift": NodePath("EastRift"),
		"wake": NodePath("Wake"), "camp_start": NodePath("CampStart"), "east_wall": NodePath("../EastWall"),
		"road": NodePath(".."), "tower_door": NodePath("../TowerDoor"), "sally": NodePath("Sally"),
		"hide_in_d": hide,
		"road_end_before": TOWER_END, "found_x": CAMP_X - 520.0})
	var at := func(dx: float) -> Vector2: return Vector2(CAMP_X + dx, floor_y)
	for m: Array in [["Wake", Vector2(door_x + 24.0, floor_y)], ["CampStart", at.call(-40.0)]]:
		var mk := Marker2D.new()
		mk.position = m[1]
		_add(camp, mk, m[0])
	# the village: two old houses, the van with its bonnet up, somebody's tools
	_sprite(camp, "Hut", "ruin_hut.png", at.call(-500.0))
	_sprite(camp, "Shed", "ruin_shed.png", at.call(440.0))
	var n := 0
	for p: Array in PLOTS:
		if p[0] == "vanbay":
			_obj("res://scripts/basecamp/build_plot.gd", "VanBay", at.call(p[1]), Area2D, {"kind": &"vanbay"}, camp)
			_obj("res://scripts/props/static/static_van.gd", "CampVan", at.call(p[1]), Node2D,
				{"broken": false, "lights": false, "bonnet_open": true}, camp)
			_sprite(camp, "Tools", "tools.png", at.call(p[1] + 64.0))
			continue
		n += 1
		_obj("res://scripts/basecamp/build_plot.gd", "Plot%d" % n, at.call(p[1]), Area2D, {"kind": StringName(p[0])}, camp)
	_obj("res://scripts/basecamp/build_plot.gd", "Desk", at.call(0.0), Area2D, {"kind": &"desk"}, camp)
	for i in PILES.size():
		_obj("res://scripts/basecamp/scrap_pile.gd", "Pile%d" % (i + 1), at.call(PILES[i][1]), Area2D,
			{"kind": StringName(PILES[i][0])}, camp)
	for i in FRAGMENTS.size():
		_obj("res://scripts/basecamp/clear_fragment.gd", "Fragment%d" % (i + 1), at.call(FRAGMENTS[i]), Node2D, {}, camp)
	_obj("res://scripts/basecamp/static_rift.gd", "WestRift", at.call(-RIFT), Node2D, {}, camp)
	_obj("res://scripts/basecamp/static_rift.gd", "EastRift", at.call(RIFT), Node2D, {}, camp)
	# Static Sally, stuck in her booth: Joep rewires its panel (the camp is the target)
	var booth := Vector2(SALLY_X, floor_y)
	_sprite(camp, "Booth", "ruin_onair.png", booth)
	_obj("res://scripts/story/level_npc.gd", "Sally", booth + Vector2(-12, 0), Area2D, {"speaker": "Static Sally",
		"frames": load("res://assets/sprites/characters/npc_sally/npc_sally_frames.tres"), "face_left": true,
		"lines": PackedStringArray(SALLY_LINES)}, camp)
	_obj("res://scripts/props/static/signal_hack_panel.gd", "SallyPanel", booth + Vector2(-70, 0), Area2D, {
		"puzzle": load("res://resources/minigames/rewire_puzzles/sally_booth.tres"), "targets": to_camp,
		"effect_text": "Sally's free!", "mandatory": true}, camp)


## A still prop standing on the road at `pos` (its bottom at the floor).
func _sprite(parent: Node, node_name: String, file: String, pos: Vector2) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(CAMP + file)
	sp.position = pos
	sp.offset = Vector2(0, -sp.texture.get_size().y / 2.0 + 2.0)
	return _add(parent, sp, node_name)


func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node, true)
	node.owner = scene
	return node
