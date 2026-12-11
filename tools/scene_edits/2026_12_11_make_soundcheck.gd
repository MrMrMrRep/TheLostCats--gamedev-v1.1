extends SceneTree
## One-off (2026-12-11), kept for the record: builds scenes/levels/soundcheck.tscn,
## Level 1 "Soundcheck Gone Wrong" (chapter C, behind the Café De Kat door).
## Design: docs/level-1-soundcheck.md. Four of the band arrive in the rain
## (Geoff's missing: asleep in the green rooms). Rooms, left to right:
##   Alley      R0  the teaching alley: crate, pillars, slap wall, plate, live puddle, pit
##   Hub        R1  three floors and a freight lift; the side-quest NPCs; doors everywhere
##   LoadingBay R2  hanging ramp (slap the chain) + bridge, plate + goods lift, the fuse
##   Basement   R3  stomp down two floors, hack the gate, the chimney (boosted stomp), the breaker
##   Cellar     R4  water and gators, the thick wall (Four + Slap), the pump clog
##   FireEscape R5a light feet only: landings, crumbling steps, a wall-jump shaft, the gondola
##   NeonRoof   R5b the JAYATHECAT sign (blinking letters), wind, a roof guard, the hatch
##   GreenRooms R6  beams over a crowded corridor: hack + poke frees Geoff, his Showstopper clears it
##   Rig        R7  the lighting rig: catwalks, spotlights, truss B (counterweight), the winch
##   Gallery    R7G the counterweight plate (someone heavy parks on it)
##   Stage      R8  the truss over the pit, security, five cue marks, the encore
## Run: godot --headless --path . --script res://tools/scene_edits/2026_12_11_make_soundcheck.gd
## It overwrites the level: after that, edit it in the editor.

const PATH := "res://scenes/levels/soundcheck.tscn"
const T := 24
const GAP := 6                              # tiles between rooms

enum S { CONCRETE, WOOD, STEEL, STAGE, HIDDEN, MAHOGANY, STAIR, MOSAIC, CARPET, BOARDS }
enum Th { ALLEY, BRICK, BASEMENT, CELLAR, ROOF, BACKSTAGE, RIG, STAGE }
enum Mat { GLASS, FRAGILE_WALL, WOOD, CRACKED_FLOOR, THICK_WALL, THICK_FLOOR }
enum K { ALLEY_CAT, BOUNCER, DRONE, RAT, PIPE_CRAWLER, GATOR, PIGEON, ROOF_GUARD, ROADIE, RIGGER, THROWER, SECURITY }
enum HZ { WATER, LIVE, KO }
enum LM { LOOP, PING_PONG, WHILE_PRESSED, ON_SIGNAL }
enum Look { PLANK, STEEL, GRATE }

const P_ENEMY := "res://scripts/enemies/enemy.gd"
const P_SC := "res://scripts/props/soundcheck/"

var scene: Node2D
var tm: TileMapLayer
var rooms: Node2D
var backs: Node2D
var room: Node2D                            # the room being built
var ox := 0                                 # its x (px)
var pad := 0                                # sky rows above its row 0 (every room is at least 15 rows)
var cursor := 0                             # next room's first column
var style := S.CONCRETE                     # VenueBlock look for solid()
var _n := 0


func _initialize() -> void:
	scene = Node2D.new()
	scene.name = "Soundcheck"
	scene.set_script(load("res://scripts/levels/soundcheck.gd"))
	backs = _add(scene, Node2D.new(), "Backdrops")
	tm = TileMapLayer.new()
	tm.tile_set = load("res://resources/tiles/amwoods_tileset.tres")
	tm.visible = false
	_add(scene, tm, "Ground")
	rooms = _add(scene, Node2D.new(), "Rooms")
	_alley()
	_hub()
	_loading_bay()
	_basement()
	_cellar()
	_fire_escape()
	_neon_roof()
	_green_rooms()
	_rig()
	_gallery()
	_stage()
	scene.set("start_room", NodePath("Rooms/Alley"))
	scene.set("start_spawn", NodePath("Rooms/Alley/Start"))
	scene.set("party_only", false)
	scene.set("hide_missing", false)
	scene.set("music", &"level_tense")
	scene.set("solo_respawn", true)
	scene.set("doors_move_active_only", true)
	scene.set("showstopper_start", 0)
	scene.set("shows_missing", true)
	scene.set("geoff_spot", NodePath("Rooms/GreenRooms/GeoffSpot"))
	scene.set("green_gate", NodePath("Rooms/GreenRooms/GreenGate"))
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


# --- R0: the rainy alley ---------------------------------------------------------

func _alley() -> void:
	_room("Alley", 80, 15, Th.ALLEY)
	style = S.CONCRETE
	_solid(0, -pad, 0, 12)
	_solid(79, -pad, 79, 12)
	_solid(0, 13, 55, 14)
	_solid(62, 13, 79, 14)
	_marker("Start", 4, 13)
	_sign(6, 4, "SOUNDCHECK GONE WRONG", "Soundcheck at Café De Kat, and Geoff's gone missing.\n1-5 switch. A attack, B special. Doors take whoever's playing.")
	_npc("Driver", 9, 13, "driver", "Bus driver", Color("d9a441"), ["Lost your singer? Classic.", "Got a lucky pick? I'll run you round to the venue."], {"warp_to": NodePath("../../Hub/BusStop")})
	_obj("res://scripts/props/flight_case.gd", "Crate", _f(11, 13), CharacterBody2D)
	_solid(14, 10, 15, 12)                  # 3 high: Joep jumps it, the rest use the crate
	_sign(12, 6, "CRATES", "Jay and the Germ push (Power 4+).\nStand on it to get up the wall.")
	_solid(19, 12, 19, 12)                  # pillars: 1, 2, 3 high (who jumps what)
	_solid(22, 11, 23, 12)
	_solid(25, 10, 27, 12)
	_ledge(29, 31, 8)                       # double jump only (Joep)
	_coin(30, 8)
	_breakable("SlapWall", Mat.FRAGILE_WALL, 34, 10, 34, 12)
	_solid(34, -pad, 34, 9)
	_sign(31, 4, "SLAP", "Jay's slap (A or B) breaks thin walls.")
	_obj(P_SC + "pressure_plate.gd", "CablePlate", _f(36, 13), Area2D, {"min_power": 4, "latch_after": 3.0, "sets_flag": &"alley_cable_off"})
	_hazard("LivePuddle", HZ.LIVE, _p(38, 12) + Vector2(0, 10), Vector2(7 * T, 14), {"disabled_by_flag": &"alley_cable_off"})
	_sign(37, 6, "LIVE CABLE", "Someone heavy holds the plate 3 s:\nthe cable trips for good.")
	_ledge(40, 43, 9)
	_enemy("Cat", K.ALLEY_CAT, 41, 9, {"asleep": true, "patrol_tiles": 2.0})
	_solid(47, 1, 47, 9)                    # the alcove: wall-jump up between the walls
	_solid(50, 1, 50, 9)
	_ledge(48, 49, 4)
	_item("Beer", "beer", 48, 4)
	_coin(49, 4)
	_hazard("Pit", HZ.KO, _p(56, 13) + Vector2(0, 12), Vector2(6 * T, 36))
	_sign(53, 9, "PIT", "Nikki's bridge (B): 6 tiles.\nSwitch away and it keeps playing.")
	_ledge(62, 65, 5)
	_obj(P_SC + "rope_climb.gd", "Rope", _p(64, 5) + Vector2(12, 8), Area2D, {"length": 8.0 * T - 8.0})
	_ledge(53, 55, 3)
	_case(1, 54, 3)
	_checkpoint("C0b", 67, 13)
	_item("Sandwich", "sandwich", 71, 13)
	_panel("GatePanel", 73, 13, true, {"targets": _np([NodePath("../AlleyGate")])})
	_gate("AlleyGate", 75, 10, 12)
	_solid(75, -pad, 75, 9)
	_door("ToR1", 77, 13, "../../Hub/FromR0")
	for c in [6, 17, 21, 44, 60, 69]:
		_coin(c, 13)


# --- R1: the hub -------------------------------------------------------------------

func _hub() -> void:
	_room("Hub", 40, 18, Th.BRICK)
	style = S.CONCRETE
	_solid(0, 0, 39, 0)
	_solid(0, 1, 0, 15)
	_solid(39, 1, 39, 15)
	_solid(0, 16, 39, 17)
	style = S.WOOD
	_solid(8, 10, 14, 10)                   # middle floor (the lift shaft at 15-16)
	_solid(17, 10, 38, 10)
	_solid(1, 4, 14, 4)                     # top floor
	_solid(17, 4, 31, 4)
	_ledge(4, 5, 13)
	_ledge(34, 35, 7)
	_lift("FreightLift", 15, 16, 2, LM.PING_PONG, [Vector2.ZERO, Vector2(0, -6 * T), Vector2(0, -12 * T)], {"pause": 1.5, "label": "LIFT"})
	_marker("BusStop", 5, 16)
	_sign(1, 6, "THE HUB", "Three floors and a freight lift.\nThe roof door wants a fuse and the breaker on.")
	_door("FromR0", 2, 16, "../../Alley/ToR1")
	_door("ToR2", 8, 16, "../../LoadingBay/FromHub")
	_sign(8, 13, "LOADING BAY", "")
	_door("ToR3", 24, 16, "../../Basement/FromHub")
	_sign(24, 13, "BASEMENT", "")
	_door("ToSVC", 32, 16, "../../Gallery/FromHub", {"requires_flags": _sn([&"pump_running"]), "locked_text": "Flooded. Get the cellar pump running."})
	_sign(32, 13, "SERVICE", "")
	_door("FromPump", 37, 16, "../../Cellar/PumpLift")
	_npc("Engineer", 10, 10, "engineer", "Sound engineer", Color("8fb0d2"), ["Three amps out of tune. Joep or Nikki can calibrate them (E).", "One's here, one in the loading bay office, one on the roof."])
	_obj(P_SC + "quest_amp.gd", "Amp1", _f(12, 10), Area2D, {"amp_index": 1})
	_checkpoint("C1", 20, 10, {"rally": true})
	_npc("Stagehand", 23, 10, "stagehand", "Stage hand", Color("e07a2e"), ["Our flight cases are all over the building.", "Find five of the six and I'll owe your singer one."])
	_npc("Merch", 29, 10, "merch", "Merch stand", Color("d08a72"), ["Beer 3, wine 6, pizza 6.", "Bring me 30 coins for a tour shirt."])
	_door("StageDoor", 37, 10, "../../Stage/FromHub", {"requires_flags": _sn([&"truss_lowered"]), "locked_text": "The truss is in the way. Lower it from the rig."})
	_sign(37, 7, "STAGE", "")
	_coin(26, 10)
	_coin(33, 10)
	_door("RoofDoor", 2, 4, "../../FireEscape/FromHub", {"requires_flags": _sn([&"fuse_installed", &"breaker_on"]), "locked_text": "No power: the fuse and the breaker."})
	_obj(P_SC + "fuse_box.gd", "FuseBox", _f(5, 4), Area2D)
	_npc("Promoter", 24, 4, "promoter", "Promoter", Color("c77dff"), ["My clipboard! Some fan nicked it in the corridor.", "Bring it back and you're VIP."])
	_door("CorridorDoor", 29, 4, "../../GreenRooms/ToHub", {"requires_flags": _sn([&"corridor_cleared"]), "locked_text": "Packed with fans on the other side."})
	_sign(29, 1, "GREEN ROOMS", "")


# --- R2: the loading bay -------------------------------------------------------------

func _loading_bay() -> void:
	_room("LoadingBay", 64, 20, Th.BRICK)
	style = S.CONCRETE
	_solid(0, 0, 63, 0)
	_solid(0, 1, 0, 15)
	_solid(63, 1, 63, 13)
	_solid(0, 16, 17, 19)                   # left floor
	style = S.STEEL
	_solid(32, 14, 62, 19)                  # the dock
	_hazard("Pit", HZ.KO, _p(18, 18), Vector2(14 * T, 2 * T))
	_door("FromHub", 2, 16, "../../Hub/ToR2")
	_checkpoint("C2a", 5, 16)
	_sign(9, 9, "LOADING BAY", "The ramp hangs on a chain: Jay slaps it loose.\nNikki bridges the rest.")
	var ramp := _obj(P_SC + "hanging_ramp.gd", "Ramp", _p(0, 0), StaticBody2D)
	ramp.set("hang", Rect2(24 * T, 9 * T, 8 * T, 8))
	ramp.set("anchor", Vector2(17 * T + 12, 14 * T))
	ramp.set("drop_from", Vector2(24 * T, 16 * T))
	ramp.set("drop_to", Vector2(32 * T, 14 * T))
	_enemy("Drone", K.DRONE, 22, 9, {"patrol_tiles": 8.0})
	_checkpoint("C2", 33, 14)
	_obj(P_SC + "pressure_plate.gd", "LiftPlate", _f(44, 14), Area2D, {"min_power": 4, "targets": _np([NodePath("../GoodsLift")])})
	_lift("GoodsLift", 46, 14, 2, LM.WHILE_PRESSED, [Vector2.ZERO, Vector2(0, -10 * T)], {"label": "GOODS"})
	_sign(41, 9, "GOODS LIFT", "Only goes up while someone heavy\nstands on the plate. Park them (switch away).")
	_solid(48, 4, 52, 4)
	_item("Fuse", "fuse", 50, 4)
	_ledge(42, 43, 4)
	_case(2, 42, 4)
	_item("Wine", "wine", 43, 4)
	style = S.CONCRETE
	_breakable("OfficeWall", Mat.FRAGILE_WALL, 51, 11, 51, 13)
	_solid(51, 10, 62, 10)                  # the office roof
	_enemy("Bouncer", K.BOUNCER, 57, 10, {"patrol_tiles": 3.0})
	_obj(P_SC + "quest_amp.gd", "Amp2", _f(54, 14), Area2D, {"amp_index": 2})
	_item("Pizza", "pizza", 56, 14)
	_door("Shortcut", 59, 14, "../../Hub/ToR2")
	_door("ToR4", 61, 14, "../../Cellar/FromR2")
	_sign(60, 11, "SERVICE ROPE", "")
	for c in [10, 36, 39]:
		_coin(c, 16 if c < 18 else 14)


# --- R3: the basement ---------------------------------------------------------------

func _basement() -> void:
	_room("Basement", 40, 26, Th.BASEMENT)
	style = S.CONCRETE
	_solid(0, 0, 39, 0)
	_solid(0, 1, 0, 25)
	_solid(39, 1, 39, 25)
	# A (surface 3): in from the hub; the Germ stomps through.
	_door("FromHub", 3, 3, "../../Hub/ToR3")
	_sign(14, 1, "BASEMENT", "Cracked floors: the Germ's stomp (B).")
	_solid(1, 3, 7, 3)
	_breakable("FloorA", Mat.CRACKED_FLOOR, 8, 3, 11, 3)
	_solid(12, 3, 38, 3)
	# B (surface 7)
	_solid(1, 7, 21, 7)
	_breakable("FloorB", Mat.CRACKED_FLOOR, 22, 7, 25, 7)
	_solid(26, 7, 38, 7)
	# C (surface 12): vents, rats, the gate to the chimney; Joep's crawl tunnel right.
	_solid(1, 12, 1, 12)
	_solid(4, 12, 36, 12)
	_solid(34, 8, 38, 10)
	_checkpoint("C3", 28, 12)
	_item("SausageRoll", "sausage_roll", 4, 12)
	_gate("BasementGate", 6, 8, 11)
	_panel("GatePanel", 8, 12, true, {"targets": _np([NodePath("../BasementGate")]), "wakes": _np([NodePath("../PipeRat1"), NodePath("../PipeRat2")])})
	_enemy("PipeRat1", K.RAT, 12, 12, {"lurking": true})
	_enemy("PipeRat2", K.RAT, 13, 12, {"lurking": true, "start_dir": -1.0})
	for i in 3:
		_obj(P_SC + "steam_vent.gd", "Vent%d" % i, _f(10 + i * 3, 12), Area2D, {"height": 2.0 * T, "offset": i * 0.7})
	_enemy("Rat1", K.RAT, 30, 12, {"patrol_tiles": 2.0})
	_enemy("Rat2", K.RAT, 33, 12, {"start_dir": -1.0})
	_sign(36, 5, "", "Crawl (down): only Joep fits.")
	# D (surface 18): the chimney (left), Joep's vent, the pipe crawler.
	_solid(4, 13, 12, 16)
	_breakable("ChimneyFloor", Mat.THICK_FLOOR, 1, 18, 3, 18)
	_solid(4, 18, 38, 18)
	_obj(P_SC + "wet_wall.gd", "WetL", _p(1, 14), Area2D, {"size": Vector2(8, 2 * T)})
	_obj(P_SC + "wet_wall.gd", "WetR", _p(4, 14) - Vector2(8, 0), Area2D, {"size": Vector2(8, 2 * T)})
	_sign(8, 20, "", "Too thick for one stomp.\nJoep's boost (B) or Four + Slap.")
	_solid(20, 14, 21, 15)
	var crawler := _enemy("Crawler", K.PIPE_CRAWLER, 20, 14)
	crawler.position = _p(20, 14)
	crawler.set("loop", Rect2(-4, -4, 2 * T + 8, 2 * T + 8))
	_ledge(30, 32, 14)
	_case(3, 31, 14)
	_coin(26, 18)
	# E (surface 24): the breaker.
	_solid(1, 24, 38, 25)
	_panel("PuddlePanel", 5, 24, true, {"targets": _np([NodePath("../BreakerPuddle")]), "timed": 6.0, "reusable": true})
	_hazard("BreakerPuddle", HZ.LIVE, _p(8, 23) + Vector2(0, 10), Vector2(9 * T, 14), {"disabled_by_flag": &"breaker_on"})
	_sign(12, 20, "BREAKER", "Joep cuts the current for 6 s.\nThe lever's stiff: Power 4.")
	_panel("Breaker", 20, 24, false, {"required_power": 4, "sets_flag": &"breaker_on"})
	_checkpoint("C3b", 26, 24)
	_door("ToR4", 37, 24, "../../Cellar/FromR3")


# --- R4: the cellar -----------------------------------------------------------------

func _cellar() -> void:
	_room("Cellar", 64, 12, Th.CELLAR)
	style = S.CONCRETE
	_solid(0, 0, 63, 0)
	_solid(0, 1, 0, 9)
	_solid(63, 1, 63, 9)
	_solid(0, 10, 63, 11)
	_ledge(1, 10, 6, Look.STEEL)
	_door("FromR3", 2, 6, "../../Basement/ToR4")
	_checkpoint("C4", 5, 6)
	_obj("res://scripts/props/flight_case.gd", "Crate", _f(8, 6), CharacterBody2D)
	_solid(4, 3, 6, 3)
	_case(4, 5, 3)
	_hazard("WaterL", HZ.WATER, _p(1, 8), Vector2(11 * T, 2 * T), {"drained_by_flag": &"pump_running"})
	_enemy("Gator", K.GATOR, 6, 10, {"patrol_tiles": 4.0})
	_solid(12, 7, 16, 9)
	_solid(17, 8, 17, 9)
	_breakable("CellarT", Mat.THICK_WALL, 20, 4, 20, 9, {"id": &"cellar_t", "wedge": Rect2(-2.5 * T, -2 * T, 5 * T, T)})
	_solid(20, 1, 20, 3)
	_hazard("LiveWater", HZ.LIVE, _p(18, 8), Vector2(5 * T, 2 * T), {"disabled_by_flag": &"broken_cellar_t", "drained_by_flag": &"pump_running"})
	_sign(14, 2, "THICK WALL", "A slap only cracks it. Four + Slap:\nhold B on Jay or the Germ, switch away (armed),\nthen the other one hits it.")
	_solid(23, 8, 23, 9)
	_solid(24, 7, 28, 9)
	_item("Banana", "banana", 26, 7)
	_solid(29, 7, 50, 7)
	_breakable("PumpClog", Mat.THICK_FLOOR, 51, 7, 54, 7, {"id": &"pump_clog", "wedge": Rect2(-2 * T, T, 4 * T, T)})
	_solid(55, 7, 62, 7)
	_hazard("WaterR", HZ.WATER, _p(29, 8), Vector2(34 * T, 2 * T), {"drained_by_flag": &"pump_running"})
	_breakable("CellarB1", Mat.FRAGILE_WALL, 41, 4, 41, 6)
	_solid(41, 1, 41, 3)
	_breakable("CellarB2", Mat.FRAGILE_WALL, 43, 4, 43, 6)
	_solid(43, 1, 43, 3)
	_sign(52, 2, "PUMP", "Clogged solid. A boosted stomp, or Four + Slap.")
	_door("PumpLift", 58, 7, "../../Hub/FromPump", {"requires_flags": _sn([&"pump_running"]), "locked_text": "The service lift runs off the pump."})
	_door("FromR2", 61, 7, "../../LoadingBay/ToR4")
	for c in [33, 37, 47]:
		_coin(c, 7)


# --- R5a: the fire escape ---------------------------------------------------------------

func _fire_escape() -> void:
	_room("FireEscape", 32, 56, Th.BRICK)
	style = S.CONCRETE
	_solid(0, 0, 0, 54)
	_solid(31, 0, 31, 54)
	_solid(0, 55, 31, 55)
	_door("FromHub", 2, 55, "../../Hub/RoofDoor")
	_checkpoint("C5", 5, 55)
	_sign(8, 50, "FIRE ESCAPE", "Light feet only: Joep and Nikki.\nThe gondola needs a hack from the top of the shaft.")
	var landings := [[2, 7, 52], [6, 11, 49], [10, 15, 46], [18, 23, 40], [18, 23, 34], [14, 19, 31], [10, 15, 28], [14, 19, 25]]
	for l: Array in landings:
		_ledge(l[0], l[1], l[2], Look.GRATE)
	_obj(P_SC + "crumble_block.gd", "Crumble1", _p(14, 43), StaticBody2D, {"size": Vector2(6 * T, 8)})
	_obj(P_SC + "crumble_block.gd", "Crumble2", _p(22, 37), StaticBody2D, {"size": Vector2(6 * T, 8)})
	_checkpoint("C5a", 12, 28)
	_item("Banana", "banana", 10, 28)
	_ledge(8, 12, 22, Look.GRATE)
	_ledge(17, 20, 22, Look.GRATE)
	_hazard("LiveTube", HZ.LIVE, _p(13, 22), Vector2(4 * T, T))
	_solid(9, 11, 9, 19)                    # the wall-jump shaft (Joep)
	_solid(12, 11, 12, 19)
	_solid(7, 10, 9, 10)
	_panel("GondolaPanel", 8, 10, true, {"targets": _np([NodePath("../Gondola")])})
	_lift("Gondola", 5, 19, 2, LM.PING_PONG, [Vector2.ZERO, Vector2(0, -16 * T)], {"running": false, "pause": 2.0, "label": "GONDOLA"})
	_solid(7, 3, 17, 3)
	_hazard("Drop", HZ.KO, _p(18, 6), Vector2(6 * T, 2 * T))
	_solid(24, 3, 30, 3)
	for i in 3:
		_enemy("Pigeon%d" % i, K.PIGEON, 10 + i * 5, 1, {"patrol_tiles": 3.0})
	_door("ToR5b", 29, 3, "../../NeonRoof/FromR5a")
	for l: Array in landings:
		_coin(l[0] + 1, l[2])


# --- R5b: the neon roof -------------------------------------------------------------------

func _neon_roof() -> void:
	_room("NeonRoof", 40, 13, Th.ROOF)
	style = S.CONCRETE
	_solid(0, -pad, 0, 12)
	_solid(39, -pad, 39, 12)
	_solid(1, 6, 5, 12)
	_door("FromR5a", 2, 6, "../../FireEscape/ToR5b")
	_checkpoint("C5b", 3, 6)
	_panel("SignPanel", 5, 6, true, {"sets_flag": &"sign_fixed"})
	_sign(3, 1, "JAYATHECAT", "The letters blink. The T's dead:\nJoep's hack fixes it.")
	var word := "JAYATHECAT"
	for i in word.length():
		var props := {"size": Vector2(2 * T, 8), "letter": word[i], "on_time": 2.0, "off_time": 1.5, "offset": i * 0.35}
		if i == 4:
			props["dead"] = true
			props["force_on_flag"] = &"sign_fixed"
		_obj(P_SC + "timed_platform.gd", "Letter%d" % i, _p(7 + i * 3, 4), StaticBody2D, props)
	_item("LuckyPick", "lucky_pick", 28, 4)
	_item("Beer", "beer", 31, 4)
	_obj(P_SC + "wind_zone.gd", "Wind", _p(7, -pad), Area2D, {"size": Vector2(29 * T, (4 + pad) * T), "force": 40.0})
	_ledge(9, 32, 9, Look.STEEL)
	_enemy("RoofGuard", K.ROOF_GUARD, 12, 9, {"patrol_tiles": 17.0})
	_obj(P_SC + "quest_amp.gd", "Amp3", _f(31, 9), Area2D, {"amp_index": 3})
	_hazard("Drop", HZ.KO, _p(6, 11), Vector2(27 * T, 2 * T))
	_solid(33, 7, 35, 7)                    # the crawl in under the hatch
	_obj(P_SC + "hatch.gd", "Hatch", _p(36, 6), StaticBody2D, {"size": Vector2(3 * T, T)})
	_solid(33, 9, 38, 12)
	_panel("Latch", 36, 9, false, {"targets": _np([NodePath("../Hatch")])})
	_door("ToR6", 38, 9, "../../GreenRooms/FromR5b")
	_sign(36, 1, "HATCH", "Joep crawls in under it\nand opens the latch.")


# --- R6: the green rooms ------------------------------------------------------------------

func _green_rooms() -> void:
	_room("GreenRooms", 64, 16, Th.BACKSTAGE)
	style = S.CONCRETE
	_solid(0, 0, 63, 0)
	_solid(0, 1, 0, 13)
	_solid(63, 1, 63, 13)
	_solid(0, 14, 63, 15)
	_solid(1, 8, 1, 8)                      # the corridor's ceiling, a grate at col 2
	_ledge(2, 2, 8, Look.GRATE)
	_solid(3, 8, 62, 8)
	_hazard("Spikes", HZ.KO, _p(6, 7) + Vector2(0, 12), Vector2(53 * T, 12))
	style = S.STEEL
	_solid(1, 3, 5, 3)                      # the arrival beam
	_door("FromR5b", 2, 3, "../../NeonRoof/ToR6")
	_checkpoint("C6", 4, 3)
	_sign(3, 10, "GREEN ROOMS", "Geoff's locked in at the end.\nJoep hacks the gate; it's jammed till\nNikki pokes the case loose (A, aim with the arrows).")
	_solid(6, 1, 25, 1)                     # Joep's vent (row 2)
	_solid(6, 3, 25, 3)
	_ledge(1, 12, 7, Look.STEEL)
	_ledge(19, 23, 7, Look.STEEL)
	_ledge(25, 30, 7, Look.STEEL)
	_enemy("Roadie", K.ROADIE, 28, 7, {"asleep": true, "patrol_tiles": 2.0})
	_ledge(37, 49, 7, Look.STEEL)
	for i in 2:
		_enemy("Pigeon%d" % i, K.PIGEON, 44 + i * 3, 2, {"patrol_tiles": 2.0})
	_panel("GatePanel", 47, 7, true, {"targets": _np([NodePath("../GreenGate")])})
	var rope := _obj(P_SC + "poke_target.gd", "CaseRope", _p(61, 7) + Vector2(12, -18), Node2D, {"sets_flag": &"case_dropped", "label": "rope", "drop": Vector2(0, 30)})
	rope.z_index = 1
	_item("Beer", "beer", 60, 8)
	_gate("GreenGate", 53, 11, 13, {"jam_flag": &"case_dropped"})
	_solid(53, 9, 53, 10)
	_marker("GeoffSpot", 58, 14)
	_item("Pizza", "pizza", 56, 14)
	_item("EnergyDrink", "energy_drink", 60, 14)
	_door("ToR7", 62, 14, "../../Rig/FromR6")
	_obj(P_SC + "crowd_blocker.gd", "Crowd", _p(4, 11), Area2D, {"size": Vector2(47 * T, 3 * T), "push_dir": -1.0})
	_sign(51, 10, "", "Fans! Geoff's Showstopper (B):\nhold it, let go.")
	_door("ToHub", 1, 14, "../../Hub/CorridorDoor")
	_item("Clipboard", "clipboard", 20, 14)
	_case(5, 35, 14)


# --- R7: the lighting rig and R7G the gallery -------------------------------------------

func _rig() -> void:
	_room("Rig", 72, 14, Th.RIG)
	style = S.CONCRETE
	_solid(0, 0, 71, 0)
	_solid(0, 1, 0, 13)
	_solid(71, 1, 71, 13)
	_hazard("Drop", HZ.KO, _p(1, 12), Vector2(70 * T, 2 * T))
	style = S.STEEL
	_solid(1, 8, 6, 8)
	_door("FromR6", 2, 8, "../../GreenRooms/ToR7")
	_checkpoint("C7", 4, 8)
	_obj(P_SC + "shadow_zone.gd", "Shade", _p(5, 6), Node2D, {"size": Vector2(2 * T, 2 * T)})
	_sign(3, 2, "THE RIG", "Lower the truss from the winch (far right).\nTruss B needs a counterweight in the gallery\n(service door in the hub).")
	_solid(8, 8, 9, 8)
	_enemy("Rigger", K.RIGGER, 8, 8)
	_solid(13, 8, 19, 8)
	_solid(23, 8, 25, 8)
	_solid(29, 8, 37, 8)
	_obj(P_SC + "spotlight.gd", "Spot1", _p(20, 1) + Vector2(12, 0), Node2D, {"beam_len": 7.0 * T})
	_obj(P_SC + "spotlight.gd", "Spot2", _p(42, 1) + Vector2(12, 0), Node2D, {"beam_len": 7.0 * T, "offset": 1.2})
	_solid(33, 1, 35, 5)                    # hanging wall
	_lift("TrussB", 38, 8, 2, LM.WHILE_PRESSED, [Vector2.ZERO, Vector2(0, -4 * T)], {"label": "TRUSS B"})
	_solid(40, 4, 45, 4)
	_obj(P_SC + "crumble_block.gd", "Crumble", _p(46, 4), StaticBody2D, {"size": Vector2(7 * T, 8)})
	_lift("TrussA", 54, 4, 2, LM.PING_PONG, [Vector2.ZERO, Vector2(6 * T, 0)], {"pause": 1.0})
	_enemy("Drone", K.DRONE, 56, 1, {"patrol_tiles": 6.0})
	_obj(P_SC + "poke_target.gd", "SafetyPin", _p(58, 2) + Vector2(12, 0), Node2D, {"sets_flag": &"pin_out", "label": "pin"})
	_solid(63, 4, 70, 4)
	_panel("Winch", 68, 4, true, {"requires_flag": &"pin_out", "fail_message": "Safety pin engaged", "sets_flag": &"truss_lowered"})
	_sign(64, 1, "WINCH", "Poke the safety pin out (Nikki),\nthen Joep hacks the winch.")
	_door("ToR8", 70, 4, "../../Stage/FromHub")
	for c in [15, 24, 31, 43]:
		_coin(c, 8 if c < 40 else 4)


func _gallery() -> void:
	_room("Gallery", 40, 8, Th.RIG)
	style = S.CONCRETE
	_solid(0, 0, 39, 0)
	_solid(0, 1, 0, 5)
	_solid(39, 1, 39, 5)
	_solid(0, 6, 39, 7)
	_door("FromHub", 2, 6, "../../Hub/ToSVC")
	_checkpoint("C7G", 5, 6)
	_obj(P_SC + "pressure_plate.gd", "Counterweight", _f(20, 6), Area2D, {"min_power": 4, "sets_flag": &"gallery_plate", "targets": _np([NodePath("../../Rig/TrussB")]), "width": 48.0})
	_sign(20, 2, "COUNTERWEIGHT", "Park someone heavy here (Jay, the Germ)\nand truss B in the rig goes up.")
	_enemy("Thrower", K.THROWER, 33, 6)
	for c in [10, 14, 26]:
		_coin(c, 6)


# --- R8: the stage and the pit -------------------------------------------------------------

func _stage() -> void:
	_room("Stage", 80, 14, Th.STAGE)
	style = S.CONCRETE
	_solid(0, 0, 79, 0)
	_solid(0, 1, 0, 11)
	_solid(79, 1, 79, 9)
	_solid(0, 12, 22, 13)
	_door("FromHub", 2, 12, "../../Hub/StageDoor")
	_checkpoint("C8", 6, 12)
	_sign(16, 6, "THE STAGE", "Over the pit on the truss, then everyone\non their own mark for the encore.")
	_obj(P_SC + "rope_climb.gd", "VipRope", _p(4, 5) + Vector2(12, 8), Area2D, {"length": 7.0 * T - 8.0, "requires_flag": &"vip", "locked_text": "VIP only"})
	_ledge(3, 26, 5, Look.STEEL)
	_item("Wine", "wine", 20, 5)
	for c in [8, 12, 16, 24]:
		_coin(c, 5)
	_breakable("PitBarrier", Mat.FRAGILE_WALL, 14, 9, 14, 11)
	_solid(14, 6, 14, 8)
	_ledge(23, 44, 10, Look.STEEL)
	_hazard("Pit", HZ.KO, _p(23, 12), Vector2(30 * T, 2 * T))
	style = S.WOOD
	_solid(44, 6, 49, 6)
	_enemy("Thrower1", K.THROWER, 45, 6)
	_enemy("Thrower2", K.THROWER, 48, 6)
	_case(6, 47, 6)
	style = S.STAGE
	_solid(53, 10, 78, 13)
	_sign(30, 2, "", "Bridge the gap (Nikki): 2 tiles left to jump.")
	var marks: Array[NodePath] = []
	var ids := [&"geoff", &"nikki", &"jay", &"joep", &"germ"]
	for i in ids.size():
		var n := "Cue_" + String(ids[i])
		_obj(P_SC + "cue_mark.gd", n, _f(62 + i * 2, 10), Area2D, {"member_id": ids[i]})
		marks.append(NodePath("../" + n))
	_obj(P_SC + "encore_gate.gd", "EncoreGate", _f(74, 10), StaticBody2D, {"marks": marks, "size": Vector2(16, 3 * T)})
	_door("Exit", 77, 10, "", {"requires_flags": _sn([&"encore"]), "locked_text": "Everyone on their mark first!",
		"target_scene": "res://scenes/story/static_transition.tscn", "set_flag": &"cafe_finished"})   # the van-radio film, then Sync Signal
	var spawns: Array[NodePath] = []
	for c in [57, 72, 60]:
		var m := _marker("Wave%d" % c, c, 10)
		spawns.append(NodePath("Rooms/Stage/" + m.name))
	scene.set("wave_spawns", spawns)
	scene.set("stage_x", float(ox + 53 * T))


# --- helpers -----------------------------------------------------------------------

## A new room `cols` x `rows` (tiles) right of the last one. Rooms lower than
## the screen get sky rows on top (`pad`): row 0 of the design is row `pad`.
func _room(room_name: String, cols: int, rows: int, theme: int) -> Node2D:
	pad = maxi(0, 15 - rows)
	ox = cursor * T
	cursor += cols + GAP
	var h := (rows + pad) * T
	var art := Node2D.new()
	art.set_script(load("res://scripts/levels/soundcheck_room_art.gd"))
	art.position = Vector2(ox, 0)
	art.set("size", Vector2(cols * T, h))
	art.set("mood", theme)
	_add(backs, art, room_name + "Art")
	room = Node2D.new()
	room.set_script(load("res://scripts/levels/room.gd"))
	room.set("bounds", Rect2i(ox, 0, cols * T, h))
	_add(rooms, room, room_name)
	return room


## Tile (c, r)'s top-left (design rows).
func _p(c: float, r: float) -> Vector2:
	return Vector2(ox + c * T, (r + pad) * T)


## Standing on surface row `s` in the middle of column `c` (feet).
func _f(c: float, s: float) -> Vector2:
	return Vector2(ox + c * T + 12, (s + pad) * T)


func _solid(c0: int, r0: int, c1: int, r1: int) -> void:
	var base := ox / T
	for c in range(c0, c1 + 1):
		for r in range(r0, r1 + 1):
			tm.set_cell(Vector2i(base + c, r + pad), 0, Vector2i(12, 0))
	var b := Node2D.new()
	b.set_script(load("res://scripts/venue/venue_block.gd"))
	b.position = _p(c0, r0)
	b.set("size", Vector2((c1 - c0 + 1) * T, (r1 - r0 + 1) * T))
	b.set("style", style)
	_add(room, b, "Block%d_%d" % [base + c0, r0 + pad])


func _ledge(c0: int, c1: int, row: int, look := Look.PLANK) -> Node:
	return _obj(P_SC + "one_way_ledge.gd", "Ledge%d_%d" % [c0, row], _p(c0, row), StaticBody2D,
		{"size": Vector2((c1 - c0 + 1) * T, 8), "look": look})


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


func _coin(c: float, s: float) -> void:
	_n += 1
	_obj("res://scripts/props/coin_pickup.gd", "Coin%d" % _n, _f(c, s), Area2D, {"coins": 5})


func _item(node_name: String, item_id: String, c: float, s: float) -> void:
	_obj("res://scripts/props/item_pickup.gd", node_name, _f(c, s), Area2D, {"item": load("res://resources/items/%s.tres" % item_id)})


func _case(index: int, c: float, s: float) -> void:
	_obj(P_SC + "quest_case.gd", "Case%d" % index, _f(c, s), Area2D, {"case_index": index})


func _enemy(node_name: String, kind: int, c: float, s: float, props := {}) -> Node:
	props["kind"] = kind
	return _obj(P_ENEMY, node_name, _f(c, s), CharacterBody2D, props)


func _hazard(node_name: String, mode: int, pos: Vector2, size: Vector2, props := {}) -> Node:
	props["mode"] = mode
	props["size"] = size
	return _obj(P_SC + "hazard_area.gd", node_name, pos, Area2D, props)


## Origin bottom-centre; tiles c0..c1, rows r0..r1.
func _breakable(node_name: String, mat: int, c0: int, r0: int, c1: int, r1: int, props := {}) -> Node:
	props["substance"] = mat
	props["size"] = Vector2((c1 - c0 + 1) * T, (r1 - r0 + 1) * T)
	var pos := Vector2(ox + (c0 + c1 + 1) * T / 2.0, (r1 + 1 + pad) * T)
	return _obj("res://scripts/props/breakable.gd", node_name, pos, StaticBody2D, props)


func _gate(node_name: String, c: int, r0: int, r1: int, props := {}) -> Node:
	props["size"] = Vector2(12, (r1 - r0 + 1) * T)
	return _obj("res://scripts/props/gate.gd", node_name, Vector2(ox + c * T + 12, (r1 + 1 + pad) * T), StaticBody2D, props)


func _panel(node_name: String, c: float, s: float, hack: bool, props := {}) -> Node:
	props["kind"] = 1 if hack else 0
	return _obj("res://scripts/props/switch_panel.gd", node_name, _f(c, s), Area2D, props)


func _lift(node_name: String, c: int, s: int, width: int, mode: int, stops: Array, props := {}) -> Node:
	props["mode"] = mode
	props["stops"] = PackedVector2Array(stops)
	props["size"] = Vector2(width * T, 8)
	return _obj(P_SC + "lift.gd", node_name, _p(c, s), AnimatableBody2D, props)


func _npc(node_name: String, c: float, s: float, quest: String, speaker: String, tint: Color, lines: Array, props := {}) -> void:
	props["quest"] = quest
	props["speaker"] = speaker
	props["tint"] = tint
	props["lines"] = PackedStringArray(lines)
	_obj(P_SC + "quest_npc.gd", node_name, _f(c, s), Area2D, props)


func _np(paths: Array) -> Array[NodePath]:
	var out: Array[NodePath] = []
	out.assign(paths)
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
