extends SceneTree
## Headless checks for "Static Between Stations": Sync Signal
## (scenes/levels/sync_signal.tscn, docs/level-sync-signal.md), the comic film
## into the Static (scenes/story/static_transition.tscn) and the Static map
## between them (scenes/world/static_map.tscn). Exits 1 on failure.
##   the start, the hack panels (Joep only; backing out leaves them usable;
##   solving applies the effect), Split Frequency's three-way gate and its
##   hunter, Carrier Lock's armed levers, Echo Sync's echoes, trap floor and
##   Core, Phase Gauntlet's lasers and corridor, the four-way Master Sync, the
##   Master Switch and the ranking; the film's length, colour shift and skip;
##   the map's tower door, water, camera and scenery; the rooms' scenery.
## Run: godot --headless --path . --script res://tests/test_sync_signal.gd
## Game classes stay untyped (see test_level.gd).

const EXPECTED_CHECKS := 134
const LEVEL := "res://scenes/levels/sync_signal.tscn"
const FILM := "res://scenes/story/static_transition.tscn"
const MAP := "res://scenes/world/static_map.tscn"
const T := 24.0

var failures := 0
var checks := 0
var game
var router
var lv


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	router = root.get_node("SceneRouter")
	lv = await _load()
	_test_start()
	await _test_hack_panel()
	await _test_split_frequency()
	await _test_carrier_lock()
	await _test_echo_sync()
	await _test_phase_gauntlet()
	await _test_master_sync()
	_test_ranking()
	lv.queue_free()
	await _frames(2)
	await _test_film()
	await _test_static_map()
	await _test_arrived_map()
	await _test_level_selection()

	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func _m(id: StringName):
	return lv.band.member_by_id(id)


func _room(n: String):
	return lv.get_node("Rooms/" + n)


## Put `m` (parked) at `pos` in room `r`, settle.
func _put(m, r: String, pos: Vector2) -> void:
	lv.move_member(m, _room(r), pos)
	m.velocity = Vector2.ZERO


func _test_start() -> void:
	_check(lv.band.members.size() == 5, "all five in the Static")
	_check(lv.room_of_member(lv.band.active).name == "SplitFrequency", "the band starts in Split Frequency")
	var rooms := ["SplitFrequency", "CarrierLock", "EchoSync", "PhaseGauntlet", "MasterSync"]
	_check(rooms.all(func(n): return lv.has_node("Rooms/" + n)), "five rooms, in order")
	var cp_script = load("res://scripts/levels/checkpoint.gd")
	var flagged := {}
	for n in lv.find_children("*", "Area2D", true, false):
		if n.get_script() == cp_script:
			var r = lv.room_at(n.global_position)
			if r:
				flagged[r.name] = true
	_check(flagged.size() == rooms.size(), "a checkpoint in every room, Phase Gauntlet included (%d)" % flagged.size())
	_check(lv.showstopper_charges == 1, "Geoff has his Showstopper")
	_check(lv.find_child("Geordie", true, false) == null and lv.find_child("Van", true, false) == null,
		"no Geordy, no van: they stayed behind on the map")
	var panels: Array = lv.get_tree().get_nodes_in_group(&"hack_panel")
	_check(panels.size() == 5 and panels.all(func(p): return p.puzzle != null), "a hack panel with its own board in every room")
	_check(panels.filter(func(p): return p.mandatory).size() == 1 and lv.get_node("Rooms/MasterSync/PowerNodeHack").mandatory,
		"only the finale's hack is mandatory")
	var finale = lv.get_node("Rooms/MasterSync/PowerNodeHack").puzzle
	var others: Array = panels.filter(func(p): return not p.mandatory)
	_check(others.all(func(p): return p.puzzle.nodes.size() < finale.nodes.size()) and finale.max_wire_length > 0,
		"the finale's board is the hardest (most nodes, short wires)")


func _test_hack_panel() -> void:
	var panel = lv.get_node("Rooms/SplitFrequency/StabiliseHack")
	var jay = _m(&"jay")
	var joep = _m(&"joep")
	panel.interact(jay, lv)
	await _frames(2)
	_check(panel.minigame == null and panel.said == "Needs Joep", "anyone else: \"Needs Joep\", no minigame")
	_check(not panel.can_hack(jay) and panel.can_hack(joep), "only Joep can hack it")
	_check(panel.hack(joep), "Joep's channel ends: the panel takes it")
	await _frames(2)
	var mg = panel.minigame
	_check(mg != null and mg.grid.puzzle == panel.puzzle and paused, "the minigame opens with the panel's board, the game pauses")
	mg.cancel()
	await _frames(3)
	_check(panel.minigame == null and not panel.solved and not paused, "backed out: closed, the game runs on")
	_check(panel.can_interact(joep) and not lv.flag(&"r1_stable"), "...and the panel stays usable, no effect")
	panel.hack(joep)
	await _frames(2)
	mg = panel.minigame
	var n := 0
	while not mg.grid.is_solved() and n < 200:
		mg.hint()
		n += 1
	await _seconds(1.8)
	_check(panel.solved and lv.flag(&"r1_stable"), "solved: the permanent effect (the phase zone stabilised)")
	_check(not panel.can_interact(joep), "a solved panel (not a re-patch one) is done")
	var floor_p = lv.get_node("Rooms/SplitFrequency/PhaseFloor")
	var wave = lv.get_node("Rooms/SplitFrequency/Wave1")
	await _seconds(3.5)                     # past a strong spell into the weak one
	_check(floor_p.solid_now and wave.solid_now, "stable: the phase floor and the waveforms both hold")


func _test_split_frequency() -> void:
	var room := "SplitFrequency"
	var plate = lv.get_node("Rooms/SplitFrequency/Plate")
	var a = lv.get_node("Rooms/SplitFrequency/LeverA")
	var b = lv.get_node("Rooms/SplitFrequency/LeverB")
	var gate = lv.get_node("Rooms/SplitFrequency/Gate")
	var hunter = lv.get_node("Rooms/SplitFrequency/Hunter")
	_check(gate.solid, "the frequency gate starts shut")
	_check(hunter.state == 0, "the hunter starts dormant")
	var germ = _m(&"germ")
	var joep = _m(&"joep")
	var nikki = _m(&"nikki")
	_put(germ, room, plate.global_position + Vector2(0, -4))
	_put(joep, room, a.global_position + Vector2(0, -2))
	_put(nikki, room, b.global_position + Vector2(0, -2))
	await _frames(20)
	_check(plate.is_live(), "the Germ holds the heavy plate down")
	a.interact(joep, lv)
	await _seconds(0.6)
	_check(a.is_live() and gate.solid, "one lever and the plate: still shut")
	b.interact(nikki, lv)
	await _seconds(0.2)
	_check(gate.solid, "all three, but not yet for 0.4 s")
	await _seconds(0.5)
	_check(not gate.solid and lv.flag(&"r1_gate_open"), "A + B + plate held together: the gate opens")
	a.interact(joep, lv)                    # let go
	await _frames(3)
	_check(not gate.solid and not a.is_live(), "letting go: the gate stays open")
	# the hunter: its cone, the bridge rule, a slap
	var jay = _m(&"jay")
	jay.global_position = hunter.eye() + Vector2(2 * T, 14)
	_check(hunter.in_cone(jay), "a cat in front of the hunter is in its cone")
	jay.global_position = hunter.eye() + Vector2(-3 * T, 14)
	_check(not hunter.in_cone(jay), "...behind it isn't")
	var nb = load("res://scripts/props/note_bridge.gd").new()
	nb.sustained = true
	lv.add_child(nb)
	nb.global_position = hunter.global_position + Vector2(-6 * T, -2 * T)
	hunter._look_for_cats(3.0)
	_check(hunter.state == 0, "a bridge up 3 s: still dormant")
	hunter._look_for_cats(3.5)
	_check(hunter.state == 2, "a bridge up over 6 s wakes it")
	nb.queue_free()
	var x0: float = hunter.global_position.x
	hunter.take_hit(0, hunter.global_position + Vector2(-20, 0), 0.0, &"slap")
	await _seconds(0.4)
	_check(hunter.state == 4 and hunter.global_position.x > x0 + T, "Jay's slap knocks it back and stuns it")
	hunter.persuade(_m(&"geoff"))
	_check(hunter.state == 7 and not hunter.beam_on, "Geoff talks to it: it listens instead of hunting")
	lv.get_node("Rooms/SplitFrequency").reset_state()
	await _frames(2)


func _test_carrier_lock() -> void:
	var l1 = lv.get_node("Rooms/CarrierLock/Lever1")
	var l2 = lv.get_node("Rooms/CarrierLock/Lever2")
	var l3 = lv.get_node("Rooms/CarrierLock/Lever3")
	var weak = lv.get_node("Rooms/CarrierLock/WeakFloor")
	var stair = lv.get_node("Rooms/CarrierLock/Stair0")
	_check(not weak.is_broken and weak.break_by(&"stomp"), "the Germ's stomp breaks the weak floor over Lever 1")
	var jay = _m(&"jay")
	l1.interact(jay, lv)
	_check(l1.is_live() and is_equal_approx(l1.armed_left, 4.0), "a pulled lever is armed for 4 s")
	await _seconds(4.2)
	_check(not l1.is_live(), "...then it springs back")
	lv.set_flag(&"r2_hacked")
	l1.interact(jay, lv)
	_check(is_equal_approx(l1.armed_left, 5.5), "after the room's hack: 5.5 s")
	var hunter = lv.get_node("Rooms/CarrierLock/Hunter")
	_check(hunter._trail_shown(), "...and the hunter's patrol trail shows")
	await _seconds(1.0)
	l2.interact(jay, lv)
	await _frames(2)
	_check(not stair.solid_now, "two of three armed: no staircase")
	l3.interact(jay, lv)
	await _frames(3)
	_check(lv.flag(&"r2_stairs"), "all three armed together: the carrier locks")
	await _seconds(0.7)
	_check(stair.solid_now, "the waveform staircase is up")
	await _seconds(5.0)
	_check(stair.solid_now, "...for good")


func _test_echo_sync() -> void:
	var band = lv.band
	var nikki = _m(&"nikki")
	var core = lv.get_node("Rooms/EchoSync/Core")
	_put(nikki, "EchoSync", core.global_position + Vector2(-2 * T, -4))
	band.switch_to(band.members.find(nikki), true)
	await _seconds(1.5)
	_check(lv.live_echoes().is_empty(), "1.5 s in the open: no echo yet")
	await _seconds(0.8)
	var echoes: Array = lv.live_echoes()
	_check(echoes.size() == 1 and echoes[0].source == nikki, "over 2 s in the open: an echo of Nikki comes out")
	await _seconds(2.2)
	_check(lv.live_echoes().size() == 2, "...another 2 s: a second one")
	var e = lv.live_echoes()[0]
	band.switch_to(band.members.find(_m(&"joep")), true)
	await _frames(2)
	_check(lv.live_echoes().is_empty() and not e.alive, "switching cats breaks every echo")
	# the hack shuts the left spawner
	lv.set_flag(&"r3_spawner_off")
	_check(lv.get_node("Rooms/EchoSync/Spawner1").is_disabled() and not lv.get_node("Rooms/EchoSync/Spawner2").is_disabled(),
		"the balcony hack shuts one of the three spawners")
	# the trap floor
	var trap = lv.get_node("Rooms/EchoSync/TrapFloor")
	var echo = load("res://scripts/props/static/echo_double.gd").spawn(lv, trap.global_position + Vector2(0, -2 * T - 4), nikki)
	echo.calm(10.0)                          # stays put over the trap
	await _frames(3)
	_check(echo.alive, "an echo on the weak floor")
	trap.break_by(&"stomp")
	await _frames(3)
	_check(not echo.alive, "the floor gives way: the echo falls into the void")
	# the Core
	var exit_gate = lv.get_node("Rooms/EchoSync/ExitGate")
	_put(nikki, "EchoSync", core.global_position + Vector2(-6 * T, -4))   # off the Core
	var three := [_m(&"jay"), _m(&"germ"), _m(&"geoff")]
	for i in 3:
		_put(three[i], "EchoSync", core.global_position + Vector2((i - 1) * 40.0, -4))
	await _seconds(1.5)
	_check(core.fill > 0.3 and not core.done, "three cats on the Core: the meter fills")
	_put(three[2], "EchoSync", core.global_position + Vector2(5 * T, -4))
	await _frames(3)
	_check(core.fill == 0.0, "one steps off: it empties (3 s straight)")
	_put(three[2], "EchoSync", core.global_position + Vector2(40, -4))
	await _seconds(3.4)
	_check(core.done and lv.flag(&"core_synced"), "three cats for 3 s: the Core syncs")
	await _seconds(0.8)
	_check(not exit_gate.solid, "the beam opens the way out")
	_put(nikki, "EchoSync", core.global_position + Vector2(-3 * T, -4))
	band.switch_to(band.members.find(nikki), true)
	await _seconds(2.4)
	_check(lv.live_echoes().is_empty(), "no more echoes once the Core's in sync")


func _test_phase_gauntlet() -> void:
	var sweep = lv.get_node("Rooms/PhaseGauntlet/Sweep1")
	var f1 = lv.get_node("Rooms/PhaseGauntlet/Field1")
	var fin = lv.get_node("Rooms/PhaseGauntlet/FinalLaser")
	var s = sweep.segment()
	var mid: Vector2 = sweep.to_global((s[0] + s[1]) / 2.0)
	_check(sweep.touches(mid) and not sweep.touches(mid + Vector2(0, 2 * T)), "a carrier laser touches its own line, not two tiles off")
	var jay = _m(&"jay")
	_put(jay, "PhaseGauntlet", mid + Vector2(0, 14))
	jay.global_position = mid + Vector2(0, 14)
	var hp: int = jay.health.hp
	await _frames(2)
	_check(jay.health.hp < hp, "the beam hurts")
	sweep.suppress(2.0)
	_check(not sweep.is_on() and not sweep.touches(mid), "suppressed: off")
	var w_before: float = fin.width()
	lv.set_flag(&"r4_hacked")
	var blink := []
	for i in 40:
		fin._t = i * 0.1
		blink.append(fin.is_on())
	_check(fin.width() < w_before * 0.6 and blink.has(true) and blink.has(false), "the hack leaves the final emitter thin and blinking")
	_check(lv.get_node("Rooms/PhaseGauntlet/BassWall").break_by(&"slap"), "Jay's slap opens the bypass")
	var ll = lv.get_node("Rooms/PhaseGauntlet/LeverL")
	var lr = lv.get_node("Rooms/PhaseGauntlet/LeverR")
	var step = lv.get_node("Rooms/PhaseGauntlet/HackStep")
	var germ = _m(&"germ")
	var geoff = _m(&"geoff")
	_put(germ, "PhaseGauntlet", ll.global_position + Vector2(0, -2))
	_put(geoff, "PhaseGauntlet", lr.global_position + Vector2(0, -2))
	await _frames(10)
	ll.interact(germ, lv)
	_check(f1.is_on() and not step.solid_now, "one lever held: the field's still live")
	lr.interact(geoff, lv)
	await _frames(3)
	_check(not f1.is_on() and is_equal_approx(snappedf(f1.suppressed_left, 0.5), 4.0), "both held: a 4 s safe corridor through the densest field")
	await _seconds(0.7)
	_check(lv.flag(&"r4_synced") and step.solid_now, "held together once: the hack's step solidifies")
	await _seconds(3.6)
	_check(f1.is_on(), "the corridor closes again")
	var node = lv.get_node("Rooms/PhaseGauntlet/ShutNode")
	var ok: bool = node.persuade(geoff)
	var shut := [sweep, f1, lv.get_node("Rooms/PhaseGauntlet/Field2"), lv.get_node("Rooms/PhaseGauntlet/Field3")].filter(
		func(l): return l.suppressed_left > 5.0)
	_check(ok and shut.size() == 1, "Geoff's node shuts the nearest emitter for 6 s")


func _test_master_sync() -> void:
	var sw = lv.get_node("Rooms/MasterSync/MasterSwitch")
	var lock = lv.get_node("Rooms/MasterSync/FinaleLock")
	var plate = lv.get_node("Rooms/MasterSync/Plate")
	var cable = lv.get_node("Rooms/MasterSync/Cable")
	var damper = lv.get_node("Rooms/MasterSync/Damper")
	var panel = lv.get_node("Rooms/MasterSync/PowerNodeHack")
	var elite = lv.get_node("Rooms/MasterSync/EliteHunter")
	var geoff = _m(&"geoff")
	var germ = _m(&"germ")
	var joep = _m(&"joep")
	_check(not elite.visible, "the Elite Hunter isn't out yet")
	sw.interact(geoff, lv)
	_check(not sw.is_thrown and not lv.flag(&"master_thrown"), "the Master Switch is locked")
	_put(germ, "MasterSync", plate.global_position + Vector2(0, -4))
	await _seconds(0.3)
	_check(plate.is_live() and lock.live_count() == 1, "the plate is live (one of four)")
	await _seconds(1.2)
	_check(elite.visible and lv.elite_out, "the first live source brings the Elite Hunter out")
	_check(elite.elite and elite.hp == 5 and elite.cone_tiles() > 8.0, "...wider cone, more HP")
	var nb = load("res://scripts/props/note_bridge.gd").new()
	nb.sustained = true
	lv.add_child(nb)
	nb.global_position = cable.anchor_a() + Vector2(-6, 0)   # cast from the switch base's end
	await _frames(2)
	_check(cable.is_live(), "Nikki's bridge between the anchors: the cable's live")
	damper.on_stomp(germ)
	_check(damper.is_live(), "the stomp kicks the damper")
	await _seconds(2.7)
	_check(not damper.is_live(), "...for 2.5 s")
	panel.solve(joep)
	await _frames(2)
	_check(lock.live_count() == 3 and not lv.flag(&"master_unlocked"), "power node armed, damper spent: three of four")
	await _seconds(2.7)
	_check(not panel.is_live() and panel.can_hack(joep), "the arming fades; Joep can re-patch it (no second puzzle)")
	_check(panel.hack(joep) and panel.minigame == null and panel.is_live(), "a re-patch arms it again")
	damper.on_stomp(germ)
	await _frames(3)
	_check(lv.flag(&"master_unlocked"), "all four within 2.5 s: the Master Switch unlocks")
	lv.set_flag(&"showstopper_used")
	lv.set_flag(&"voice_static_1")
	var voice = lv.get_node("Rooms/MasterSync/FinalVoice")
	_check(not voice.visible, "the extra voice is silent")
	sw.interact(geoff, lv)
	await _frames(3)
	_check(sw.is_thrown and lv.flag(&"master_thrown") and lv.flag(&"geoff_final_switch"), "Geoff throws it after his Showstopper")
	_check(lv.flag(&"static_cleared") and voice.visible, "the clearing wave: the static lifts, one more voice")
	_check(not lv.get_node("Rooms/MasterSync/TowerLaser").is_on() and elite.state == 8, "the lasers die, the hunters fade")
	await _frames(3)
	_check(lv.get_node("Rooms/MasterSync/PathOut").solid_now, "the solid path out")
	nb.queue_free()


func _test_ranking() -> void:
	var voices: Array = lv.voice_ids()
	_check(voices.size() == 3, "three residual voices count for Completed")
	var f := {&"clear_fragment": true, &"geoff_final_switch": true}
	_check(lv.ranking(f, voices).title == "FINISHED", "a voice missed: Finished")
	for v in voices:
		f[StringName("voice_%s" % v)] = true
	_check(lv.ranking(f, voices).title == "COMPLETED", "every voice, the fragment, Geoff's switch: Completed")
	f[&"geoff_final_switch"] = false
	_check(lv.ranking(f, voices).title == "FINISHED", "someone else threw the switch: Finished")
	_check(lv.has_method(&"present_result"), "the exit shows the result")


func _test_film() -> void:
	_check(ResourceLoader.exists(FILM), "the van-radio film exists")
	var film = load(FILM).instantiate()
	_check(film.total_time() <= 85.0 and film.total_time() >= 65.0, "the comic film runs 65-85 s (%.1f)" % film.total_time())
	_check(not film.BEATS.any(func(b): return b[0] == "tower") and film.BEATS[-1][0] == "title",
		"no tower page (the map's intro has that now); the title card last")
	_check(not film.LINES.any(func(l): return l[3].contains("complaint")), "nobody complains in the van: they're scared")
	_check(film.CUTS.size() >= 8 and film.LIGHTNING.size() >= 8 and ResourceLoader.exists("res://audio/sfx/thunder.wav")
		and ResourceLoader.exists("res://audio/sfx/static_burst.wav") and ResourceLoader.exists("res://assets/static/film/rip.webp"),
		"the chaos: hard cuts, lightning and thunder, the radio flat out, the world ripping open")
	root.add_child(film)
	await _seconds(1.0)
	_check(film.beat_name() != "", "it plays its beats (%s)" % film.beat_name())
	film.t = 32.0
	var wild: float = film.chaos()
	film.t = 5.0
	_check(wild > 0.9 and film.chaos() == 0.0, "calm in the city, wild when the radio turns")
	film.t = 1.0
	var arts := {}
	for page: String in film.PAGES:
		for p: Array in film.PAGES[page]:
			if ResourceLoader.exists(film.ART % p[0]):
				arts[p[0]] = true
	_check(arts.size() >= 10, "the pages are painted panels (%d pictures)" % arts.size())
	film.t = 5.0
	var city: float = film.shift()
	film.t = film.total_time() - 2.0
	_check(city < 0.05 and film.shift() > 0.95, "city colours first, the Static's at the end")
	film.t = 1.0
	var target: Array = []
	film.finished.connect(func(path: String) -> void: target.append(path))
	film.go_on = false                      # the test stays here
	film.skip()
	await _frames(3)
	_check(target == [MAP], "skip: on to the Static map")
	film.queue_free()
	var sc := FileAccess.get_file_as_string("res://scenes/levels/soundcheck.tscn")
	_check(sc.contains("static_transition.tscn") and sc.contains("cafe_finished"), "the soundcheck's exit leads into the film")


## The Static overworld: the road from the van to the tower, which leads into
## Sync Signal; its own scenery, water and a 1x camera.
func _test_static_map() -> void:
	_check(ResourceLoader.exists(MAP), "the Static map exists")
	router.pending_spawn = &""
	game.level_flags = {}
	game.set_flag(&"static_map_arrived", false)
	var m = load(MAP).instantiate()
	root.add_child(m)
	await _frames(5)
	await _test_arrival(m)
	var door = m.find_child("TowerDoor", true, false)
	_check(door != null and door.target_scene == LEVEL, "the tower door leads into Sync Signal")
	_check(m.find_child("Start", true, false) != null and m.find_child("Band", true, false) != null, "the map has Start and the band")
	_check(_is(m.find_child("Water", true, false), "static_water.gd"), "the Static sea mirrors the sky")
	var sc = m.find_child("Scenery", true, false)
	_check(_is(sc, "static_scenery.gd") and sc.preset == "map" and sc.layers().size() >= 15, "the Static scenery: its own sky, moon, peaks and road")
	var life = m.find_child("StaticLife", true, false)
	_check(_is(life, "static_life.gd"), "the Static map has procedural life and ground detail")
	var kinds := {}
	var by_zone := {}
	if life != null:
		for p in life._props:
			kinds[p["kind"]] = true
			by_zone[StaticStrip.zone_at(float(p["x"]))] = true
	var named := ["mote", "crack", "reed", "firefly", "glint", "salt", "gull", "heron", "smoke", "debris", "ripple", "marker"]
	var have := 0
	for k in named:
		if kinds.has(k):
			have += 1
	_check(have == named.size(), "every kind of Static life is drawn (%d/%d)" % [have, named.size()])
	_check(by_zone.size() >= 10, "life scatters across all ten zones (%d)" % by_zone.size())
	var zone_node = m.find_child("StaticZone", true, false)
	_check(_is(zone_node, "static_zone.gd"), "zone borders are named on the Static road")
	var eye = null
	for l in sc.layers():
		if String(l.get("tex", "")).ends_with("eye_open.png"):
			eye = l
			break
	_check(eye != null and eye.get("watch") == Vector2(6600.0, 9600.0), "the eye holds its stare over its shore")
	_check(m.band.camera.zoom.is_equal_approx(Vector2.ONE), "the map is seen at map scale (1x)")
	m.queue_free()
	await _frames(2)
	var l = await _load()
	var rooms := {}
	for node in l.find_children("*", "Node2D", true, false):
		if _is(node, "static_scenery.gd") and not node.layers().is_empty():
			rooms[node.preset] = true
	_check(rooms.size() == 5, "each Sync Signal room has its own Static scenery (%d)" % rooms.size())
	l.queue_free()
	await _frames(2)


## The arrival: the van crawls in from the west with everyone inside, breaks
## down, they get out; a skip lands on the end; then the game.
func _test_arrival(m) -> void:
	var a = m.get_node_or_null("Arrival")
	var van = m.find_child("Van", true, false)
	var sc = m.find_child("Scenery", true, false)
	_check(a != null and a.playing, "the Static map opens with the arrival")
	_check(sc.rect.size.x >= 9600.0 and van.global_position.x < 2000.0 and van.global_position.x > 300.0,
		"the map is twice as long: the van comes in from the west (%d)" % van.global_position.x)
	_check(m.band.members.all(func(b): return not b.visible) and van.riders.size() == 5 and van.driver != null,
		"everyone's in the van, Geordy at the wheel")
	_check(m.is_busy and m.band.locked, "nobody plays during the film")
	var x0: float = van.global_position.x
	await _seconds(0.5)
	_check(van.global_position.x > x0 and not van.broken, "the van drives east, slowly (%.0f px/s)" % ((van.global_position.x - x0) / 0.5))
	var stop: float = a.van_x(a.T_STOP)
	_check(a.van_x(a.T_BREAK - 1.0) < stop and is_equal_approx(stop, a.van_x(a.T_STOP + 5.0)) and a.T_BREAK > a.T_END * 0.3
		and a.T_BREAK < a.T_END * 0.6, "it breaks down halfway and stops at %d" % stop)
	_check(a.SOUNDS.any(func(s): return s[1] == &"van_groan") and ResourceLoader.exists("res://audio/sfx/van_groan.wav")
		and ResourceLoader.exists("res://audio/sfx/van_sputter.wav"), "the engine makes weird noises")
	var door_line: bool = a.LINES.any(func(l): return l[1] == &"geordie" and l[2].contains("door"))
	_check(door_line and a.LINES.any(func(l): return l[1] == &"geordie" and l[2].contains("stay with the van")),
		"Geordy sees a big door, and stays with the van")
	a.skipped = true
	await _frames(3)
	var geordie = m.find_child("Geordie", true, false)
	_check(van.broken and not van.lights and van.speed == 0.0 and is_equal_approx(van.global_position.x, stop),
		"a skip: the van dead where it stopped, smoking")
	_check(m.band.members.all(func(b): return b.visible and absf(b.global_position.x - stop) < 160.0),
		"everyone's out by the van")
	_check(geordie.visible and absf(geordie.global_position.x - stop - a.GEORDIE_AT) < 1.0 and geordie.lines.size() == a.FIX_LINES.size(),
		"Geordy at the bonnet, fixing it")
	_check(not m.is_busy and not m.band.locked and m.band.active.is_active and m.band.camera.target == m.band.active,
		"then the game starts")
	_check(game.get_flag(&"static_map_arrived"), "the arrival plays once")


## Back on the map after the arrival: straight in, the van where it broke down.
func _test_arrived_map() -> void:
	router.pending_spawn = &""
	var m = load(MAP).instantiate()
	root.add_child(m)
	await _frames(5)
	var van = m.find_child("Van", true, false)
	_check(not m.get_node("Arrival").playing and not m.is_busy and van.broken and m.band.members.all(func(b): return b.visible),
		"after the arrival: no film again, the van broken down")
	var sc = m.find_child("Scenery", true, false)
	_check(sc.layers().filter(func(l): return l.get("tex", "").ends_with("tower.png")).size() == 1,
		"one tower: the one at the end of the road")
	var cam = m.band.camera
	_check(sc.base_view == Vector2(640, 360) and cam.fixed_y == 180.0 and m.rooms()[0].bounds.size.y >= 360 + 2 * int(sc.overscan.y)
		and sc.overscan.y >= 45.0, "zoom crops one fixed picture: the view's middle holds, sky and sea past the edges")
	_check(cam.min_zoom == 0.8, "no wider than 80% here")
	m.queue_free()
	await _frames(2)
	# the arrival's shots are the same at the player's 80%, 100% and 120%
	var zooms := []
	for z in [0.8, 1.2]:
		game.set_flag(&"static_map_arrived", false)
		game.view_zoom = z
		game.view_zoom_shown = z
		var mz = load(MAP).instantiate()
		root.add_child(mz)
		await _frames(5)
		zooms.append(mz.band.camera.zoom.x)
		mz.queue_free()
		await _frames(2)
	game.view_zoom = 1.0
	game.view_zoom_shown = 1.0
	game.set_flag(&"static_map_arrived", true)
	_check(absf(zooms[0] - zooms[1]) < 0.01, "the arrival frames the same at any zoom (%.2f, %.2f)" % zooms)


## The title screen's level selection: chapter D, the film and each room.
func _test_level_selection() -> void:
	var title = load("res://scripts/ui/title_screen.gd")
	var want := {&"": "SplitFrequency", &"C2": "CarrierLock", &"C3": "EchoSync", &"FromR3": "PhaseGauntlet", &"C5": "MasterSync"}
	var d: Dictionary = title.story_flags("D")
	_check(d.get(&"cafe_finished", false) and d.get(&"quest_geoff") == "done", "chapter D: after the first gig")
	_check(title.LEVELS.any(func(l): return l[1] == FILM and l[3] == "D"), "the film is in the level selection")
	_check(title.LEVELS.any(func(l): return l[1] == MAP and l[3] == "D"), "the Static map is in the level selection")
	var n := 0
	for l: Array in title.LEVELS:
		if l[1] != LEVEL:
			continue
		lv = await _load(l[2])
		_check(lv.room_of_member(lv.band.active).name == want.get(l[2], "?"), "%s: starts in %s" % [l[0], want.get(l[2], "?")])
		n += 1
		lv.queue_free()
		await _frames(2)
	_check(n == 5, "five Sync Signal starts in the level selection (%d)" % n)


func _load(spawn := &""):
	router.pending_spawn = spawn
	game.level_flags = {}
	game.active_member = 3
	var l = load(LEVEL).instantiate()
	root.add_child(l)
	await _frames(5)
	return l


func _is(node, script_file: String) -> bool:
	return node != null and node.get_script() != null and String(node.get_script().resource_path).ends_with(script_file)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _seconds(s: float) -> void:
	await create_timer(s, true, true).timeout


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("  ok   " + label)
	else:
		print("  FAIL " + label)
		failures += 1
