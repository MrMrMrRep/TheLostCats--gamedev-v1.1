extends SceneTree
## Headless checks for the M8 world map (exits 1 on failure): band line,
## road blocks, Geordy's quest, bikes, van + parking, packages, coming back
## from the gig, the venue door.
## Run: Summer --headless --path . --script res://tests/test_world.gd
## Game classes stay untyped: naming them here would compile them before the
## autoloads exist in --script mode.

const EXPECTED_CHECKS := 139
const GY := 288.0
const WALK_SPEED := 180.0                   # Joep, px/s
const ACTIONS := ["move_left", "move_right", "jump", "interact"]

var failures := 0
var checks := 0
var map
var game
var audio
var router


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	audio = root.get_node("Audio")
	router = root.get_node("SceneRouter")
	map = await _load_map()

	_test_canal_kit()
	_test_red_light()
	_test_city_life()
	_test_cats()
	_test_dogs()
	_test_kids()
	_test_umbrellas()
	_test_lanes()
	_test_refine()
	await _test_zoom_walking()
	await _test_day_night()
	await _test_graphics()
	_test_birds()
	await _test_band_line()
	await _test_road_block()
	await _test_geordie_quest()
	await _test_bikes()
	await _test_van()
	await _test_package()
	await _test_return_from_gig()
	await _test_studio_door()
	await _test_storage_gate()
	await _test_venue_door()
	await _test_switch_and_party()

	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


## The canal belt from the SpriteCook kit (docs/city-layout.md §8).
func _test_canal_kit() -> void:
	var row_script = load("res://scripts/world/canal_row.gd")
	var gables: Dictionary = load("res://scripts/world/canal_kit.gd").GABLES
	var doors := [&"door_venue", &"door_studio", &"door_cafe"]
	var blocks: Array = map.get_node("Buildings").find_children("*", "", true, false).filter(func(n): return n.has_method("kit_row") and n.kit)
	var bad := []
	var flat := true
	var pieces := []                        # [world x0, world x1] of every row and landmark
	for b in blocks:
		var sp: Vector2 = b.kit_span()
		var row: Array = b.kit_row()
		var a := int(round((sp.x - b.global_position.x) * 2.0))
		var e := int(round((sp.y - b.global_position.x) * 2.0))
		if e <= a:
			continue
		pieces.append(sp)
		if not b.kit or row.is_empty():
			bad.append("%s empty" % b.name)
			continue
		var items: Array = row.duplicate()
		items.sort_custom(func(p, q): return p[1] < q[1])
		var lead: int = row_script.OPEN_JOINTS.get(b.district, Vector2i(0, 2)).y   # sheds and the park stand apart
		if items[0][1] < a or items[0][1] - a > lead:
			bad.append("%s starts at %d of %d" % [b.name, items[0][1], a])
		for i in items.size():
			var it: Array = items[i]
			var end: int = it[1] + row_script.item_width(it)
			if i + 1 < items.size() and end > items[i + 1][1] + row_script.STRETCH:
				bad.append("%s: %s overlaps %s by %d" % [b.name, it[0], items[i + 1][0], end - items[i + 1][1]])
			if i + 1 < items.size() and items[i + 1][1] - end > maxi(row_script.OPEN_JOINTS.get(b.district, Vector2i.ZERO).x, row_script.STRETCH):
				bad.append("%s: a gap after %s" % [b.name, it[0]])
			if i + 1 == items.size() and (end > e or e - end > lead * 2):
				bad.append("%s ends at %d of %d" % [b.name, end, e])
			if i + 1 < items.size() and gables.has(it[0]) and gables.has(items[i + 1][0]) \
					and gables[it[0]] == gables[items[i + 1][0]]:
				flat = false
	_check(blocks.size() >= 25 and bad.is_empty(), "kit rows (hotels, park, old town, Wallen, canal belt, flats, industry): exactly filled, the houses shoulder to shoulder (no steegjes) %s" % [bad])
	_check(flat, "neighbouring facades never share a gable")
	_check(map.find_children("*", "SideOpening", true, false).is_empty(), "no openings in the rows: no side canals, side streets or steegs")
	for o in map.get_node("Buildings").find_children("*", "", true, false):
		if o.has_method("span") and "piece" in o and o.on_pavement:   # landmarks (not the airport's, by the motorway)
			pieces.append(o.span())
	pieces.sort_custom(func(p, q): return p.x < q.x)
	var gaps := []
	for i in pieces.size() - 1:
		if absf(pieces[i + 1].x - pieces[i].y) > 1.0:
			gaps.append("%.1f..%.1f" % [pieces[i].y, pieces[i + 1].x])
	_check(gaps.is_empty() and absf(pieces[0].x - 6400.0) < 1.0 and absf(pieces[-1].y - 18706.0) < 1.0,
		"rows and landmarks meet without gaps or overlaps from the town's start (6400) to its end (18706) %s" % [gaps])
	# Nobody parks on a P spot, in front of a door or a person you talk to; the storage is the band's.
	var traffic = map.get_node("TrafficBack")
	var parked_bad := []
	var clear: Array = traffic._keep_clear()
	for pc: Array in traffic._parked:
		for r: Vector2 in clear:
			if pc[0] > r.x and pc[0] < r.y:
				parked_bad.append("car parked at %.0f" % pc[0])
		if pc[0] > 18150.0 and pc[0] < 18706.0:
			parked_bad.append("car parked at the storage (%.0f)" % pc[0])
	var geordie = map.get_node("Places/Storage/Geordie")
	var storage_gate = map.get_node("Places/Storage/StorageGate")
	_check(parked_bad.is_empty() and clear.any(func(r): return geordie.global_position.x > r.x and geordie.global_position.x < r.y)
		and clear.any(func(r): return storage_gate.global_position.x > r.x and storage_gate.global_position.x < r.y),
		"no cars parked at the storage, on the P spots or in front of doors and Geordy %s" % [parked_bad])
	# The water mirrors the screen as it is when it's drawn: it comes after the
	# van, the traffic and the quay trees (so they're reflected) and before the
	# front layers; what floats on it comes after it.
	var water = map.get_node("Water")
	var wz: int = water.z_index
	var order_ok: bool = wz > map.VAN_Z and wz > 3 and map.get_node("QuayTrees").z_index <= wz \
		and map.get_node("QuayTrees").get_index() < water.get_index()
	for n in ["FrontGround", "Canopies", "Foreground", "Houseboats", "WaterLife5", "WaterLife9"]:
		var node = map.get_node(n)
		var z: int = node.z_index
		for c in node.get_children():       # FrontGround and Canopies put their z on their pieces
			if c is CanvasItem:
				z = maxi(z, node.z_index + c.z_index)
		order_ok = order_ok and z >= wz and node.get_index() > water.get_index()
	# Like a photo of a canal: the quay wall's face first (13 world px), then
	# straight on to the houses' feet, the band and the cars (44 px up): the
	# road and the pavement are flat, a mirror at water level never shows them.
	var canal_w = map.get_node("Water/Canal")
	_check(order_ok and absf(canal_w.street_gap - 44.0) < 0.1 and absf(canal_w.quay_rows - 13.0) < 0.1,
		"the canal mirrors the quay wall, then the van, the traffic and the quay trees, near things first (water z %d)" % wz)
	# Boats sailing by are nearer to us than the moored houseboats: drawn over
	# them, in lanes further out, the near lanes bigger than the far ones.
	var canal = map.get_node("CanalLife")
	var ccfg = load("res://scripts/resources/canal_config.gd").current()
	var things: Array = canal.visible_things(0.0)
	var sorted_ok: bool = range(1, things.size()).all(func(i): return things[i][0] >= things[i - 1][0])
	_check(canal.get_index() > map.get_node("Houseboats").get_index() and canal.z_index >= map.get_node("Houseboats").z_index
		and canal.lane_y(1.0, ccfg) > canal.lane_y(0.0, ccfg) and canal.lane_y(0.0, ccfg) > canal.WATER_Y + ccfg.houseboat_drop
		and ccfg.scale_at(ccfg.lane_depth.y) > ccfg.scale_at(ccfg.lane_depth.x) and sorted_ok,
		"canal boats sail in front of the houseboats, near lanes drawn bigger and last (%d in view)" % things.size())
	# The outer districts' doors stay where they were, on their buildings' own doors.
	var station = map.get_node("Buildings/Industry/ServiceStation")
	var store = map.get_node("Buildings/Storage/BandStorage")
	var sdoor = map.get_node("Places/Industry/StationDoor")
	var gate = map.get_node("Places/Storage/StorageGate")
	_check(absf(sdoor.global_position.x - 17376.0) < 0.5 and absf(station.span().x + 92.0 - sdoor.global_position.x) <= 1.5
		and not sdoor.draw_door and absf(gate.global_position.x - 18431.0) < 0.5
		and absf(store.span().x + 57.5 - gate.global_position.x) <= 1.5,
		"the service station's and the storage's doors stand on their buildings' doors (StationDoor 17376, StorageGate 18431)")
	for pair in [["Studio", "StudioDoor", &"door_studio"], ["Venue", "VenueDoor", &"door_venue"]]:
		var block = map.get_node("Buildings/CanalBelt/" + pair[0])
		var door = map.get_node("Places/CanalBelt/" + pair[1])
		var house: Array = block.kit_row()[-1]
		var mid: float = block.global_position.x + (house[1] + row_script.width(house[0]) / 2.0) * 0.5
		_check(house[0] == pair[2] and absf(mid - door.global_position.x) <= 1.5 and not door.draw_door,
			"%s: the door house stands on its door (x %.1f vs %.1f)" % [pair[1], mid, door.global_position.x])
	var trees = map.get_node("QuayTrees")
	var spots: Array = trees.spots()
	var blocked := []
	for t: Array in spots:
		for n in ["Places/CanalBelt/StudioDoor", "Places/CanalBelt/VenueDoor", "Places/CanalBelt/Start"]:
			if absf(t[0] - map.get_node(n).global_position.x) < 46.0:
				blocked.append(n)
	_check(spots.size() > 10 and blocked.is_empty(), "%d quay elms, none in front of a door %s" % [spots.size(), blocked])
	var floor: TileMapLayer = map.get_node("Road/StreetCollision")
	var used := floor.get_used_rect()
	var holes := []
	for x in range(used.position.x, used.end.x):
		if floor.get_cell_source_id(Vector2i(x, used.position.y)) == -1:
			holes.append(x * floor.tile_set.tile_size.x)
	_check(holes.is_empty(), "the street floor has no holes to fall through %s" % [holes])


## The road's lanes (RoadLanes): two each way on the motorway, one each way at
## the city's edges, one in the centre, and no jumps where they change.
## The world-map refinement (docs/city-layout.md §16): the second row, the
## passers-by, the UI pieces, the west bank.
func _test_refine() -> void:
	var back_layer = load("res://scripts/world/back_row_layer.gd")
	var kit = load("res://scripts/world/people_kit.gd")
	var ui = load("res://scripts/ui/ui_style.gd")
	var bubble = load("res://scripts/ui/speech_bubble.gd")
	var front = load("res://scripts/world/front_ground.gd")
	var blocks: Array = map.find_children("*", "CityBlock", true, false).filter(func(b): return b.kit and b._back_layer)
	var host: Node = map.get_node_or_null("BackRows")
	var behind: bool = blocks.size() > 5 and host != null and host.get_index() < map.get_node("Buildings").get_index()
	var shown := 0
	var cut := []
	for b in blocks:
		var layer = b._back_layer
		behind = behind and layer.get_parent() == host and absf(layer.position.x - layer.origin.x) <= back_layer.MAX_SHIFT
		var sp: Vector2 = b.kit_span()
		var lo := int(round((sp.x - b.global_position.x) * 2.0))
		var hi := int(round((sp.y - b.global_position.x) * 2.0))
		var reach: PackedInt32Array = back_layer.reach_for(b.kit_row(), lo, hi)
		for it: Array in layer.items:
			shown += 1
			if not back_layer.fits(it[0], it[1] - lo, reach):
				cut.append("%s in %s" % [it[0], b.name])
	_check(behind and shown >= 30 and cut.is_empty(),
		"second row: behind every front row and landmark, %d whole houses (none cut by a slot or a neighbour) %s" % [shown, cut])
	var yards_ok := true
	for n in ["yard_a_clump", "yard_b_clump"]:
		var img: Image = load("res://assets/sprites/world/canal2/%s.png" % n).get_image()
		var foot := 0
		for x in img.get_width():
			if img.get_pixel(x, img.get_height() - 1).a > 0.5:
				foot += 1
		var ends := 0
		for y in img.get_height():
			ends += int(img.get_pixel(0, y).a > 0.5) + int(img.get_pixel(img.get_width() - 1, y).a > 0.5)
		yards_ok = yards_ok and foot > 0 and foot < 60 and ends == 0
	var yards = map.find_children("*", "CanalBackdrop", true, false).filter(func(d): return d.kind == 2)
	_check(yards_ok and yards.size() == 1 and String(yards[0].STRIPS[2][0]).ends_with("_clump"),
		"backyard trees: whole clumps with round ends and trunks to the ground, no cut-off strips")
	var details = load("res://scripts/world/street_details.gd")
	var kit_rows = load("res://scripts/world/canal_row.gd")
	var poles_ok := true
	var poles := 0
	for l in map.find_children("*", "KitLandmark", true, false):
		if not details.LANDMARK_FLAGS.has(l.piece):
			continue
		var p: Vector2 = details.landmark_pole(l)
		var img: Image = load("res://assets/sprites/world/canal2/" + String(l.piece) + ".png").get_image()
		var col := int(round((p.x - l.span().x) * 2.0))
		var top: float = details.STREET_Y - (kit_rows.height(l.piece) + (kit_rows.LIFT if l.on_pavement else 0)) * 0.5
		var row := int(round((p.y - 1.0 - top) * 2.0))
		var solid := func(x: int, y: int) -> bool:
			return y >= 0 and y < img.get_height() and x >= 0 and x < img.get_width() and img.get_pixel(x, y).a > 0.5
		# the pole's two art columns both rest on the roof, and right above its foot is sky
		poles_ok = poles_ok and solid.call(col, row) and solid.call(col + 1, row) \
			and (row == 0 or not solid.call(col, row - 1) or not solid.call(col + 1, row - 1))
		poles += 1
	_check(poles_ok and poles >= 3, "the landmarks' flagpoles stand on their roofs (%d)" % poles)
	# Steegjes: the drawings kept whole (CanalKit.GAP_SIDES), between two whole
	# rows, solid over the ground floor (80 art px) at both edges, their side
	# walls no taller than the houses beside them, and not snapped to the
	# palette (they keep the drawing's colours, like the kit rows).
	var steegs: Array = map.find_children("*", "KitLandmark", true, false).filter(
		func(l): return CanalKit.GAP_SIDES.has(l.piece))
	var designs := {}
	var steeg_ok := steegs.size() >= 6
	for l in steegs:
		designs[l.piece] = true
		var gap_img: Image = load("res://assets/sprites/world/canal2/%s.png" % l.piece).get_image()
		for y in range(gap_img.get_height() - 80, gap_img.get_height()):
			steeg_ok = steeg_ok and gap_img.get_pixel(0, y).a > 0.5 and gap_img.get_pixel(gap_img.get_width() - 1, y).a > 0.5
		var sp: Vector2 = l.span()
		var before := false
		var after := false
		for b in map.find_children("*", "CityBlock", true, false):
			if b.kit:
				before = before or absf(b.kit_span().y - sp.x) < 0.5
				after = after or absf(b.kit_span().x - sp.y) < 0.5
		var hs: Vector2 = l.side_heights()
		steeg_ok = steeg_ok and before and after and hs.x > 0.0 and hs.y > 0.0 and l.material == null
	_check(steeg_ok and designs.size() >= 4, "steegjes: %d whole drawings in %d designs, each between two rows, side walls cut to the houses beside them, solid at street level, their own colours" % [steegs.size(), designs.size()])
	# Steps down to the water in the quay wall, in front of a steeg: mirrored
	# with the wall (drawn before the Water node), no elm on them.
	var stairs: Array = map.find_children("*", "QuaySteps", true, false)
	var stairs_ok := stairs.size() >= 1
	for st in stairs:
		var ssp: Vector2 = st.span()
		var fronts := false
		for l in steegs:
			fronts = fronts or (ssp.x >= l.span().x - 1.0 and ssp.y <= l.span().y + 1.0)
		var water_node: Node = map.get_node("Water")
		stairs_ok = stairs_ok and fronts and st.get_index() < water_node.get_index() \
			and st.z_index <= (water_node as CanvasItem).z_index
		for t in map.get_node("QuayTrees").spots():
			stairs_ok = stairs_ok and (t[0] < ssp.x - 30.0 or t[0] > ssp.y + 30.0)
	_check(stairs_ok, "quay steps down to the water: %d, in front of a steeg, mirrored, clear of the elms" % stairs.size())
	var walk_ok: bool = kit.WALKERS.size() >= 10
	for n in kit.WALKERS:
		var w: Array = kit.WALKERS[n]
		var tex: Texture2D = w[0]
		walk_ok = walk_ok and tex.get_width() == w[1].x * kit.FRAMES and w[1].y >= 48 and w[1].y <= 58
	_check(walk_ok, "passers-by: %d walk cycles of 8 frames, adults 48-58 art px tall (band size)" % kit.WALKERS.size())
	_check(kit.CYCLISTS.size() == 8 and kit.CYCLISTS.values().all(func(t): return t.get_height() == 64),
		"cyclists: 8 riders, 64 art px high")
	var people = map.get_node("PeopleBack")
	var last := ""
	var twins := 0
	for i in 60:
		var n: String = people._pick_sprite()
		twins += int(n == last)
		last = n
	_check(twins == 0, "passers-by: never the same look twice in a row")
	_check(ui.split_prompt("E  talk") == PackedStringArray(["E", "talk"]) and ui.split_prompt("E") == PackedStringArray(["E", ""])
		and ui.split_prompt("Locked for now") == PackedStringArray(["", "Locked for now"]), "prompt pill: key cap + words")
	var rows: PackedStringArray = bubble.wrap_words("Instruments are up in unit 13. One each, into the back here.", bubble.WRAP).split("\n")
	_check(rows.size() == 3 and Array(rows).all(func(r): return r.length() <= bubble.WRAP), "speech bubble: long lines wrap between words")
	_check(front.bank_depth(0.0) < 10.0 and front.bank_depth(1.0) > 80.0
		and front.bank_depth(0.5) > front.bank_depth(0.2), "west road: the bank rises towards the viaduct")
	var ditch: Control = map.get_node("Water/DitchWest")
	var bank: Node2D = map.get_node("FrontGround/WestRoad/GrassBank")
	_check(ditch.get_global_rect().end.x >= bank.global_position.x + bank.length, "west road: the ditch runs on in front of the bank (no hard end)")


func _test_lanes() -> void:
	var lanes = load("res://scripts/world/road_lanes.gd")
	var counts := [lanes.lanes(3000.0), lanes.lanes(6600.0), lanes.lanes(12000.0), lanes.lanes(17600.0), lanes.lanes(20000.0)]
	var two_way: bool = lanes.y(6600.0, 1.0) - lanes.y(6600.0, -1.0) > 4.0 and lanes.y(17600.0, 1.0) - lanes.y(17600.0, -1.0) > 4.0
	var one: bool = absf(lanes.y(12000.0, 1.0) - lanes.y(12000.0, -1.0)) < 0.01
	_check(counts == [2, 1, 1, 1, 2] and two_way and one and lanes.section(12000.0) == 2,
		"lanes each way: motorway 2, the city's edges 1 (one each way), the centre 1 (shared) %s" % [counts])
	var jump := 0.0
	for dir in [1.0, -1.0]:
		for side in [0, 1]:
			var prev: float = lanes.y(4000.0, dir, side)
			for x in range(4001, 21000):
				var yy: float = lanes.y(float(x), dir, side)
				jump = maxf(jump, absf(yy - prev))
				prev = yy
	var street = map.get_node("Road/Street")
	_check(jump < 0.3 and absf(street.kit_span.x - lanes.WEST.y) < 0.5 and absf(street.kit_span.y - lanes.EAST.x) < 0.5,
		"the lanes taper smoothly where their number changes (biggest step %.2f px), the town's street meets the motorway's tapers" % jump)


## De Wallen between the old town and the canal belt: red at night, neon,
## night people who stand around and now and then offer something.
func _test_red_light() -> void:
	var zones: Node = map.get_node("Zones")
	var rl_zone = zones.get_node_or_null("RedLight")
	var old_town = zones.get_node("OldTown")
	var canal = zones.get_node("CanalBelt")
	_check(rl_zone != null and rl_zone.red_light and absf(rl_zone.span().x - old_town.span().y) < 1.0
		and absf(rl_zone.span().y - canal.span().x) < 1.0 and rl_zone.length >= 800.0,
		"the red light district lies between the old town and the canal belt, about two canal blocks long")
	var wallen := 0
	var neon := 0
	var kit: Dictionary = load("res://scripts/world/canal_kit.gd").NEON
	for b in map.get_node("Buildings").find_children("*", "", true, false):
		if b.has_method("kit_row") and b.kit and b.district == &"wallen":
			for it: Array in b.kit_row():
				wallen += 1
				neon += kit.get(it[0], []).size()
	_check(wallen >= 6 and neon >= 6, "the district is Wallen houses with red neon windows (%d houses, %d red windows)" % [wallen, neon])
	var night = map.get_node("RedLightNight")
	var day_cycle = load("res://scripts/world/day_cycle.gd")
	var was: float = day_cycle.night_now
	day_cycle.night_now = 1.0
	_check(night.signs.size() >= 3 and night.people.size() >= 6 and night.crowd() == 1.0,
		"at night: %d neon signs, %d night people out" % [night.signs.size(), night.people.size()])
	var seller: Dictionary = {}
	for p: Dictionary in night.people:
		if night.SELLERS[p.kind]:
			seller = p
			break
	map.leader.global_position.x = night.global_position.x + seller.x + 10.0
	night._offers()
	var bubbles: int = night._bubbles.size()
	_check(not seller.is_empty() and bubbles == 1 and seller.cooldown > 0.0 and not paused,
		"a seller near the band asks if they want something (a bubble, the game runs on)")
	night._offers()
	_check(night._bubbles.size() == bubbles, "and doesn't ask again right away")
	var marquees: int = night.signs.filter(func(sg): return sg[3]).size()
	_check(night.swags.size() >= 6 and marquees >= 1 and night._bulbs(night.swags[0]).size() >= 10,
		"strings of red bulbs along %d house fronts, %d signs with chasing bulbs" % [night.swags.size(), marquees])
	var heart := [Vector2.ZERO, &"neon_heart", 0.0, false]
	var beats := []
	for k in 12:
		night._t = k * 0.1
		beats.append(night._sign_on(heart, 1.0))
	_check(beats.max() - beats.min() > 0.15, "the neon hearts beat (%.2f..%.2f)" % [beats.min(), beats.max()])
	var red := 0
	var kit_red := 0
	var neon_red: Color = load("res://scripts/world/canal_row.gd").NEON_RED
	for b in map.get_node("Buildings").find_children("*", "", true, false):
		if b.has_method("kit_row") and b.kit and b.district == &"wallen" and b._glow:
			red += b._glow.rects.filter(func(r): return r[2] == neon_red).size()
			for it: Array in b.kit_row():
				kit_red += kit.get(it[0], []).size()
	_check(red > kit_red, "red curtains over the bars too: %d red windows (%d painted ones)" % [red, kit_red])
	day_cycle.night_now = was
	for b: Array in night._bubbles:
		b[0].queue_free()
	night._bubbles.clear()
	map.leader.global_position = map.get_node("Places/CanalBelt/Start").global_position


## The city upgrade: heights, the centre's mix, the row behind, the night
## life and the things on the pavement (docs/city-layout.md §14).
func _test_city_life() -> void:
	var row_script = load("res://scripts/world/canal_row.gd")
	var blocks: Array = map.get_node("Buildings").find_children("*", "", true, false).filter(
		func(n): return n.has_method("kit_row") and n.kit and not row_script.OPEN_JOINTS.has(n.district))
	var centre: float = NAN
	for z in map.get_node("Zones").get_children():
		if "red_light" in z and z.red_light:
			centre = (z.span().x + z.span().y) * 0.5
	var lo := 9999
	var hi := 0
	var tall := {}
	var near_ctr := 0
	var trendy := []
	var trendy_bad := []
	for b in blocks:
		for it: Array in b.kit_row():
			var n: StringName = it[0]
			var h: int = row_script.height(n)
			lo = mini(lo, h)
			hi = maxi(hi, h)
			if row_script.TALL.get(b.district, []).has(n):
				tall[b.district] = true
			var d := absf(b.global_position.x + (it[1] + row_script.width(n) * 0.5) * 0.5 - centre)
			if row_script.CENTRE.has(n) and d < row_script.CENTRE_NEAR + 60.0:
				near_ctr += 1
			if row_script.TRENDY.has(n):
				trendy.append(n)
				if d < row_script.CENTRE_NEAR - 60.0 or d > row_script.CENTRE_EDGE + 60.0:
					trendy_bad.append("%s at %.0f" % [n, d])
	_check(hi - lo > 180 and tall.size() == row_script.TALL.size(),
		"the houses go up and down (%d..%d art px), every district has its taller ones %s" % [lo, hi, tall.keys()])
	_check(near_ctr >= 4 and trendy.size() >= 4 and trendy_bad.is_empty(),
		"bars and restaurants round the red light (%d), the trendy spots at the centre's edges (%d) %s" % [near_ctr, trendy.size(), trendy_bad])
	var back_bad := []
	for b in blocks:
		var back: Array = b.back_row()
		var sp: Vector2 = b.kit_span()
		var e := int(round((sp.y - b.global_position.x) * 2.0))
		if sp.y - sp.x > 30.0 and (back.is_empty() or back[-1][1] + row_script.width(back[-1][0]) > e + row_script.STRETCH):
			back_bad.append(b.name)
	_check(back_bad.is_empty() and row_script.BACK_TINT.get_luminance() < 0.7 and row_script.BACK_RAISE > 0,
		"a darker row of houses behind every row, within its stretch %s" % [back_bad])
	var ladies := 0
	var lady: int = load("res://scripts/world/night_glow.gd").WINDOW_LADY
	for b in blocks:
		if b.district == &"wallen" and b._glow:
			ladies += b._glow.rects.filter(func(r): return r.size() > 3 and r[3] == lady).size()
	_check(ladies >= 4, "women stand in %d of the red windows at night" % ladies)
	var life = map.get_node("CityLife")
	var count := func(prefix: String) -> int:
		return life.props.filter(func(p): return String(p[1]).begins_with(prefix)).size()
	var doors := []
	for d in map.find_children("*", "WorldDoor", true, false):
		for p: Array in life.props:
			if absf(p[0] + life.global_position.x - d.global_position.x) < life.KEEP_CLEAR:
				doors.append("%s at %s" % [p[1], d.name])
	_check(count.call("parasol") >= 8 and life.patrons.size() >= 10 and count.call("kiosk") >= 2 and count.call("vend") >= 2
		and life.lights.size() >= 5 and doors.is_empty(),
		"terraces with people at the tables (%d, %d people), kiosks, vending machines, light strings (%d), doors kept clear %s"
			% [count.call("parasol"), life.patrons.size(), life.lights.size(), doors])
	var kinds := {}
	var twins := []
	var gap := 0.0
	for i in life.props.size():
		var pr: Array = life.props[i]
		kinds[pr[1]] = true
		if i > 0:
			gap = maxf(gap, pr[0] - life.props[i - 1][0])
			if life.family(pr[1]) == life.family(life.props[i - 1][1]):
				twins.append("%s at %.0f" % [pr[1], pr[0] + life.global_position.x])
	_check(twins.is_empty() and kinds.size() >= 30 and gap < 700.0,
		"%d kinds of props all over the town (largest gap %.0f px), never two of a kind side by side %s" % [kinds.size(), gap, twins])
	var night = map.get_node("RedLightNight")
	var out := 0
	var far := 0
	for s: Array in night.signs:
		var x: float = s[0].x + night.global_position.x
		if night.spans.all(func(sp): return x < sp.x or x > sp.y):
			out += 1
			if absf(x - centre) > row_script.CENTRE_EDGE:
				far += 1
	var posters: int = life.ads.filter(func(a): return not a[2]).size()
	_check(out >= 2 and far == 0 and posters >= 4 and life.ads.size() - posters >= 2,
		"neon on the centre's bars too (%d, none far out), %d posters on the walls, %d billboards on the roofs" % [out, posters, life.ads.size() - posters])


## The street cats (cats.gd): in the town only, and they react to the band.
func _test_cats() -> void:
	var back = map.get_node_or_null("Cats")
	var front = map.get_node_or_null("CatsFront")
	_check(back != null and front != null and back._cats.size() >= 20 and front._cats.size() < back._cats.size(),
		"cats on both sides of the pavement (%d at the facades, %d on the quay side)"
			% [back._cats.size() if back else 0, front._cats.size() if front else 0])
	var zones: Array = map.get_node("Zones").get_children()
	var in_town := func(x: float) -> bool:
		return zones.any(func(z): return x >= z.span().x and x <= z.span().y)
	var out: Array = back._cats.filter(func(c): return not in_town.call(c.x))
	_check(out.is_empty(), "every cat sits in the town, none out in the polder %s"
		% [out.map(func(c): return "%.0f" % c.x)])
	var cat: Dictionary = back._cats[0]
	back.focus_x = cat.x + 20.0
	back._process(0.016)
	var looked: bool = cat.look
	back.focus_x = cat.x + 2.0
	back._process(0.016)
	_check(looked and cat.pose == back.Pose.WALK and cat.dir < 0.0,
		"a cat watches the band from 20 px away and walks off when it comes to 2")
	back.focus_x = NAN


## Dogs on the pavement (pedestrians.gd): some walkers walk one, never a kid.
func _test_dogs() -> void:
	var people = map.get_node("PeopleBack")
	var keep: int = people._people.size()
	var state: int = people._rng.state
	var dogs: Array = []
	for i in 30:                                     # seeded rng: the same 30 every run
		people._spawn(Vector2(10000.0, 10600.0))
		var p: Dictionary = people._people[-1]
		if int(p.dog) > 0:
			dogs.append(p)
	people._people.resize(keep)
	people._rng.state = state
	_check(dogs.size() >= 2 and dogs.all(func(p): return not p.kid and int(p.dog) >= 1 and int(p.dog) <= 3),
		"%d of 30 walkers walk a dog, never a kid" % dogs.size())


## Kids' looks (pedestrians.gd): hats, hair styles, scarves, toys and sizes all
## differ, so no two kids read alike, and every colour they draw is in the 32.
func _test_kids() -> void:
	var people = map.get_node("PeopleBack")
	var keep: int = people._people.size()
	var state: int = people._rng.state
	var kids: Array = []
	for i in 300:
		people._spawn(Vector2(10000.0, 10600.0))
		var p: Dictionary = people._people[-1]
		if p.kid:
			kids.append(p)
	people._people.resize(keep)
	people._rng.state = state
	var hats := {}
	var hairs := {}
	var scales := {}
	var scarves := 0
	var toys := 0
	var palette = load("res://scripts/world/world_palette.gd")
	var palette_ok := true
	for p: Dictionary in kids:
		hats[int(p.hat)] = true
		hairs[int(p.hair_len)] = true
		scales[roundi(float(p.kid_scale) * 100.0)] = true
		scarves += int(int(p.scarf) >= 0)
		toys += int(int(p.toy) > 0)
		palette_ok = palette_ok and palette.PALETTE.has(p.hat_col) \
			and palette.PALETTE.has(p.shirt) and palette.PALETTE.has(p.hair)
	_check(kids.size() >= 5 and hats.size() >= 3 and hairs.size() >= 3 and scales.size() >= 4
		and scarves >= 1 and toys >= 1 and palette_ok,
		"kids: %d looks, %d hat kinds, %d hair styles, %d sizes, %d scarves, %d toys, palette colours only" % [
			kids.size(), hats.size(), hairs.size(), scales.size(), scarves, toys])


## Umbrellas in the rain (pedestrians.gd): a share of the people carry one, its
## colour is in the palette, and it only comes out when it rains.
func _test_umbrellas() -> void:
	var people = map.get_node("PeopleBack")
	var keep: int = people._people.size()
	var state: int = people._rng.state
	var carriers := 0
	var palette = load("res://scripts/world/world_palette.gd")
	var colours_ok := true
	for i in 40:
		people._spawn(Vector2(10000.0, 10600.0))
		var p: Dictionary = people._people[-1]
		carriers += int(p.umbrella)
		colours_ok = colours_ok and palette.PALETTE.has(people.umbrella_colour(p))
	people._people.resize(keep)
	people._rng.state = state
	var weather = load("res://scripts/world/weather.gd")
	var was: float = weather.rain_now
	weather.rain_now = 1.0
	var walker: Dictionary = {"umbrella": true, "umb_col": 0}
	var in_rain: bool = people._in_rain(walker)
	walker.umbrella = false
	var dry: bool = people._in_rain(walker)
	weather.rain_now = was
	_check(carriers >= 10 and colours_ok and in_rain and not dry,
		"umbrellas: %d of 40 carry one, palette colours, out only in the rain" % carriers)


func _test_day_night() -> void:
	var day = map.day
	_check(absf(game.time_of_day - 8.0) < 1.0, "a new day starts around 08:00 (%s)" % day.clock_text())
	var t0: float = game.time_of_day
	await _frames(120)
	_check(game.time_of_day > t0, "the clock runs on the map (%s)" % day.clock_text())
	_check(day._tint.color.is_equal_approx(Color.WHITE), "in the morning the street is in full daylight")
	day.set_hour(23.0)
	await _frames(2)
	var glows := root.get_tree().get_nodes_in_group(&"night_glow")
	var on := glows.filter(func(g): return g.visible and g.night > 0.99)
	_check(day._tint.color.get_luminance() < 0.45 and on.size() > 20,
		"at 23:00 it's dark and the lights are on (%d of %d glows)" % [on.size(), glows.size()])
	_check(map.hud._clock.text == "23:00", "the HUD shows the time (%s)" % map.hud._clock.text)
	day.set_hour(12.0)
	await _frames(2)
	_check(glows.all(func(g): return not g.visible), "at noon all the night lights are off")
	day.set_hour(8.0)
	map.hud.skip_requested.emit(4.0)           # the +4 button: sleep and wake up 4 hours later
	while day.sleeping:
		await _frames(1)
	_check(absf(game.time_of_day - 12.0) < 0.1, "+4: fade out, wake up at %s" % day.clock_text())
	day.set_hour(8.0)


func _test_switch_and_party() -> void:
	map = await _reload_map()
	var joep = map.leader
	Input.action_press("select_3")                 # keys 1-5: Geoff, Nikki, Jay, Joep, the Germ
	await _frames(2)
	Input.action_release("select_3")
	await _frames(2)
	_check(map.leader.profile.id == &"jay" and map.followers.has(joep) and map.followers.size() == 4,
		"3 on the map: Jay leads, Joep falls in behind (%s)" % map.leader.profile.id)
	Input.action_press("move_right")
	await _frames(90)
	Input.action_release("move_right")
	await _frames(60)
	_check(joep.global_position.x < map.leader.global_position.x - 10.0, "the old leader follows the new one")
	game.party.assign([&"joep", &"jay"])
	map = await _reload_map()
	var shown: Array = map.band.members.filter(func(m): return m.visible)
	_check(shown.size() == 2 and map.party.size() == 2 and map.followers.size() == 1,
		"only the party chosen at the base is on the map (%d)" % shown.size())
	Input.action_press("select_5")                 # The Germ stayed at the base: no switch
	await _frames(2)
	Input.action_release("select_5")
	await _frames(2)
	_check(map.party.has(map.leader), "you can only switch to members in the party")
	game.party.assign(game.MEMBERS)


func _reload_map():
	map.queue_free()
	await _frames(2)
	return await _load_map()


func _test_zoom_walking() -> void:
	_check(is_equal_approx(map.zoom, map.cam_cfg.zoom_walk), "standing still: close zoom (%.2f)" % map.zoom)
	Input.action_press("move_right")
	await _frames(180)
	Input.action_release("move_right")
	var walking: float = map.zoom
	# Camera was retuned: standing 1.5, full walk 1.333 (a 0.17 drop, not 0.25).
	_check(walking <= map.cam_cfg.zoom_walk_moving + 0.03 and walking < map.cam_cfg.zoom_walk - 0.08,
		"walking on: the zoom opens up with the tempo (%.2f)" % walking)
	await _frames(60)
	_check(map.zoom < map.cam_cfg.zoom_walk - 0.04 and map.zoom > walking - 0.02,
		"just stopped: no jump, the zoom eases in slowly (%.2f)" % map.zoom)
	await _frames(600)
	_check(map.zoom > map.cam_cfg.zoom_walk - 0.12, "after a while standing it's close again (%.2f)" % map.zoom)
	map._idle_cam = map.cam_cfg.idle_after + 0.1   # as if the band had stood here for 15 s
	var close: float = map.zoom
	await _frames(180)
	_check(map.zoom < close - 0.05 and absf(map._drift) > 0.5,
		"idle for long: the camera slowly zooms out and drifts (%.2f -> %.2f, drift %.1f)" % [close, map.zoom, map._drift])
	await _place_leader(_place("Start").global_position.x)
	await _frames(240)
	Input.action_press("move_right")              # hold left Shift: sprint
	Input.action_press("sprint")
	await _frames(60)
	var sprint_speed: float = map.leader.velocity.x
	Input.action_release("sprint")
	await _frames(60)
	var walk_speed: float = map.leader.velocity.x
	Input.action_release("move_right")
	_check(absf(sprint_speed - 2.0 * walk_speed) < 6.0, "Shift: sprinting is twice the walk (%.0f vs %.0f px/s)" % [sprint_speed, walk_speed])
	await _place_leader(_place("Start").global_position.x)
	await _frames(60)


## The birds (birds.gd): quay gulls stand on the coping and fly off as the band nears.
func _test_birds() -> void:
	var birds = map.get_node("Birds")
	var keep_focus: float = birds.focus_x
	var keep: Array = birds._water.duplicate()
	birds.focus_x = 12000.0
	var quay: Dictionary = {}
	for i in 60:                                     # the kinds are random: try until a quay gull turns up
		birds._water.clear()
		birds._water_timer = 0.0
		birds._update_water(0.016, Vector2(12000, 0), Vector2(800, 400))
		if not birds._water.is_empty() and birds._water[0].kind == &"quay":
			quay = birds._water[0]
			break
	var ok: bool = not quay.is_empty() and quay.y == birds.QUAY_Y
	if ok:
		birds.focus_x = quay.x + 10.0
		birds._update_water(0.016, Vector2(12000, 0), Vector2(800, 400))
		ok = quay.up >= 0.0
	_check(ok, "gulls stand on the quay coping (y %s) and fly off when the band comes" % [quay.get("y", "?")])
	birds._water = keep
	birds.focus_x = keep_focus


func _test_band_line() -> void:
	var start = _place("Start")
	var leader = map.leader
	_check(absf(leader.global_position.x - start.global_position.x) < 1.0, "the band starts at the studio")
	Input.action_press("move_right")
	await _frames(40)
	Input.action_release("move_right")
	await _frames(10)
	var behind: bool = map.followers.all(func(f): return f.global_position.x < leader.global_position.x - 10.0)
	_check(behind, "the others follow behind the leader %s" % [map.followers.map(func(f): return int(f.global_position.x))])
	_check(map.followers.all(func(f): return f.global_position.x > start.global_position.x - 88.0), "the line moved along with the leader")
	_check(map.followers.any(func(f): return f.anim == &"walk"), "followers walk (not run) at walking pace")
	await _frames(150)                          # catch up and settle
	var settled := true
	for f in map.followers:
		var gap: float = map._fstate[f].gap
		settled = settled and absf(leader.global_position.x - f.global_position.x - gap) < 12.0
	_check(settled, "standing still, each keeps their own distance %s" % [map.followers.map(func(f): return int(leader.global_position.x - f.global_position.x))])
	for f in map.followers:                     # (now and then: a sip or a smoke)
		f._next_snack = f._idle_time + 0.2
	await _frames(40)
	var snacks: Array = map.followers.map(func(f): return String(f.sprite.animation))
	_check(snacks.any(func(a): return a.begins_with("idle_drinking") or a.begins_with("idle_smoking") or a.begins_with("idle_bottle")),
		"standing still, now and then someone has a drink or a smoke %s" % [snacks])
	await _frames(int(map.leader.SNACK_LENGTH * 60.0) + 90)
	_check(map.followers.all(func(f): return not String(f.sprite.animation).begins_with("idle_drinking") \
		and not String(f.sprite.animation).begins_with("idle_smoking") and f._fidget == &""),
		"after a few seconds they put it away and just stand %s" % [map.followers.map(func(f): return String(f.sprite.animation))])
	var jam_after: float = map.band_cfg.jam_after
	map.band_cfg.jam_after = 1.0                # (a minute in the game)
	await _frames(300)
	var line: Array = map.party.duplicate()
	line.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var order: Array = line.map(func(m): return String(m.profile.id))
	var want: Array = Array(map.band_cfg.jam_order).map(func(n): return String(n)).filter(func(n): return n in order)
	_check(map.jamming and order == want and map.party.all(func(m): return m.playing_instrument()),
		"standing still a long while, the band lines up %s and plays together" % [order])
	_check(map.followers.all(func(f): return f.sprite.animation != &"walk") and leader.sprite.animation != &"walk",
		"nobody is stuck walking on the spot %s" % [map.party.map(func(m): return String(m.sprite.animation))])
	Input.action_press("move_right")
	await _frames(20)
	Input.action_release("move_right")
	_check(not map.jamming and not leader.playing_instrument(), "moving ends the jam")
	map.band_cfg.jam_after = jam_after


## The graphics on top: bloom, the air, the weather, canal life, street
## details; the street light's colour per area; shadows; lamps light people.
func _test_graphics() -> void:
	var dc = load("res://scripts/world/day_cycle.gd")
	var ng = load("res://scripts/world/night_glow.gd")
	var have := true
	for n in ["ColorGrade", "Atmosphere", "Weather", "CanalLife", "StreetDetails"]:
		have = have and map.get_node_or_null(n) != null
	_check(have and load("res://shaders/color_grade_bloom.gdshader").code.contains("BLOOM"),
		"the colour grade (with the night bloom), atmosphere, weather, canal life and street details are on the map")
	_check(ng.lamp_colour(18400.0).g < 0.7 and ng.lamp_colour(12000.0).g > 0.8 and ng.lamp_colour(19500.0).b > 0.95,
		"street light: orange sodium by the storage, warm white in town, cool white at the airport")
	_check(map.leader.get_node_or_null("Shadow") != null and map.leader.get_child(0).name == "Shadow",
		"the band casts a soft shadow (behind their sprite)")
	var was: float = dc.night_now
	dc.night_now = 1.0
	var lamp := Vector2.INF
	for list in ng._lamps.values():
		for l in list:
			if l[3] < 0.5:
				lamp = l[0]
	var under: Color = ng.light_at(lamp + Vector2(0, 60)) if lamp != Vector2.INF else Color.WHITE
	var above: Color = ng.light_at(lamp + Vector2(0, -10)) if lamp != Vector2.INF else Color.RED
	dc.night_now = 0.0
	var day: Color = ng.light_at(lamp + Vector2(0, 60)) if lamp != Vector2.INF else Color.RED
	dc.night_now = was
	_check(under.r > 1.3 and above == Color.WHITE and day == Color.WHITE,
		"at night a lamp lights whoever stands under it (%s), not by day" % under)
	# After midnight people go to bed: fewer lit windows, only a few after 3.
	var cfg = load("res://scripts/resources/day_config.gd").current()
	_check(cfg.awake(22.0) == 1.0 and cfg.awake(1.5) < 0.8 and cfg.awake(1.5) > cfg.night_owls
		and is_equal_approx(cfg.awake(4.0), cfg.night_owls) and cfg.awake(6.5) > cfg.night_owls,
		"windows: all on in the evening, fewer after midnight, a few after 3 (%.2f / %.2f / %.2f)" % [cfg.awake(22.0), cfg.awake(1.5), cfg.awake(4.0)])
	var glows: Array = map.find_children("*", "NightGlow", true, false)
	var lit := {}
	for aw in [1.0, cfg.night_owls]:
		var homes := 0
		var shops := 0
		for g in glows:
			var keep_awake: float = g.awake
			var keep_night: float = g.night
			g.night = 1.0
			g.awake = aw
			for r in g.rects:
				if g.window_level(r) > 0.5:
					if float(r[1]) > g.ALWAYS_ON:
						homes += 1
					else:
						shops += 1
			g.night = keep_night
			g.awake = keep_awake
		lit[aw] = [homes, shops]
	_check(lit[cfg.night_owls][0] < lit[1.0][0] * 0.3 and lit[cfg.night_owls][1] == lit[1.0][1],
		"at 3 at night %d of %d home windows still lit; shops and neon stay on (%d)" % [lit[cfg.night_owls][0], lit[1.0][0], lit[1.0][1]])


func _test_road_block() -> void:
	await _place_leader(map.foot_limit + 60.0)
	Input.action_press("move_left")
	await _frames(90)
	Input.action_release("move_left")
	_check(map.leader.global_position.x >= map.foot_limit - 0.5, "on foot the band stops at the motorway fork (x %.0f)" % map.leader.global_position.x)


func _test_geordie_quest() -> void:
	var ids: Array = map.party.map(func(m): return m.profile.id)
	_check(ids.size() == 4 and not ids.has(&"geoff"), "the start of the tour: Geoff is lost, four on the map %s" % [ids])
	var geordie = _place("Geordie")
	_check(geordie.marker() == "!", "Geordy shows ! (has a quest)")
	var gf: SpriteFrames = geordie.sprite_frames
	var now: StringName = geordie.current_animation()   # breathing, or one of his extras (they start on a timer)
	_check(gf != null and gf.resource_path.ends_with("npc_geordie_frames.tres")
		and (now == &"idle_breathing" or String(now) in geordie.idle_extras)
		and geordie._sprite.scale.x == 0.5 and geordie.tint == Color.WHITE,
		"Geordy has his own sprite, at the band's size (%s)" % now)
	var anims := ["idle_breathing", "walk", "idle_drinking", "idle_smoking", "rock_out"]
	_check(anims.all(func(a): return gf.has_animation(a)) and geordie.play_extra(&"rock_out") and geordie.current_animation() == &"rock_out",
		"Geordy walks, drinks, smokes and rocks out (%s)" % [gf.get_animation_names()])
	geordie._sprite.animation_finished.emit()
	_check(geordie.current_animation() == &"idle_breathing", "after an extra he goes back to breathing")
	await _place_leader(geordie.global_position.x)
	await _tap("interact")
	await _frames(2)
	_check(map.dialogue.is_open and map.talking, "E opens the dialogue with Geordy")
	await _finish_talk()
	_check(game.get_flag(&"gate_code") and not map.talking and geordie.marker() == "", "chapter A: Geordy gives the gate code (the gear first)")
	_check(map.hud._objective.text.contains("keypad"), "HUD objective: %s" % map.hud._objective.text)
	await _test_international_door()
	# (The loading is tests/test_story.gd.) The van's loaded: in, and off to get Geoff.
	game.set_flag(&"storage_gate_open")
	load("res://scripts/story/story.gd").finish_loading()
	_check(map.hud._objective.text.contains("in the van"), "the van's loaded: %s" % map.hud._objective.text)
	var van = _place("Van")
	var van_home: float = van.global_position.x
	await _place_leader(van.global_position.x)
	map.board(van)
	_check(map.vehicle == van and game.get_flag(&"quest_geoff", "") == "searching" and map.hud._objective.text.contains("International"),
		"everybody in: chapter B, to the International (%s)" % map.hud._objective.text)
	var park = _place("ParkingInternational")
	var door = _place("InternationalDoor")
	_check(park != null and absf(park.global_position.x - door.global_position.x) < 200.0 and map.at_parking(park.global_position.x),
		"a P sign right by the International")
	# Back out of the level with Geoff (as if through its exit), the van parked by the door.
	var park_x: float = park.global_position.x
	map.queue_free()
	await _frames(2)
	game.set_flag(&"van_x", park_x)
	game.set_flag(&"geoff_found")
	game.party.assign(game.MEMBERS)
	router.pending_spawn = &"InternationalDoor"
	map = await _load_map()
	ids = map.party.map(func(m): return m.profile.id)
	_check(ids.size() == 5 and absf(map.leader.global_position.x - _place("InternationalDoor").global_position.x) < 1.0,
		"back out with Geoff: all five at the International's door")
	_check(map.hud._objective.text.contains("van"), "HUD objective: %s" % map.hud._objective.text)
	van = _place("Van")
	_check(absf(van.global_position.x - park_x) < 1.0, "the van waits at the P by the International")
	await _place_leader(van.global_position.x)
	map.board(van)
	_check(game.get_flag(&"quest_geoff", "") == "done" and game.get_flag(&"quest_cafe", "") == "active"
		and map.hud._objective.text.contains("Café De Kat"), "in with Geoff: chapter C, the gig (%s)" % map.hud._objective.text)
	map._cooldown = 0.0
	map.leave_vehicle()
	van.global_position.x = van_home        # (back by the storage for the tests after)
	van.save_position()


func _finish_talk() -> void:
	var n := 0
	while map.dialogue.is_open and n < 30:
		await _tap("interact")
		await _frames(2)
		n += 1
	await _frames(25)


func _test_international_door() -> void:
	var door = _place("InternationalDoor")
	var lm = map.find_child("International", true, false)
	var sp: Vector2 = lm.span() if lm else Vector2.ZERO
	_check(lm != null and lm.piece == &"lm_international" and door.global_position.x > sp.x and door.global_position.x < sp.y
		and absf(sp.y - map.get_node("Zones/RedLight").global_position.x) < 1.0,
		"Hotel-Café International stands where the red light district starts, its door in the middle (%s)" % [sp])
	var target := [""]
	router.transition_started.connect(func(p): target[0] = p, CONNECT_ONE_SHOT)
	await _place_leader(door.global_position.x)
	await _tap("interact")
	_check(target[0] == "res://scenes/levels/the_international.tscn", "its door leads into The International")
	await _frames(60)
	for n in root.get_children():
		if n.name != "Game" and n.name != "SceneRouter" and n.name != "Audio" and n != map:
			n.queue_free()
	router.is_transitioning = false
	await _frames(5)


func _test_bikes() -> void:
	var bikes = _place("Bikes")
	await _place_leader(bikes.global_position.x)
	await _tap("interact")
	await _frames(2)
	# Members with bike art ride on their own sprite; the others on the placeholder bike.
	var all_ride: bool = map.band.members.all(func(m): return m.visible and m.sprite.sprite_frames.has_animation(&"bike_pedal"))
	_check(map.vehicle == bikes and all_ride, "E at the bikes: the whole band rides")
	Input.action_press("move_right")
	await _frames(90)
	var speed: float = bikes.velocity.x
	await _frames(90)
	var bike_zoom: float = map.zoom
	var lx: float = map.leader.global_position.x
	var gaps: Array = map.followers.map(func(f): return int(lx - f.global_position.x))
	_check(gaps.all(func(g): return g > 5 and g < 220) and map.followers.all(func(f): return f.anim == &"bike_pedal" or f.anim == &"bike_roll"),
		"riding: everyone on their own bike, a loose group behind the leader %s" % [gaps])
	Input.action_release("move_right")
	_check(absf(speed - bikes.top_speed()) < 5.0, "bikes ride at their top speed (%.0f px/s)" % speed)
	_check(bike_zoom < 2.25, "on the bikes at speed: the wider city view (%.2f)" % bike_zoom)
	await _frames(150)
	var spread: Array = map.followers.map(func(f): return int(map.leader.global_position.x - f.global_position.x))
	var sorted_gaps := spread.duplicate()
	sorted_gaps.sort()
	_check(sorted_gaps[0] > 8 and sorted_gaps[-1] - sorted_gaps[0] > 40, "stopped: they roll up and stop each at their own distance %s" % [spread])
	await _tap("interact")
	await _frames(2)
	_check(map.vehicle == null and bikes.visible and absf(bikes.global_position.x - map.leader.global_position.x) < 2.0,
		"E anywhere: off the bikes, they stay parked there")


func _test_van() -> void:
	var van = _place("Van")
	_check(map.at_parking(van.global_position.x), "the van waits at a P spot (x %.0f, by the storage)" % van.global_position.x)
	van.global_position.x = _place("ParkingStudio").global_position.x
	await _place_leader(van.global_position.x)
	await _tap("interact")
	await _frames(2)
	_check(map.vehicle == van and not map.leader.visible, "E at the van: the band drives off")
	_check(map.radio.is_on and map.hud._radio.text.begins_with("Radio: "), "the radio comes on in the van (%s)" % map.hud._radio.text)
	_check(audio.music_hushed() and van.riders.size() == map.party.size(),
		"in the van only the radio plays, and the %d of them sit in it (%d at the windows)" % [map.party.size(), van.riders.size()])
	_check(van.driver == _place("Geordie").sprite_frames and not _place("Geordie").visible,
		"Geordy gets in and drives the van (gone from the storage)")
	var station: int = map.radio.channel
	await _tap("use_item")
	_check(map.radio.channel == (station + 1) % 5 and map.hud._radio.text.contains(map.radio.now_playing()),
		"R: the next station on the dial (%s)" % map.radio.now_playing())
	map.radio.channel = 4
	await _tap("use_item")
	await _frames(40)
	var rs = map.radio._player.stream
	_check(map.radio.channel == 0 and map.radio.now_playing().contains("ChillX") and rs is AudioStreamOggVorbis and map.radio._player.playing,
		"after 5 (off) back to 1: ChillX plays (%s)" % map.radio.now_playing())
	Input.action_press("move_right")
	await _frames(150)
	var speed: float = van.velocity.x
	Input.action_release("move_right")
	_check(absf(speed - map.veh_cfg.city_speed) < 5.0, "in town the van keeps to the city limit (%.0f px/s)" % speed)
	_check(map.zoom >= map.cam_cfg.zoom_van - 0.01, "driving in town the view stays close (%.2f, never past %.1fx)" % [map.zoom, map.cam_cfg.zoom_van])
	await _frames(30)
	var coasted: float = van.velocity.x
	_check(coasted > speed * 0.6 and coasted < speed - 5.0, "letting go coasts (%.0f -> %.0f px/s)" % [speed, coasted])
	Input.action_press("move_left")
	await _frames(20)
	Input.action_release("move_left")
	_check(van.velocity.x < coasted - 150.0 and not van._skids.is_empty(), "steering back brakes hard, wheels lock: skid marks (%.0f px/s)" % van.velocity.x)
	var zoom_now: float = map.zoom
	await _frames(330)                          # let it roll to a stop and wait
	_check(map.zoom > zoom_now + 0.05, "standing still in the van: the camera eases in (%.2f -> %.2f)" % [zoom_now, map.zoom])
	var x_back: float = van.global_position.x
	van.global_position.x = 2500.0              # out of town, on the motorway, before the windmills end
	Input.action_press("move_right")
	await _frames(300)
	Input.action_release("move_right")
	_check(map.zoom >= map.cam_cfg.zoom_van - 0.02 and map.birds.active, "on the motorway the view still stays close (%.2f), birds" % map.zoom)
	_check(van.global_position.y > map.GROUND_Y + 2.0, "heading east on the motorway the van keeps to the lower lane (%.1f)" % (van.global_position.y - map.GROUND_Y))
	# Overtaking: something slower ahead in its lane, it takes the other one and comes back after.
	var lanes = load("res://scripts/world/road_lanes.gd")
	var front = map.get_node("TrafficFront")
	var back = map.get_node("TrafficBack")
	for t in [front, back]:
		t.set_process(false)
		t._cars.clear()
	van.global_position.x = 3000.0
	Input.action_press("move_right")
	await _frames(90)
	var own: int = map.veh_cfg.van_lane
	var y_own: float = lanes.y(van.global_position.x, 1.0, own)
	_check(absf(van.global_position.y - map.GROUND_Y - y_own) < 1.5, "the van keeps to its own motorway lane (%.1f, lane %.1f)" % [van.global_position.y - map.GROUND_Y, y_own])
	front._cars.append([van.global_position.x + 170.0, 1.0, 40.0, 0, Color.WHITE, 0.0, 1, own, 40.0, 1.0])
	var passed := false
	for i in 60:
		await _frames(1)
		passed = passed or map._van_side != own
	_check(passed, "a slower car ahead in its lane: the van moves over to overtake")
	await _frames(150)
	_check(map._van_side == own and van.global_position.x > front._cars[0][0] + 60.0, "past it, the van goes back to its own lane")
	Input.action_release("move_right")
	for t in [front, back]:
		t.set_process(true)
	var zoom_before: float = map.zoom
	van.global_position.x = map.scenic_from - 1500.0   # past the last windmill: the road trip
	Input.action_press("move_left")
	await _frames(600)
	Input.action_release("move_left")
	_check(map.target_zoom_at(van.global_position.x) == map.cam_cfg.zoom_road and map.zoom < zoom_before - 0.2,
		"past the last windmill the road trip opens up, ever so slowly (%.2f -> %.2f)" % [zoom_before, map.zoom])
	_check(van.global_position.y < map.GROUND_Y - 2.0, "heading west the van keeps to the upper lane (%.1f)" % (van.global_position.y - map.GROUND_Y))
	van.global_position.x = x_back
	await _frames(240)
	await _frames(70)
	await _tap("interact")
	await _frames(2)
	_check(map.vehicle == van, "outside a P spot you can't get out (x %.0f)" % van.global_position.x)
	var spot = _place("ParkingVenue")
	van.global_position.x = spot.global_position.x
	await _frames(20)
	await _tap("interact")
	await _frames(2)
	_check(map.vehicle == null and map.leader.visible and not audio.music_hushed(), "at the venue's P sign the band gets out (the music comes back)")
	_check(_place("Geordie").visible, "out of the van: Geordy is back at the storage")
	_check(absf(float(game.get_flag(&"van_x", 0.0)) - spot.global_position.x) < 1.0, "the van's parking spot is remembered")


func _test_package() -> void:
	var pkg = _place("PackageEast")
	var before: int = game.coins
	await _place_leader(pkg.global_position.x - 20.0)
	Input.action_press("move_right")
	await _frames(15)
	Input.action_release("move_right")
	_check(game.coins == before + 10 and pkg.collected, "a package gives 10 coins")


func _test_return_from_gig() -> void:
	# As if the band just walked out of the level's last door.
	map.queue_free()
	await _frames(2)
	game.set_flag(&"cafe_finished")
	router.pending_spawn = &"VenueDoor"
	map = await _load_map()
	var door = _place("VenueDoor")
	var spot = _place("ParkingVenue")
	_check(absf(map.leader.global_position.x - door.global_position.x) < 1.0, "back from the gig: the band stands at the venue door")
	_check(absf(_place("Van").global_position.x - spot.global_position.x) < 1.0, "the van is where it was parked")
	_check(_place("PackageEast").collected, "a collected package stays collected")
	_check(map.hud._objective.text.begins_with("Tour day 1 complete!") and _place("Geordie").marker() == "",
		"the gig played: Tour day 1 complete! (%s)" % map.hud._objective.text)


func _test_studio_door() -> void:
	var door = _place("StudioDoor")
	var target := [""]
	router.transition_started.connect(func(p): target[0] = p, CONNECT_ONE_SHOT)
	await _place_leader(door.global_position.x)
	await _tap("interact")
	_check(target[0] == "res://scenes/levels/base.tscn", "the studio door leads into the band's base")
	await _frames(60)
	# The transition loads the level on top in --script mode; start fresh.
	for n in root.get_children():
		if n.name != "Game" and n.name != "SceneRouter" and n.name != "Audio" and n != map:
			n.queue_free()
	router.is_transitioning = false
	await _frames(5)


func _test_storage_gate() -> void:
	var gate = _place("StorageGate")
	_check(absf(_place("Geordie").global_position.x - gate.global_position.x) < 160.0, "Geordy waits in front of the storage")
	_check(gate.is_open(), "after chapter B the gate stays open")
	var target := [""]
	router.transition_started.connect(func(p): target[0] = p, CONNECT_ONE_SHOT)
	await _place_leader(gate.global_position.x)
	await _tap("interact")
	_check(target[0] == "res://scenes/levels/storage.tscn", "the open gate leads into the storage (the garage-to-be)")
	await _frames(60)
	for node in root.get_children():
		if node.name != "Game" and node.name != "SceneRouter" and node.name != "Audio" and node != map:
			node.queue_free()
	router.is_transitioning = false
	# The storage's yard door leads back out to the storage gate.
	map.queue_free()
	await _frames(2)
	router.pending_spawn = &"StorageGate"
	map = await _load_map()
	gate = _place("StorageGate")
	_check(absf(map.leader.global_position.x - gate.global_position.x) < 1.0, "back out of the storage: at the gate")


func _test_venue_door() -> void:
	var door = _place("VenueDoor")
	var target := [""]
	router.transition_started.connect(func(p): target[0] = p, CONNECT_ONE_SHOT)
	await _place_leader(door.global_position.x)
	await _tap("interact")
	_check(target[0] == "res://scenes/levels/soundcheck.tscn", "the venue door leads into the soundcheck")


# --- Helpers ---------------------------------------------------------------

func _load_map():
	var m = load("res://scenes/world/world_map.tscn").instantiate()
	root.add_child(m)
	await _frames(5)
	return m


func _place_leader(x: float) -> void:
	_release_all()
	map.place_band(x, 1.0)
	await _frames(25)                       # interact cooldown + area overlap


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame


func _release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failures += 1


## A place on the map by name (they sit in district folders under Places).
func _place(node_name: String):
	return map.get_node("Places").find_child(node_name, true, false)
