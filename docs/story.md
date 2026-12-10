# The story: tour day 1

Three chapters. The state lives in `Game` flags; `scripts/story/story.gd`
(`Story.chapter()`, `Story.objective()`) reads them, and the map HUD shows
`Story.objective()`. Tests: `tests/test_story.gd` (chapters A and B end to end),
`tests/test_the_international.gd`, `tests/test_world.gd`.

## Chapter A: the get-together

| Step | Where | What happens | Flags |
|---|---|---|---|
| Intro film | map, in front of the storage | Starting the tour from the title screen plays `WorldIntro` (`scripts/story/world_intro.gd`): black → white → the street, letterbox bars, camera zoom 2 → 1.5 with Jay in the middle of the screen. Jay cycles in and passes Nikki and Joep on foot (out of step with each other) ("eyo!" "Jay!!" "What is up guys!"), locks his bike by the gate; Joep and Jay light up. The band van comes in from the east playing the band's Drums Motif (Geordie driving, The Germ in the back), parks; they get out, say hi, light up. The camera closes in (zoom 2.4, 160% of the street view) for the conversation and Geordie's mission. No new traffic comes down the van's lane during the film, and parked, the van never holds up the cars behind it. "Anyone seen or heard anything from Geoff?" "Nope." Then Geordie's mission in the dialogue box. E / Enter / Space skips. | `intro_pending` (set by the title) → `intro_seen`, `quest_geoff` = `searching` |
| Get Geoff | The International (`scenes/levels/the_international.tscn`) | Geoff waits at the bar: he lost his flip-flop. It's up in the attic: Nikki's ramp to the HOTEL key, The Germ through the luggage, Joep hacks the camera's plug, Jay throws a mate up to the lift button. Back to Geoff with it, then all five out of the front door. | `geoff_found` |

## Chapter B: loading the van

| Step | Where | What happens | Flags |
|---|---|---|---|
| The code | map, Geordie at the storage | "Gate code's 4-0-2-5... that keypad's been playing up." | `gate_code` |
| The keypad | map, the keypad on the gate's right post | It's broken: only Joep can hack it (E with Joep selected). The hack is the wiring puzzle `HackPuzzle` (`scripts/ui/hack_puzzle.gd`, Circix-style): match every node's number, one connected circuit, straight wires that don't cross, at most two per pair; undo, redo, hint, back. Two boards. | `storage_gate_open` |
| The storage | `scenes/levels/storage.tscn` (generator: `tools/scene_edits/2026_12_10_make_storage.gd`) | **Dock**: the van backed into the yard, Geordie by it; the goods lift is dead → Joep hacks it. **Floor 2**: the caretaker → Geoff; unit 13 is locked (Beth has the key); pallets → The Germ; 8 tiles of broken floor → Nikki's bridge (and a hop at its end); Beth's hatch 4 tiles up → Jay throws a mate up. **Beth's room** (hidden): Beth counts t-shirts and hands over the key (and the spare if it's lost, e.g. after Restart level, while unit 13 is still locked); optional: a Monster on the shelf for Geordie (+25 coins). **Unit 13**: the five instruments, each member takes only their own (`InstrumentPickup`). Down to the van: walking up to its back doors loads them (`VanDock`). All five together to Geordie: "Everybody in the van!" | `beth_key`, `loaded_<member>`, `monster_can_given`; at the end `van_loaded`, `storage_unlocked`, `quest_geoff` = `done`, `quest_cafe` = `active`, `board_van` |

The map then opens with the band in the van at the storage.

After chapter B the storage is the band's garage-to-be: the yard shows "THE
GARAGE: coming soon" (paint and upgrade the van, unlock instruments) — to be
developed. The band's base (party board, couch) is in the studio: the studio
door on the canal belt; from the base a door leads on to the practice hall
(the abilities test level).

## Chapter C: the first gig

Café De Kat (`scenes/levels/venue_puzzle.tscn`), unchanged for now:
`quest_cafe` = `active` → `cafe_finished` → back to Geordie → `done`.
