extends SceneTree
## One-off (2026-12-11), kept for the record: builds scenes/levels/sync_signal.tscn,
## "Static Between Stations": Sync Signal (chapter D, after the soundcheck and
## the van-radio film). Design: docs/level-sync-signal.md. Rooms, left to right:
##   SplitFrequency  R1  phase zone + waveform platforms, Lever A (Joep's shaft),
##                       Lever B (Nikki's bridge), the heavy plate: the frequency gate
##   CarrierLock     R2  vertical: three armed levers (stomp, bridge, wall-jump),
##                       scan-line platforms, a patrolling hunter: the waveform staircase
##   EchoSync        R3  the Core (three cats, 3 s), Echo Doubles, the trap floor
##   PhaseGauntlet   R4  carrier lasers, Jay's bass wall bypass, the dual hold corridor
##   MasterSync      R5  the four-way sync (plate, cable, stomp, power node), the Elite Hunter
## Every hack panel holds its room's Signal Rewire board
## (resources/minigames/rewire_puzzles/); the finale's is mandatory.
## 2026-12-11 (later): the rooms are wider (the splits in each _room call: a
## walk from the van to the first phase floor, room before each exit), and
## the backs are the SpriteCook scenery (StaticScenery, presets r1..r5).
## Run: godot --headless --path . --script res://tools/scene_edits/2026_12_11_make_sync_signal.gd
## It overwrites the level: after that, edit it in the editor.

const PATH := "res://scenes/levels/sync_signal.tscn"
const T := 24
const GAP := 6                              # tiles between rooms

enum Bs { STONE, TOWER, VENT }
enum Mood { SPLIT, CARRIER, ECHO, GAUNTLET, MASTER }
enum Mat { GLASS, FRAGILE_WALL, WOOD, CRACKED_FLOOR, THICK_WALL, THICK_FLOOR }
enum HZ { WATER, LIVE, KO }
enum Look { PLANK, STEEL, GRATE }
enum PM { PHASE, WAVEFORM, SCANLINE, ALWAYS }
enum LM { HOLD, ARMED }
enum LZ { SWEEP_Y, SWEEP_X, ROTATE, FIXED }

const P_ST := "res://scripts/props/static/"
const P_SC := "res://scripts/props/soundcheck/"
const PUZ := "res://resources/minigames/rewire_puzzles/%s.tres"

var scene: Node2D
var tm: TileMapLayer
var rooms: Node2D
var backs: Node2D
var room: Node2D
var ox := 0
var pad := 0
var cursor := 0
var _splits := {}                           # this room's added columns (see _room)
var style := Bs.STONE
var cfg: Resource
var _n := 0


func _initialize() -> void:
	cfg = load("res://resources/config/sync_signal_config.tres")
	scene = Node2D.new()
	scene.name = "SyncSignal"
	scene.set_script(load("res://scripts/levels/sync_signal.gd"))
	backs = _add(scene, Node2D.new(), "Backdrops")
	tm = TileMapLayer.new()
	tm.tile_set = load("res://resources/tiles/amwoods_tileset.tres")
	tm.visible = false
	_add(scene, tm, "Ground")
	rooms = _add(scene, Node2D.new(), "Rooms")
	_split_frequency()
	_carrier_lock()
	_echo_sync()
	_phase_gauntlet()
	_master_sync()
	scene.set("start_room", NodePath("Rooms/SplitFrequency"))
	scene.set("start_spawn", NodePath("Rooms/SplitFrequency/Start"))
	scene.set("party_only", false)
	scene.set("hide_missing", false)
	scene.set("music", &"static_ambient")
	scene.set("solo_respawn", false)
	scene.set("doors_move_active_only", false)
	scene.set("showstopper_start", 1)
	scene.set("shows_missing", false)
	scene.set("echo_room", NodePath("Rooms/EchoSync"))
	scene.set("elite_hunter", NodePath("Rooms/MasterSync/EliteHunter"))
	scene.set("finale_lock", NodePath("Rooms/MasterSync/FinaleLock"))
	scene.set("finale_panel", NodePath("Rooms/MasterSync/PowerNodeHack"))
	scene.set("master_switch", NodePath("Rooms/MasterSync/MasterSwitch"))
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


# --- R1: Split Frequency (52 x 18, 88 wide since the walk was added) -------------------------------------------------------

func _split_frequency() -> void:
	_room("SplitFrequency", 52, 18, Mood.SPLIT, {11: 28, 47: 8})
	_solid(0, 0, 51, 0)
	_solid(0, 1, 0, 14)
	_solid(51, 1, 51, 14)
	_solid(0, 15, 11, 17)                   # where the van landed
	_solid(26, 15, 30, 17)
	_solid(31, 17, 32, 17)                  # the plate's pit (out of the hunter's sight)
	_solid(33, 15, 51, 17)
	_marker("Start", 10, 15)
	_obj(P_ST + "static_van.gd", "Van", _f(5, 15), Node2D)
	_npc("Geordie", 8, 15, "Geordie", ["Radio's dead. Van's fine. Engine's fine. Us? Not so sure.",
		"The gate over there wants three things at once: two levers and someone heavy on the plate.",
		"I'll mind the van. Shout if you need me. I'll be on the radio."])
	_sign(10, 3, "SPLIT FREQUENCY", "The floor phases with the signal. The gate needs\nLever A, Lever B and the plate, all at once.")
	# the phase zone: the floor comes and goes, the waveforms rise while it's gone
	_hazard("Void", HZ.KO, _p(12, 16), Vector2(14 * T, 2 * T))
	_plat("PhaseFloor", PM.PHASE, 12, 15, 14, {"size": Vector2(14 * T, 12), "stable_flag": &"r1_stable"})
	_plat("Wave1", PM.WAVEFORM, 14, 12, 3, {"one_way": true, "stable_flag": &"r1_stable"})
	_plat("Wave2", PM.WAVEFORM, 18, 10, 3, {"one_way": true, "stable_flag": &"r1_stable"})
	_plat("Wave3", PM.WAVEFORM, 22, 8, 3, {"one_way": true, "stable_flag": &"r1_stable"})
	_ledge(25, 28, 8)                       # Nikki's launch ledge (height 7)
	_voice("Voice1", &"static_1", 27, 8, ["...this is Kat FM... ninety-nine point... do you read...",
		"...the signal splits here. Two hands, one weight, one moment..."])
	# the heavy plate in its pit (Jay or the Germ)
	_obj(P_SC + "pressure_plate.gd", "Plate", Vector2(ox + _c(32) * T, (17 + pad) * T), Area2D, {"min_power": 4, "width": 48.0})
	# the mid platform (height 6): Lever B, over a 5-tile gap from the launch ledge
	_solid(34, 9, 37, 9)
	_lever("LeverB", 36, 9, LM.HOLD, "B")
	# the hunter: dormant, its cone to the right; a bridge up > 6 s wakes it
	_hunter("Hunter", 36, 12, {"asleep": true, "start_dir": 1.0})
	# Joep: the hack ledge, the crawl vent into the shaft, the wall-jump to Lever A
	_ledge(37, 38, 6, Look.GRATE)
	_hack("StabiliseHack", 37.5, 6, "r1_split_frequency", &"r1_stable", "The floor holds!")
	_solid(39, 4, 39, 13)                   # the shaft's left wall: a 1-tile vent under it
	_vent(39, 14)
	_solid(42, 4, 42, 11)                   # the right wall, the gate under it
	_solid(42, 3, 46, 3)                    # the high ledge
	_lever("LeverA", 45, 3, LM.HOLD, "A")
	var gate := _obj(P_ST + "frequency_door.gd", "Gate", Vector2(ox + _c(42) * T + 12, (15 + pad) * T), StaticBody2D,
		{"size": Vector2(20, 3 * T), "open_flag": &"r1_gate_open"})
	_obj(P_ST + "sync_lock.gd", "GateLock", _f(38, 15), Node2D, {"sources": _np(["../LeverA", "../LeverB", "../Plate"]),
		"hold_time": cfg.r1_hold, "sets_flag": &"r1_gate_open", "targets": _np(["../" + gate.name]), "title": "GATE"})
	_checkpoint("C1", 45, 15)
	_door("ToR2", 49, 15, "../../CarrierLock/FromR1")


# --- R2: Carrier Lock (28 x 32, vertical) --------------------------------------------------

func _carrier_lock() -> void:
	_room("CarrierLock", 28, 32, Mood.CARRIER, {5: 8})
	_solid(0, 0, 27, 0)
	_solid(0, 1, 0, 31)
	_solid(27, 1, 27, 31)
	_solid(1, 29, 7, 31)
	_solid(10, 29, 26, 31)
	_solid(8, 31, 9, 31)
	_door("FromR1", 3, 29, "../../SplitFrequency/ToR2")
	_checkpoint("C2", 5, 29)
	_sign(12, 25, "CARRIER LOCK", "Three levers, each armed for a few seconds.\nAll three at once: the way up.")
	var lw := {"window": cfg.r2_window, "window_hacked": cfg.r2_window_hacked, "window_flag": &"r2_hacked"}
	_lever("Lever1", 8.5, 31, LM.ARMED, "1", lw)    # under the weak floor (drawn first: hidden)
	_breakable("WeakFloor", Mat.CRACKED_FLOOR, 8, 29, 9, 30, {"id": &"r2_weak_floor"})
	_plat("Scan1", PM.SCANLINE, 11, 27, 3, {"one_way": true, "offset": 0.0})
	_plat("Scan2", PM.SCANLINE, 7, 25, 3, {"one_way": true, "offset": 1.2})
	_plat("Scan3", PM.SCANLINE, 10, 23, 3, {"one_way": true, "offset": 2.4})
	_solid(1, 21, 8, 21)                    # the near side (mid height)
	_hack("WindowHack", 3, 21, "r2_carrier_lock", &"r2_hacked", "Window +1.5 s, patrol shown")
	_solid(16, 21, 26, 21)                  # across the 7-tile gap
	_lever("Lever2", 18, 21, LM.ARMED, "2", lw)
	_hunter("Hunter", 9, 18, {"patrol_tiles": 6.0, "start_dir": 1.0, "trail_flag": &"r2_hacked"})
	# Joep's wall-jump shaft (c25-26) to the safe alcove with Lever 3
	_solid(24, 11, 24, 17)
	_solid(20, 11, 23, 11)
	_solid(20, 8, 24, 8)
	_lever("Lever3", 22, 11, LM.ARMED, "3", lw)
	_obj(P_ST + "sync_lock.gd", "StairLock", _f(22, 21), Node2D, {"sources": _np(["../Lever1", "../Lever2", "../Lever3"]),
		"sets_flag": &"r2_stairs", "title": "CARRIER"})
	# the waveform staircase (for good once all three were armed together)
	var steps := [[17, 19], [13, 17], [17, 15], [13, 13], [16, 11], [17, 9], [17, 7]]
	for i in steps.size():
		_plat("Stair%d" % i, PM.ALWAYS, steps[i][0], steps[i][1], 3, {"one_way": true, "appear_flag": &"r2_stairs"})
	_solid(20, 5, 26, 5)
	_door("ToR3", 25, 5, "../../EchoSync/FromR2")


# --- R3: Echo Sync (40 x 22) ---------------------------------------------------------------

func _echo_sync() -> void:
	_room("EchoSync", 40, 22, Mood.ECHO, {4: 10, 33: 6})
	_solid(0, 0, 39, 0)
	_solid(0, 1, 0, 17)
	_solid(39, 1, 39, 17)
	_solid(0, 18, 7, 21)
	_hazard("Void", HZ.KO, _p(8, 19), Vector2(7 * T, 3 * T))       # 7 tiles between the bridge anchors
	_solid(15, 18, 27, 21)
	_obj(P_ST + "echo_trap_floor.gd", "TrapFloor", Vector2(ox + _c(29.5) * T, (20 + pad) * T), StaticBody2D,
		{"substance": Mat.CRACKED_FLOOR, "size": Vector2(3 * T, 2 * T), "id": &"r3_trap"})
	_hazard("TrapPit", HZ.KO, _p(28, 20), Vector2(3 * T, 2 * T))
	_solid(31, 18, 39, 21)
	_door("FromR2", 2, 18, "../../CarrierLock/ToR3")
	_sign(9, 4, "ECHO SYNC", "Three cats on the Core for 3 seconds.\nStay too long in the open and the echoes come.")
	_solid(1, 13, 5, 13)                    # the upper-left balcony (Joep)
	_hack("SpawnerHack", 3, 13, "r3_echo_sync", &"r3_spawner_off", "One spawner down!")
	var exit_gate := _obj(P_ST + "frequency_door.gd", "ExitGate", Vector2(ox + _c(37) * T + 12, (18 + pad) * T), StaticBody2D,
		{"size": Vector2(20, 3 * T), "open_flag": &"core_synced"})
	_solid(37, 1, 37, 14)
	_obj(P_ST + "sync_core.gd", "Core", Vector2(ox + _c(21) * T, (18 + pad) * T), Area2D,
		{"width": 6.0 * T, "cats": cfg.r3_core_cats, "hold": cfg.r3_core_time, "targets": _np(["../" + exit_gate.name])})
	_obj(P_ST + "echo_spawner.gd", "Spawner1", _f(16, 18), Node2D, {"disabled_flag": &"r3_spawner_off"})
	_obj(P_ST + "echo_spawner.gd", "Spawner2", _f(26, 18), Node2D)
	_obj(P_ST + "echo_spawner.gd", "Spawner3", _f(35, 18), Node2D)
	_voice("CalmNode", &"", 24.5, 18, [], {"node": true})
	_voice("Voice2", &"static_2", 33, 18, ["...we played here once... the crowd sang it back to us...",
		"...don't stand still. They copy what they hear..."])
	_checkpoint("C3", 32, 18)
	_door("ToR4", 38, 18, "../../PhaseGauntlet/FromR3")
	var safe: Array[Rect2] = [Rect2(ox, 0, _c(8) * T, (19 + pad) * T)]   # the entrance and the balcony
	scene.set("echo_safe", safe)


# --- R4: Phase Gauntlet (64 x 14) ----------------------------------------------------------

func _phase_gauntlet() -> void:
	_room("PhaseGauntlet", 64, 14, Mood.GAUNTLET, {5: 14, 53: 10})
	_solid(0, 0, 63, 0)
	_solid(0, 1, 0, 10)
	_solid(63, 1, 63, 10)
	_solid(0, 11, 63, 13)
	_door("FromR3", 2, 11, "../../EchoSync/ToR4")
	_sign(4, 3, "PHASE GAUNTLET", "Hold both levers: the field goes dark for a few seconds.\nJay: that wall's all bass.")
	var l1 := _laser("Sweep1", LZ.SWEEP_Y, _p(7, 2), {"length": 10.0 * T, "travel": 8.0 * T, "period": 5.0})
	# the left lever (x 22, mid height), Geoff's node beside it
	_ledge(18, 19, 9, Look.GRATE)
	_ledge(21, 23, 7, Look.GRATE)
	_lever("LeverL", 22, 7, LM.HOLD, "L")
	# the mezzanine over the bypass; Jay's bass wall closes the bypass
	_ledge(25, 26, 9, Look.GRATE)
	_solid(27, 8, 42, 8)
	_ledge(43, 43, 8, Look.GRATE)           # a hatch up from the bypass
	_solid(44, 8, 48, 8)
	_breakable("BassWall", Mat.FRAGILE_WALL, 27, 9, 27, 10, {"id": &"r4_bass_wall"})
	_ledge(43, 43, 10, Look.GRATE)          # the step under the hatch
	_obj("res://scripts/props/static/clear_signal_fragment.gd", "Fragment", Vector2(ox + _c(37) * T + 12, (10 + pad) * T + 12), Area2D)
	_hunter("TunnelHunter", 31, 11, {"patrol_tiles": 8.0, "start_dir": 1.0})
	# the densest field (over the mezzanine)
	var f1 := _laser("Field1", LZ.SWEEP_X, _p(29, 1), {"length": 7.0 * T, "travel": 6.0 * T, "period": 3.5})
	var f2 := _laser("Field2", LZ.ROTATE, _p(38, 1), {"length": 7.0 * T, "angle_deg": 60.0, "sweep_deg": 60.0, "period": 4.5})
	var f3 := _laser("Field3", LZ.SWEEP_Y, _p(31, 2), {"length": 6.0 * T, "travel": 5.0 * T, "period": 4.0, "phase": 0.5})
	_lever("LeverR", 46, 8, LM.HOLD, "R")
	_voice("ShutNode", &"", 24, 11, [], {"node": true, "targets": _np(["../" + l1.name, "../" + f1.name, "../" + f2.name, "../" + f3.name])})
	_obj(P_ST + "sync_lock.gd", "CorridorLock", _f(26, 11), Node2D, {"sources": _np(["../LeverL", "../LeverR"]),
		"pulse_time": cfg.r4_corridor, "once_flag": &"r4_synced", "title": "CORRIDOR",
		"targets": _np(["../" + f1.name, "../" + f2.name, "../" + f3.name])})
	# behind the field: the hack (its stepping stone solidifies once the levers held together)
	_plat("HackStep", PM.ALWAYS, 45, 6, 2, {"one_way": true, "appear_flag": &"r4_synced"})
	_solid(47, 4, 49, 4)
	_hack("EmitterHack", 48, 4, "r4_phase_gauntlet", &"r4_hacked", "Final emitter weakened!")
	_laser("FinalLaser", LZ.SWEEP_Y, _p(51, 2), {"length": 8.0 * T, "travel": 8.0 * T, "period": 4.5, "weaken_flag": &"r4_hacked"})
	_hunter("EndHunter", 56, 8, {"asleep": true, "start_dir": -1.0})
	_door("ToR5", 61, 11, "../../MasterSync/FromR4")


# --- R5: Master Sync (36 x 28) ----------------------------------------------------------------

func _master_sync() -> void:
	_room("MasterSync", 36, 28, Mood.MASTER, {5: 8})
	_solid(0, 0, 35, 0)
	_solid(0, 1, 0, 24)
	_solid(35, 1, 35, 24)
	_solid(0, 25, 15, 27)
	_solid(16, 26, 18, 27)
	_solid(19, 25, 35, 27)
	_door("FromR4", 2, 25, "../../PhaseGauntlet/ToR5")
	_checkpoint("C5", 4, 25)
	_sign(4, 16, "MASTER SYNC", "Plate, cable, stomp and power node:\nall four live together unlock the Master Switch.")
	_obj(P_SC + "pressure_plate.gd", "Plate", Vector2(ox + _c(6.5) * T, (25 + pad) * T), Area2D, {"min_power": 4, "width": 3.0 * T})
	_obj(P_ST + "stomp_trigger.gd", "Damper", Vector2(ox + _c(17.5) * T, (25 + pad) * T), StaticBody2D,
		{"size": Vector2(3 * T, T), "live_time": cfg.finale_overlap})
	# the climb to the switch (2-tile steps: anyone)
	for l in [[9, 11, 23], [12, 14, 21], [9, 11, 19], [12, 14, 17], [9, 11, 15], [10, 12, 11]]:
		_ledge(l[0], l[1], l[2], Look.GRATE)
	_ledge(13, 20, 13, Look.GRATE)          # the switch base: Nikki casts the cable from its right end
	_solid(14, 9, 20, 9)                    # the master switch's platform (high centre)
	_obj(P_ST + "cable_link.gd", "Cable", Vector2(ox + _c(21) * T, (13 + pad) * T), Node2D, {"to": Vector2(5 * T, 0)})
	# the tower (right): power node ledge, the shaft, the hack ledge
	style = Bs.TOWER
	_solid(26, 13, 28, 13)
	_solid(29, 13, 34, 24)
	_solid(32, 6, 32, 10)
	_solid(29, 5, 32, 5)
	style = Bs.STONE
	var panel := _hack("PowerNodeHack", 30, 5, "finale_master_sync", &"master_power", "Power node armed!")
	panel.set("mandatory", true)
	panel.set("repatch", true)
	panel.set("live_time", cfg.finale_overlap)
	_obj(P_ST + "sync_lock.gd", "FinaleLock", _f(15.5, 9), Node2D, {"sources": _np(["../Plate", "../Cable", "../Damper", "../PowerNodeHack"]),
		"sets_flag": &"master_unlocked", "title": "MASTER"})
	_obj(P_ST + "master_switch.gd", "MasterSwitch", _f(17.5, 9), Area2D)
	_voice("FinalVoice", &"static_extra", 19.5, 9, ["...that's him... the singer... the station's back on air..."], {"hidden_until": &"geoff_final_switch"})
	_voice("Voice3", &"static_3", 24, 25, ["...the tower still hums... four hands on four strings...",
		"...when it's clear, follow the green path home..."])
	_laser("TowerLaser", LZ.SWEEP_X, _p(21, 14), {"length": 11.0 * T, "travel": 4.0 * T, "period": 5.0, "off_flag": &"static_cleared"})
	_hunter("EliteHunter", 22, 19, {"elite": true, "lurking": true, "hover_tiles": 6.0, "start_dir": -1.0})
	# the way out (green once the static clears)
	_plat("PathOut", PM.ALWAYS, 8, 7, 5, {"one_way": true, "appear_flag": &"static_cleared"})
	_solid(1, 6, 6, 6)
	_door("Exit", 2, 6, "", {"requires_flags": _sn([&"master_thrown"]), "locked_text": "The Master Switch first.",
		"target_scene": "res://scenes/world/world_map.tscn", "target_spawn": &"VenueDoor", "set_flag": &"sync_signal_finished"})


# --- helpers ----------------------------------------------------------------------------------

## `splits` {column: extra}: room to walk, added before that column (2026-12-11:
## "make the level bigger, it's okay if it's a bit of a walk"). Every column
## from there on moves right; a floor or ceiling over the split grows.
func _room(room_name: String, cols: int, rows: int, mood: int, splits := {}) -> Node2D:
	pad = maxi(0, 15 - rows)
	ox = cursor * T
	_splits = splits
	cols = int(_c(cols - 1)) + 1
	cursor += cols + GAP
	var h := (rows + pad) * T
	var art := Node2D.new()
	art.set_script(load("res://scripts/fx/static_scenery.gd"))
	art.set("rect", Rect2(ox, 0, cols * T, h))
	art.set("preset", StringName("r%d" % (mood + 1)))
	_add(backs, art, room_name + "Art")
	room = Node2D.new()
	room.set_script(load("res://scripts/levels/room.gd"))
	room.set("bounds", Rect2i(ox, 0, cols * T, h))
	_add(rooms, room, room_name)
	return room


## A column of the room as first designed -> where it is now (after the splits).
func _c(c: float) -> float:
	var out := c
	for at: int in _splits:
		if c >= at:
			out += _splits[at]
	return out


func _p(c: float, r: float) -> Vector2:
	return Vector2(ox + _c(c) * T, (r + pad) * T)


func _f(c: float, s: float) -> Vector2:
	return Vector2(ox + _c(c) * T + 12, (s + pad) * T)


func _solid(c0: int, r0: int, c1: int, r1: int) -> void:
	var base := ox / T
	c0 = int(_c(c0))
	c1 = int(_c(c1))
	for c in range(c0, c1 + 1):
		for r in range(r0, r1 + 1):
			tm.set_cell(Vector2i(base + c, r + pad), 0, Vector2i(12, 0))
	var b := Node2D.new()
	b.set_script(load("res://scripts/levels/static_block.gd"))
	b.position = Vector2(ox + c0 * T, (r0 + pad) * T)
	b.set("size", Vector2((c1 - c0 + 1) * T, (r1 - r0 + 1) * T))
	b.set("style", style)
	_add(room, b, "Block%d_%d" % [base + c0, r0 + pad])


## A crawl vent's grille (visual): one tile, Joep only.
func _vent(c: int, r: int) -> void:
	var b := Node2D.new()
	b.set_script(load("res://scripts/levels/static_block.gd"))
	b.position = _p(c, r) + Vector2(0, 2)
	b.set("size", Vector2(T, 4))
	b.set("style", Bs.VENT)
	b.z_index = -1
	_add(room, b, "Vent%d_%d" % [c, r])


func _ledge(c0: int, c1: int, row: int, look := Look.STEEL) -> Node:
	return _obj(P_SC + "one_way_ledge.gd", "Ledge%d_%d" % [c0, row], _p(c0, row), StaticBody2D,
		{"size": Vector2((_c(c1) - _c(c0) + 1) * T, 8), "look": look})


func _plat(node_name: String, mode: int, c: float, r: float, w: int, props := {}) -> Node:
	props["mode"] = mode
	if not props.has("size"):
		props["size"] = Vector2(w * T, 10)
	return _obj(P_ST + "signal_platform.gd", node_name, _p(c, r), StaticBody2D, props)


func _lever(node_name: String, c: float, s: float, mode: int, label: String, props := {}) -> Node:
	props["mode"] = mode
	props["label"] = label
	return _obj(P_ST + "sync_lever.gd", node_name, _f(c, s), Area2D, props)


func _hack(node_name: String, c: float, s: float, board: String, flag: StringName, effect: String) -> Node:
	return _obj(P_ST + "signal_hack_panel.gd", node_name, _f(c, s), Area2D,
		{"puzzle": load(PUZ % board), "sets_flag": flag, "effect_text": effect})


func _hunter(node_name: String, c: float, s: float, props := {}) -> Node:
	return _obj(P_ST + "frequency_hunter.gd", node_name, _f(c, s), CharacterBody2D, props)


func _laser(node_name: String, mode: int, pos: Vector2, props := {}) -> Node:
	props["mode"] = mode
	return _obj(P_ST + "carrier_laser.gd", node_name, pos, Node2D, props)


func _voice(node_name: String, id: StringName, c: float, s: float, lines: Array, props := {}) -> Node:
	props["id"] = id
	props["lines"] = PackedStringArray(lines)
	return _obj(P_ST + "residual_voice.gd", node_name, _f(c, s), Area2D, props)


func _npc(node_name: String, c: float, s: float, speaker: String, lines: Array) -> void:
	_obj("res://scripts/story/level_npc.gd", node_name, _f(c, s), Area2D, {"speaker": speaker,
		"frames": load("res://assets/sprites/characters/npc_geordie/npc_geordie_frames.tres"),
		"lines": PackedStringArray(lines), "face_left": true})


func _obj(script: String, node_name: String, pos: Vector2, type, props := {}) -> Node:
	var n: Node = type.new()
	n.set_script(load(script))
	n.position = pos
	for k: String in props:
		n.set(k, props[k])
	return _add(room, n, node_name)


func _marker(node_name: String, c: float, s: float) -> Node2D:
	var m := Marker2D.new()
	m.position = _f(c, s)
	return _add(room, m, node_name)


func _door(node_name: String, c: float, s: float, target: String, props := {}) -> Node:
	var d := _obj("res://scripts/levels/door.gd", node_name, _f(c, s), Area2D, props)
	if target != "":
		d.set("target_door", NodePath(target))
	return d


func _sign(c: float, r: float, title: String, hint: String) -> void:
	_n += 1
	_obj("res://scripts/venue/venue_sign.gd", "Sign%d" % _n, _p(c, r), Node2D, {"title": title, "hint": hint})


func _checkpoint(node_name: String, c: float, s: float, props := {}) -> void:
	_obj("res://scripts/levels/checkpoint.gd", node_name, _f(c, s), Area2D, props)


func _hazard(node_name: String, mode: int, pos: Vector2, size: Vector2, props := {}) -> Node:
	props["mode"] = mode
	props["size"] = size
	return _obj(P_SC + "hazard_area.gd", node_name, pos, Area2D, props)


func _breakable(node_name: String, mat: int, c0: int, r0: int, c1: int, r1: int, props := {}) -> Node:
	props["substance"] = mat
	props["size"] = Vector2((_c(c1) - _c(c0) + 1) * T, (r1 - r0 + 1) * T)
	var pos := Vector2(ox + (_c(c0) + _c(c1) + 1) * T / 2.0, (r1 + 1 + pad) * T)
	return _obj("res://scripts/props/breakable.gd", node_name, pos, StaticBody2D, props)


func _np(paths: Array) -> Array[NodePath]:
	var out: Array[NodePath] = []
	for p in paths:
		out.append(NodePath(p))
	return out


func _sn(names: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(names)
	return out


func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node, true)
	node.owner = scene
	return node
