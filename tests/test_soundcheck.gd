extends SceneTree
## Headless checks for Level 1, "Soundcheck Gone Wrong" (scenes/levels/soundcheck.tscn)
## and the title menu's level selection (exits 1 on failure): the start (four
## awake, Geoff asleep in the green rooms with a MISSING card), the pump, Geoff
## found when the green-room gate opens, the Café De Kat door leads here, and
## every soundcheck entry of the level selection starts in its own room with
## the level flags it needs.
## Run: godot --headless --path . --script res://tests/test_soundcheck.gd
## Game classes stay untyped (see test_level.gd).

const EXPECTED_CHECKS := 33
const SOUNDCHECK := "res://scenes/levels/soundcheck.tscn"
const TITLE := "res://scripts/ui/title_screen.gd"
## LEVELS spawn -> the room it should start in.
const ROOMS := {
	&"": "Alley", &"C1": "Hub", &"C2a": "LoadingBay", &"C3": "Basement", &"C4": "Cellar",
	&"C5": "FireEscape", &"C5b": "NeonRoof", &"C6": "GreenRooms", &"C7": "Rig", &"C7G": "Gallery", &"C8": "Stage",
}

var failures := 0
var checks := 0
var game
var router


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	router = root.get_node("SceneRouter")
	await _test_start()
	_test_title_menu()
	await _test_level_selection()

	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func _test_start() -> void:
	var lv = await _load(&"", {})
	var band = lv.band
	var geoff = band.member_by_id(&"geoff")
	_check(band.members.size() == 5, "all five in the level")
	_check(band.active.profile.id == &"joep", "Joep leads")
	_check(band.asleep.has(geoff), "Geoff starts asleep")
	_check(lv.room_of_member(geoff).name == "GreenRooms", "Geoff is in the green rooms")
	_check(lv.rooms().size() == 11 and lv.rooms() == lv.rooms() and lv.room_at(geoff.global_position) == lv.room_of_member(geoff),
		"the level finds its 11 rooms once (enemies ask room_at every frame)")
	_check(lv.room_of_member(band.active).name == "Alley", "the others start in the alley")
	_check(lv.hud.cards_box.get_child_count() == 5, "five HUD cards (Geoff's MISSING)")
	_check(lv.showstopper_charges == 0, "no Showstopper charge yet")
	var water = lv.get_node("Rooms/Cellar/WaterR")
	_check(not water.is_drained(), "the cellar starts flooded")
	lv.set_flag(&"broken_pump_clog")
	await _frames(2)
	_check(lv.flag(&"pump_running"), "breaking the clog runs the pump")
	_check(water.is_drained(), "the pump drains the cellar")
	lv.get_node("Rooms/GreenRooms/GreenGate").open()
	await _frames(3)
	_check(not band.asleep.has(geoff) and lv.flag(&"singer_found"), "the green-room gate open: Geoff's found")
	_check(lv.showstopper_charges >= 1, "Geoff brings a Showstopper charge")
	lv.queue_free()
	await _frames(2)


func _test_title_menu() -> void:
	var title = load(TITLE)
	var labels: Array = []
	for l: Array in title.LEVELS:
		labels.append(l[0])
	_check(labels.any(func(t): return t.begins_with("Chapter A")) and labels.any(func(t): return t.begins_with("Chapter B"))
		and labels.any(func(t): return t.begins_with("Chapter C")), "level selection lists chapters A, B and C")
	_check(title.LEVELS.all(func(l): return ResourceLoader.exists(l[1])), "every level's scene exists")
	var a: Dictionary = title.story_flags("A")
	var b: Dictionary = title.story_flags("B")
	var c: Dictionary = title.story_flags("C")
	_check(a.get(&"intro_pending", false) and not a.has(&"intro_seen"), "chapter A: the intro to come")
	_check(b.get(&"van_loaded", false) and b.get(&"quest_geoff") == "searching" and not b.has(&"intro_pending"), "chapter B: van loaded, searching for Geoff")
	_check(c.get(&"geoff_found", false) and c.get(&"quest_geoff") == "done", "chapter C: Geoff's found")
	var map := FileAccess.get_file_as_string("res://scenes/world/world_map.tscn")
	var i := map.find("[node name=\"VenueDoor\"")
	_check(i >= 0 and map.find("soundcheck.tscn", i) < map.find("[node name=", i + 10), "Café De Kat's door leads to the soundcheck")
	var gig = load("res://scripts/ui/gig_result.gd")
	var all := {}
	for q in gig.QUESTS:
		all[q] = true
	_check(gig.verdict({}).title == "FINISHED" and gig.verdict(all).title == "COMPLETED", "end screen: FINISHED, or COMPLETED with every side quest")


func _test_level_selection() -> void:
	var title = load(TITLE)
	var n := 0
	for l: Array in title.LEVELS:
		if l[1] != SOUNDCHECK:
			continue
		var lv = await _load(l[2], l[4])
		var want: String = ROOMS.get(l[2], "?")
		var ok: bool = lv.room_of_member(lv.band.active).name == want
		for f: StringName in l[4]:
			ok = ok and lv.flag(f)
		if l[4].get(&"singer_found", false):
			ok = ok and not lv.band.asleep.has(lv.band.member_by_id(&"geoff")) and lv.showstopper_charges >= 1
		_check(ok, "%s: starts in %s with its flags" % [l[0], want])
		n += 1
		lv.queue_free()
		await _frames(2)
	_check(n == 11, "11 soundcheck starts (R0-R8) in the level selection (%d)" % n)
	_check(game.level_flags.is_empty(), "the level flags are used up")


func _load(spawn: StringName, flags: Dictionary):
	router.pending_spawn = spawn
	game.level_flags = flags.duplicate()
	game.active_member = 3
	var lv = load(SOUNDCHECK).instantiate()
	root.add_child(lv)
	await _frames(5)
	return lv


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("  ok   " + label)
	else:
		print("  FAIL " + label)
		failures += 1
