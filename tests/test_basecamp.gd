extends SceneTree
## Headless checks for Chapter D, "The Lost Cats" (docs/plan-lost-cats-basecamp.md):
## the Static map east of the tower and the camp (Basecamp). Before Chapter D
## the road ends at the tower; in D Joep wakes alone by the sealed door with
## the gun, walks east into the village, and the Kingdom loop runs: scavenge
## (ScrapPile, the Bench's bonus), build at plots inside the shield's reach
## (BuildPlot, the Desk's tiers, antennas), dusk, night raiders on a schedule
## chewing on the shield, then the buildings, then the Desk (night lost),
## dawn. Static Sally freed from her booth moves in once there's a cot;
## fragments grow the shield; a knockout costs scrap. The strip's zones (StaticStrip).
## Run: godot --headless --path . --script res://tests/test_basecamp.gd
## Game classes stay untyped (see test_level.gd).

const EXPECTED_CHECKS := 50
const MAP := "res://scenes/world/static_map.tscn"

var failures := 0
var checks := 0
var game
var router


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	router = root.get_node("SceneRouter")
	_test_config()
	_test_strip()
	await _test_before_d()
	var m = await _test_wake()
	await _test_found(m)
	await _test_building(m)
	await _test_scavenging(m)
	await _test_night(m)
	await _test_sally_and_fragments(m)
	m.queue_free()
	await _frames(2)
	await _test_level_selection()
	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func _test_config() -> void:
	var cfg = load("res://scripts/resources/basecamp_config.gd").current()
	_check(cfg.desk_hp.size() == 4 and cfg.desk_cost[1].get("scrap") == 40 and cfg.desk_cost[3].get("tubes") == 8,
		"the Desk's four tiers and their costs (the design doc)")
	_check(cfg.wave(1).size() == 2 and cfg.wave(3).any(func(e): return e[1] == "brute"), "night 1 is short, night 3 brings a brute")
	var late: Array = cfg.wave(6)
	_check(late.size() == cfg.waves[-1].size() and int(late[0][3]) > int(cfg.waves[-1][0][3]), "past the list the last night repeats, bigger")


func _test_strip() -> void:
	var strip = load("res://scripts/basecamp/static_strip.gd")
	var z: Array = strip.zones()
	var joined := true
	var grounds := {}
	for i in z.size():
		grounds[z[i][3]] = true
		if i > 0:
			joined = joined and is_equal_approx(z[i][1], z[i - 1][2]) and z[i][3] != z[i - 1][3]
	_check(is_equal_approx(z[0][1], 0.0) and is_equal_approx(z[-1][2], 28800.0) and joined and z.size() >= 10,
		"the zones run the whole map (28,800 px), no gaps, no two grounds alike side by side")
	_check(grounds.size() >= 7 and grounds.keys().all(func(g): return ResourceLoader.exists("res://assets/static/map/" + g)),
		"at least seven kinds of ground, all drawn")
	var presets = load("res://scripts/fx/static_scenery_presets.gd")
	var short: Array = presets.layers(&"map", Vector2(9600, 360))
	var long: Array = presets.layers(&"map", Vector2(28800, 360))
	var spans = func(ls: Array) -> Array: return ls.filter(func(l): return l.has("span"))
	_check(spans.call(short).size() == 3 and spans.call(short).all(func(l): return l.span.y <= 9600.0)
		and spans.call(long).size() == z.size() and long.all(func(l): return not String(l.get("tex", "")).ends_with("/road.png")),
		"each zone brings its own ground (no one road under all of it)")
	var dishes = long.filter(func(l): return String(l.get("tex", "")).contains("dish"))
	_check(dishes.size() <= 6 and dishes.all(func(l): return not l.has("scatter") and float(l.get("rep", 0.0)) == 0.0),
		"the dishes are rare: a handful on the whole map, none repeating")
	var fs: Array = long.filter(func(l): return l.has("zone")).map(func(l): return l.f.x)
	var sorted := fs.duplicate()
	sorted.sort()
	_check(fs == sorted, "the zones' backdrops draw far before near")
	var tower = long.filter(func(l): return String(l.get("tex", "")).ends_with("tower.png"))
	_check(tower.size() == 1 and is_equal_approx(tower[0].at.x, 9360.0), "the tower stays where it was (x 9360)")
	_check(strip.zone_at(12600.0) == "village" and strip.zone_at(5000.0) == "poppy marsh" and strip.zone_at(30000.0) == "",
		"the camp is in the village")
	_check(presets.MAP_WATER > presets.MAP_FLOOR + 16.0 and presets.MAP_WATER <= strip.GROUND_BOTTOM,
		"the water comes up to the ground's front edge")


## Chapters A-C: no camp, the road ends at the tower.
func _test_before_d() -> void:
	game.clear_flags()
	game.set_flag(&"static_map_arrived", true)
	var m = await _load(&"")
	_check(m.find_child("Camp", true, false) == null and m.find_child("EastWall", true, false) != null,
		"before Chapter D: no camp, a wall behind the tower")
	_check(m.rooms()[0].bounds.end.x <= 9600 and m.band.members.size() == 5 and m.find_child("Van", true, false) != null,
		"the road ends at the tower; the band and the van as before")
	m.queue_free()
	await _frames(2)


func _test_wake():
	game.clear_flags()
	for f in [&"static_map_arrived", &"static_map_walked", &"lost_cats"]:
		game.set_flag(f, true)
	game.set_flag(&"gun_holder", &"joep")
	var m = await _load(&"Wake")
	var camp = m.find_child("Camp", true, false)
	var joep = m.band.active
	_check(camp != null and camp.active and m.find_child("EastWall", true, false) == null and m.rooms()[0].bounds.end.x >= 28800,
		"Chapter D: the camp is on, the road goes on east to 18,000")
	_check(m.band.members.size() == 1 and joep.profile.id == &"joep" and joep.inventory.has(&"freq_gun"),
		"Joep alone, with the frequency gun")
	var door = m.find_child("TowerDoor", true, false)
	_check(door.locked and absf(joep.global_position.x - door.global_position.x) < 60.0 and joep.health.hp == 1,
		"he wakes hurt by the tower door; it's sealed")
	_check(m.find_child("Van", true, false) == null and m.find_child("Geordie", true, false) == null and m.find_child("FreqGun", true, false) == null,
		"the van and Geordy are gone from where they broke down")
	_check(camp.phase == 0 and camp.hud != null, "no day and night yet: find shelter first")
	return m


func _test_found(m) -> void:
	var camp = m.find_child("Camp", true, false)
	var joep = m.band.active
	joep.global_position.x = camp.found_x + 10.0
	await _frames(3)
	_check(camp.phase == 1 and camp.day == 1 and camp.res[&"scrap"] == camp.cfg.start_res.scrap, "into the village: day 1, a bit of scrap")
	_check(is_equal_approx(camp.shield_hp, camp.shield_max()) and is_equal_approx(camp.shield_max(), 80.0)
		and joep.health.hp == joep.health.max_hp, "the broken Desk holds a small shield (80); Joep patched up")


func _test_building(m) -> void:
	var camp = m.find_child("Camp", true, false)
	var joep = m.band.active
	var desk = camp.desk_plot
	var far_antenna = _plot(camp, &"antenna", -330.0)
	_check(far_antenna.blocked() == "outside the shield" and desk.blocked().begins_with("short"),
		"a plot outside the shield can't be built; the Desk needs scrap")
	camp.res[&"scrap"] = 100
	camp.res[&"wire"] = 30
	desk.interact(joep, m)
	_check(desk.tier == 1 and camp.res[&"scrap"] == 60 and is_equal_approx(camp.shield_max(), 140.0)
		and is_equal_approx(camp.shield_radius(), 300.0), "the Desk stabilised: 40 scrap, shield 140, reach 300")
	var near_antenna = _plot(camp, &"antenna", -135.0)
	near_antenna.interact(joep, m)
	_check(near_antenna.tier == 1 and is_equal_approx(camp.shield_max(), 180.0) and is_equal_approx(camp.shield_radius(), 345.0),
		"an Antenna Mast: +40 shield, +15% reach")
	camp.res[&"scrap"] = 100
	_check(far_antenna.blocked() == "", "the wider reach takes in the far plot")
	_check(_plot(camp, &"lance", 330.0).blocked().begins_with("needs the Master Relay"), "the Signal Lance needs the Master Relay")
	_plot(camp, &"bench", 125.0).interact(joep, m)
	_check(camp.pile_scrap(4) == 5, "the Scavenger Bench: +25% scrap from the piles")


func _test_scavenging(m) -> void:
	var camp = m.find_child("Camp", true, false)
	var joep = m.band.active
	var pile = camp.piles.filter(func(p): return p.kind == &"wire")[0]
	joep.global_position = pile.global_position
	await _frames(2)
	var wire: int = camp.res[&"wire"]
	pile.interact(joep, m)
	await _seconds(camp.cfg.scavenge_time + 0.1)
	_check(pile.stock == camp.cfg.pile_stock - 1 and camp.find_children("*", "ResourceDrop", true, false).size() > 0,
		"E at a pile: a short dig, bits fly out")
	await _seconds(1.6)
	_check(camp.res[&"wire"] == wire + 2, "the bits fly to Joep and count (%d wire)" % camp.res[&"wire"])
	pile.interact(joep, m)
	joep.global_position.x += 200.0
	await _seconds(camp.cfg.scavenge_time + 0.1)
	_check(pile.stock == camp.cfg.pile_stock - 1, "walking off stops the dig")
	joep.global_position = camp.desk_plot.global_position + Vector2(-30, 0)
	await _frames(2)


func _test_night(m) -> void:
	var camp = m.find_child("Camp", true, false)
	var joep = m.band.active
	camp.phase_left = 0.0
	await _frames(2)
	_check(camp.phase == 2 and camp.darkness() >= 0.0, "the day ends in dusk")
	camp.phase_left = 0.0
	await _frames(2)
	_check(camp.phase == 3 and camp._spawns.size() == 4, "night 1: four mites on the way")
	camp.night_t = 30.0
	await _frames(3)
	_check(camp.raiders.size() == 4 and camp.raiders.all(func(r): return r.is_in_group(&"enemy")), "they come out of the rifts, both sides")
	var r = camp.raiders[0]
	var edge: float = camp.desk_x() + r.side * (camp.shield_radius() + 6.0)
	r.global_position.x = edge + r.side * 1.0
	var hp0: float = camp.shield_hp
	camp.cfg.desk_regen[1] = 0.0                # (no regen while we watch)
	await _seconds(0.5)
	_check(r.state == 1 and camp.shield_hp < hp0, "at the shield's edge a mite chews on it (%.1f -> %.1f)" % [hp0, camp.shield_hp])
	var scrap: int = camp.res[&"scrap"]
	_check(r.take_hit(1, joep.global_position) and not r.alive, "one zap and a mite is gone")
	await _seconds(1.6)
	_check(camp.res[&"scrap"] > scrap, "it leaves scrap behind")
	# the shield breaks: the nearest building on their side, then the Desk
	camp.damage_shield(9999.0)
	_check(not camp.shield_up() and camp.shield_broken, "the shield breaks")
	var west = camp.breach_target(camp.desk_x() - 600.0, -1.0)
	_check(west != null and west.kind == &"antenna" and west.global_position.x < camp.desk_x(), "west raiders go for the antenna first")
	var east = camp.breach_target(camp.desk_x() + 600.0, 1.0)
	_check(east != null and east.kind == &"bench", "east ones for the bench")
	west.damage(9999.0)
	_check(west.tier == 0 and is_equal_approx(camp.shield_max(), 140.0), "chewed down, the antenna's gone (shield max back to 140)")
	var scrap2: int = camp.res[&"scrap"]
	camp.desk_plot.damage(9999.0)
	_check(camp.phase == 4 and camp.nights_lost == 1 and camp.res[&"scrap"] < scrap2 and camp.raiders.is_empty(),
		"the Desk falls: the night is lost, scrap with it, the raiders dissolve")
	camp.phase_left = 0.0
	await _frames(2)
	_check(camp.phase == 1 and camp.day == 2 and camp.shield_up() and camp.piles.all(func(p): return p.stock == camp.cfg.pile_stock),
		"dawn: day 2, the shield back up, the piles full again")
	camp.cfg.desk_regen[1] = 2.0
	# a quiet night ends early
	camp._set_phase(3)
	camp._spawns.clear()
	await _frames(2)
	_check(camp.phase_left <= camp.cfg.quiet_night_cut, "no raiders left: dawn comes early")
	camp._set_phase(1)
	var before: int = camp.res[&"scrap"]
	camp._on_member_died(joep, &"hurt")
	var cp: Dictionary = m._checkpoints[m.room_of_member(joep)]
	_check(camp.res[&"scrap"] < before and absf(cp.position.x - camp.desk_x()) < 40.0 and cp.hp[joep] == joep.health.max_hp,
		"knocked out: some scrap lost, he comes to at the Desk")


func _test_sally_and_fragments(m) -> void:
	var camp = m.find_child("Camp", true, false)
	var joep = m.band.active
	var sally = m.find_child("Sally", true, false)
	var panel = m.find_child("SallyPanel", true, false)
	_check(sally != null and panel != null and panel.targets.size() == 1 and sally.global_position.x > 17000.0,
		"Static Sally in her booth at the far east, a panel to rewire")
	var regen: float = camp.shield_regen()
	panel.solve(joep)
	await _frames(2)
	_check(game.get_flag(&"sally_freed") and not game.get_flag(&"sally_home"), "rewired: she's free, but wants a bed first")
	camp.res[&"scrap"] = 50
	_plot(camp, &"cot", -80.0).interact(joep, m)
	await _frames(3)
	_check(game.get_flag(&"sally_home") and absf(sally.global_position.x - camp.desk_x()) < 150.0
		and is_equal_approx(camp.shield_regen(), regen + camp.cfg.sally_regen), "a cot: she moves into the camp and broadcasts (+regen)")
	var frag = m.find_child("Fragment2", true, false)
	var max0: float = camp.shield_max()
	joep.global_position = frag.global_position
	await _frames(3)
	_check(camp.res[&"fragments"] == 1 and is_equal_approx(camp.shield_max(), max0 + camp.cfg.fragment_shield),
		"a Clear Signal Fragment: +25 shield")


func _test_level_selection() -> void:
	var title = load("res://scripts/ui/title_screen.gd")
	var d2: Dictionary = title.story_flags("D2")
	_check(d2.get(&"lost_cats", false) and d2.get(&"gun_holder") == &"joep" and d2.get(&"cafe_finished", false),
		"chapter D2: after Sync Signal, Joep with the gun")
	var entries: Array = title.LEVELS.filter(func(l): return l[1] == MAP and l[3] == "D2")
	_check(entries.size() == 2 and entries.any(func(l): return l[2] == &"CampStart" and l[4].get(&"camp_found", false)),
		"two level-selection starts: Joep wakes, and the camp on day 1")
	game.clear_flags()
	for f in d2:
		game.set_flag(f, d2[f])
	game.level_flags = {&"camp_found": true}
	var m = await _load(&"CampStart")
	var camp = m.find_child("Camp", true, false)
	_check(camp.phase == 1 and absf(m.band.active.global_position.x - camp.desk_x()) < 80.0, "the camp start: day 1, by the Desk")
	m.queue_free()
	await _frames(2)


func _plot(camp, kind: StringName, dx: float):
	for p in camp.plots:
		if p.kind == kind and absf(p.global_position.x - camp.desk_x() - dx) < 1.0:
			return p
	return null


func _load(spawn: StringName):
	router.pending_spawn = spawn
	game.active_member = 3
	var m = load(MAP).instantiate()
	root.add_child(m)
	await _frames(5)
	return m


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _seconds(s: float) -> void:
	await create_timer(s, true, true).timeout


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("  ok   " + label)
	else:
		print("  FAIL " + label)
		failures += 1
