class_name Story
extends RefCounted
## Where the band is in the story, from the Game flags (all static).
##
## (2026-12-11: the chapters swapped round: the gear first, then Geoff.)
## Chapter A, the gear: the intro at the storage (`intro_seen`), Geordy gives
## the gate code (`gate_code`), the keypad's broken so Joep hacks it
## (HackPuzzle, `storage_gate_open`), the storage level: the four instruments
## up in unit 13, one each, into the van (`loaded_<member>`, `van_loaded`),
## then everybody into the van on the map (`quest_geoff` "searching").
## Chapter B, Geoff: drive to The International (park at the P by it), his
## lost flip-flop, out with him (`geoff_found`), into the van (`quest_geoff`
## "done", `quest_cafe` "active").
## Chapter C, the first gig: drive to Café De Kat and play it
## (`cafe_finished`). From chapter A on the storage is the band's
## garage-to-be (`storage_unlocked`).
## Chapter D, Static Between Stations: straight from the gig the van radio
## glitches the band into the Static (the film, `static_film_seen`), Sync
## Signal (`sync_signal_finished`, `static_cleared`), back out at Café De Kat.
## The end, for now. (D is a level-selection chapter; chapter() stays at C.)

const STORAGE := "res://scenes/levels/storage.tscn"
## Each member's instrument in the storage, carried down to the van (Geoff's
## mic isn't there: he has it with him, wherever he is).
const INSTRUMENTS := {
	&"joep": "res://resources/items/keys_case.tres",
	&"jay": "res://resources/items/bass_case.tres",
	&"nikki": "res://resources/items/guitar_case.tres",
	&"germ": "res://resources/items/drum_case.tres",
}


## Geoff in his gig clothes (black shirt half open, grey trousers, shades):
## he got to the venue first and changed in the green room (`geoff_dressed`,
## set as the soundcheck starts), and keeps them on from the gig into the Static.
static func dressed_for_gig() -> bool:
	return Game.get_flag(&"geoff_dressed") or Game.get_flag(&"cafe_finished") or Game.get_flag(&"static_film_seen")


## "A", "B" or "C".
static func chapter() -> String:
	match Game.get_flag(&"quest_geoff", ""):
		"searching":
			return "B"
		"done":
			return "C"
	return "A"


static func instrument_id(member: StringName) -> StringName:
	var path: String = INSTRUMENTS.get(member, "")
	return StringName(path.get_file().get_basename()) if path != "" else &""


## Instruments in the van so far.
static func loaded_count() -> int:
	var n := 0
	for id: StringName in INSTRUMENTS:
		if Game.get_flag(StringName("loaded_" + id)):
			n += 1
	return n


static func all_loaded() -> bool:
	return loaded_count() == INSTRUMENTS.size()


## The storage level done: the van's loaded (chapter A's last step is
## getting in).
static func finish_loading() -> void:
	Game.set_flag(&"van_loaded")
	Game.set_flag(&"storage_unlocked")


## The band gets into the van on the map: with the gear loaded, chapter A's
## done (off to get Geoff); with Geoff, chapter B's done (off to the gig).
## Returns the line to show, or "".
static func boarded_van(with_geoff: bool) -> String:
	var q: String = Game.get_flag(&"quest_geoff", "")
	if q == "" and Game.get_flag(&"van_loaded"):
		Game.set_flag(&"quest_geoff", "searching")
		return "Next stop: the International!"
	if q == "searching" and Game.get_flag(&"geoff_found") and with_geoff:
		Game.set_flag(&"quest_geoff", "done")
		Game.set_flag(&"quest_cafe", "active")
		return "To Café De Kat: the first gig!"
	return ""


## The objective line on the map's HUD.
static func objective() -> String:
	match chapter():
		"A":
			if not Game.get_flag(&"gate_code"):
				return "Chapter A: talk to Geordy at the storage (far east)"
			if not Game.get_flag(&"storage_gate_open"):
				return "Chapter A: Joep hacks the gate's keypad (E at the keypad)"
			if not Game.get_flag(&"van_loaded"):
				return "Chapter A: the instruments into the van (%d/%d)" % [loaded_count(), INSTRUMENTS.size()]
			return "Chapter A: everybody in the van! (E at the van)"
		"B":
			if not Game.get_flag(&"geoff_found"):
				return "Chapter B: drive to the International, get Geoff (west, by the red lights)"
			return "Chapter B: Geoff's back! Everybody in the van"
	if Game.get_flag(&"sync_signal_finished"):
		return "Tour day 1 complete! The Static is quiet... for now (to be continued...)"
	if Game.get_flag(&"cafe_finished"):
		return "Tour day 1 complete! (to be continued...)"
	return "Chapter C: drive to the gig! Café De Kat (in the centre)"
