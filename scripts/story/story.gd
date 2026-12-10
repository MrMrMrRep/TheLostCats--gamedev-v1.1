class_name Story
extends RefCounted
## Where the band is in the story, from the Game flags (all static).
##
## Chapter A, the get-together: the intro at the storage (flag `intro_seen`),
## then Geordie sends them for Geoff (`quest_geoff` "searching"), who is at
## the bar of The International without his flip-flop (`geoff_found`).
## Chapter B, loading the van: back at the storage Geordie gives the gate code
## (`gate_code`), the keypad's broken so Joep hacks it (HackPuzzle,
## `storage_gate_open`), then the storage level: the instruments up in unit
## 13, one each, into the van (`loaded_<member>`), and off (`van_loaded`;
## `quest_geoff` "done", `quest_cafe` "active"). From then on the storage is
## the band's garage (`storage_unlocked`, to be developed).
## Chapter C, the first gig: Café De Kat (`quest_cafe`, `cafe_finished`).

const STORAGE := "res://scenes/levels/storage.tscn"
## Each member's instrument in the storage, carried down to the van.
const INSTRUMENTS := {
	&"joep": "res://resources/items/keys_case.tres",
	&"jay": "res://resources/items/bass_case.tres",
	&"nikki": "res://resources/items/guitar_case.tres",
	&"germ": "res://resources/items/drum_case.tres",
	&"geoff": "res://resources/items/mic_case.tres",
}


## "A", "B" or "C".
static func chapter() -> String:
	if not Game.get_flag(&"geoff_found"):
		return "A"
	if not Game.get_flag(&"van_loaded"):
		return "B"
	return "C"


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


## Chapter B done: the van's loaded, the band's off to the first gig.
static func finish_loading() -> void:
	Game.set_flag(&"van_loaded")
	Game.set_flag(&"storage_unlocked")
	Game.set_flag(&"quest_geoff", "done")
	Game.set_flag(&"quest_cafe", "active")


## The objective line on the map's HUD.
static func objective() -> String:
	match chapter():
		"A":
			if Game.get_flag(&"quest_geoff", "") == "":
				return "Chapter A: talk to Geordie at the storage (far east)"
			return "Chapter A: get Geoff from the International (west, by the red lights)"
		"B":
			if not Game.get_flag(&"gate_code"):
				return "Chapter B: back to the storage, talk to Geordie"
			if not Game.get_flag(&"storage_gate_open"):
				return "Chapter B: Joep hacks the gate's keypad (E at the keypad)"
			return "Chapter B: the instruments into the van (%d/5)" % loaded_count()
	match Game.get_flag(&"quest_cafe", ""):
		"active":
			if Game.get_flag(&"cafe_finished"):
				return "Back to Geordie at the storage"
			return "Chapter C: the first gig! Café De Kat (in the centre)"
		"done":
			return "Tour day 1 complete!"
	return "Chapter C: talk to Geordie at the storage"
