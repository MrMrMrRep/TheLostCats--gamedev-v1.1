# The story: tour day 1

Four chapters. The state lives in `Game` flags; `scripts/story/story.gd`
(`Story.chapter()`, `Story.objective()`) reads them, and the map HUD shows
`Story.objective()`. Tests: `tests/test_story.gd` (chapter A end to end; B and C: test_world, test_the_international, test_soundcheck),
`tests/test_the_international.gd`, `tests/test_soundcheck.gd`, `tests/test_world.gd`, `tests/test_sync_signal.gd`.

## Chapter A: the gear

| Step | Where | What happens | Flags |
|---|---|---|---|
| Intro film | map, in front of the storage | Starting the tour from the title screen plays `WorldIntro` (`scripts/story/world_intro.gd`): black → white → the street, letterbox bars, camera zoom 2 → 1.5 with Jay in the middle of the screen. Jay cycles in and passes Nikki and Joep on foot (out of step with each other) ("eyo!" "Jay!!" "What is up guys!"), locks his bike by the gate; Joep and Jay light up. The band van comes in from the east playing the band's Drums Motif (Geordy driving, The Germ in the back), parks; they get out, say hi, light up. The camera closes in (zoom 2.4) for the conversation. "Anyone seen or heard anything from Geoff?" "Nope." Then Geordy's mission: the gear first (it's all up in the storage), then pick up Geoff (he was at the International this morning), and "come here a sec, I've got the gate code for you". E / Enter / Space skips. | `intro_pending` (set by the title) → `intro_seen` |
| Talk to Geordy | map, Geordy at the storage | "Gate code's 4-0-2-5... that keypad's been playing up." … "Then we pick up Geoff. He's got his mic with him, at least." | `gate_code` |
| The keypad | map, the keypad on the gate's right post | It's broken: only Joep can hack it (E with Joep selected). The hack is the wiring puzzle `HackPuzzle` (`scripts/ui/hack_puzzle.gd`, Circix-style): match every node's number, one connected circuit, straight wires that don't cross, at most two per pair; undo, redo, hint, back. Two boards. | `storage_gate_open` |
| The storage | `scenes/levels/storage.tscn` (generator: `tools/scene_edits/2026_12_11_make_storage_v3.gd`) | The four of them (Geoff is still lost); every room needs more than one member. **Dock**: the van backed into the yard, Geordy by it; the goods lift is dead → Joep hacks it (A, hold still). **Floor 2**: a stud wall → Jay's slap (A); the roller shutter → the Germ holds it up on its pressure plate (power 4+), Joep slips under and hacks its motor so it jams open; 6 tiles of broken floor → Nikki's bridge (B), held while the others cross; a cracked slab → the Germ's stomp (B) drops into the pocket with the hatch to Beth's room; a 5-tile shelf with a beer → Joep's double jump. **Beth's room** (hidden): Beth counts t-shirts and hands over the key (and the spare if it's lost, e.g. after Restart level, while unit 13 is still locked); optional: a Monster on the shelf for Geordy (+25 coins). **Unit 13**: the four instruments (`Story.INSTRUMENTS`; Geoff has his mic with him), each where only its owner's skill reaches it and each member takes only their own (`InstrumentPickup`): Joep's keys on a high shelf (double jump), the Germ's drums under a cracked slab (stomp), Nikki's guitar in a cage on a pin (poke), Jay's bass behind a thick wall (Joep boosts him, the boosted slap). Down to the van: walking up to its back doors loads them (`VanDock`). All together to Geordy: "Everybody in the van!" | `beth_key`, `shutter_jammed`, `loaded_<member>`, `monster_can_given`; at the end `van_loaded`, `storage_unlocked`, `by_the_van` |
| Into the van | map, the band van at the storage | The map opens with the band on the street beside the van; E at the van gets everybody in (`Story.boarded_van()`): "Next stop: the International!" | `quest_geoff` = `searching` |

## Chapter B: get Geoff

| Step | Where | What happens | Flags |
|---|---|---|---|
| Drive there | map, west by the red lights | Park in the P by the door (`ParkingInternational`, x 8760 under `Places/OldTown`). | |
| Find his flip-flop | The International (`scenes/levels/the_international.tscn`) | Geoff waits at the bar: he lost his flip-flop. It's up in the attic: Jay slaps open the glass key cabinet for the HOTEL key; on the landing the heavy luggage needs Joep's boost on Jay's slap (or Four + Slap); in the corridor Joep hacks the camera's wall plug, then Nikki pokes the lift's call button straight up (hold up + A). Back to Geoff with it, then all five out of the front door. | `geoff_found` |
| Into the van | map, the van in the P | E at the van with Geoff in the party: "To Café De Kat: the first gig!" | `quest_geoff` = `done`, `quest_cafe` = `active` |

## Chapter C: Soundcheck Gone Wrong

Level 1 (`scenes/levels/soundcheck.tscn`, class `SoundcheckLevel`;
generator `tools/scene_edits/2026_12_11_make_soundcheck.gd`), behind the Café
De Kat door on the map (`VenueDoor`; the place may move later). Four of the
band arrive in the rain; Geoff is asleep somewhere in the green rooms (a
MISSING card on the HUD). He got there first and changed for the gig: from
here on he wears his gig clothes, black shirt half open over his tattoos, grey
baggy trousers, flip-flops, beanie and sunglasses (Game flag `geoff_dressed`,
set as the level starts; `Story.dressed_for_gig()` also holds after the gig;
the sheet is `assets/sprites/characters/singer_geoff_gig/`, drawn with
SpriteCook by `tools/spritecook/geoff_gig.py`, the profile's `gig_frames`).
The rules: solo respawn at your own checkpoint, doors take only the active
member.

| Room | What it teaches / needs | Level flags |
|---|---|---|
| R0 Alley | the basics: a crate (heavy push), pillars, a fragile wall (Jay), a plate, a live puddle (cut the cable), a pit | `alley_cable_off` |
| R1 Hub | three floors and a freight lift; the side-quest NPCs (driver, sound engineer, stage hand, merch, promoter); doors everywhere | |
| R2 Loading bay | a ramp on a chain (Jay slaps it down) + Nikki's bridge, a plate and goods lift, the main fuse → the Hub's fuse box | `fuse_installed` |
| R3 Basement | the Germ stomps down two floors, Joep hacks the gate, a boosted stomp down the chimney, the breaker | `breaker_on` |
| R4 Cellar | water and gators, the thick wall (Four + Slap), the pump clog | `broken_pump_clog` → `pump_running`, `combo_done` |
| R5a Fire escape | light feet only: landings, crumbling steps, Joep's wall-jump shaft, the gondola | |
| R5b Neon roof | the blinking JAYATHECAT letters, wind, a roof guard, the skylight hatch (Joep crawls) | `sign_fixed` |
| R6 Green rooms | beams over a crowded corridor: hack + poke drop the case on the gate, Geoff's found; his Showstopper clears the corridor | `case_dropped`, `singer_found`, `corridor_cleared` |
| R7 Rig / R7G Gallery | catwalks, spotlights, truss B on a counterweight (someone heavy on the gallery plate), the winch pin | `gallery_plate`, `pin_out`, `truss_lowered` |
| R8 Stage | the truss over the pit, waves of security, five cue marks (everyone on theirs) → the encore exit | `wave_started`, `wave_cleared`, `encore` |

Out of the exit: `cafe_finished` (Game flag) and the end screen (`GigResult`:
FINISHED, or COMPLETED with all five side quests), then straight on into
chapter D.

## Chapter D: Static Between Stations

Full page: [`level-sync-signal.md`](level-sync-signal.md).

| Step | Where | What happens | Flags |
|---|---|---|---|
| The film | `scenes/story/static_transition.tscn` (`StaticTransition`) | 75.5 s animated comic, skippable: Café De Kat at 02:14 in the rain, all five into the van (Geordy drives, Geoff in the front in his gig clothes), the hand on the radio dial, four scared faces in the rear-view mirror; then chaos (hard cuts, lightning, thunder, rain, the radio's noise flat out, everyone shouting), the van head-on through the storm, the moon, the page tearing, the world ripping open on the Static; the skull in the mirror, the Static (the eye in the sea), the title card. The city's colours turn into the Static's halfway. | `static_film_seen` |
| The Static map | `scenes/world/static_map.tscn`, the arrival `StaticArrival` | From black the van crawls east along the causeway, everyone inside talking (where are we? the green moon, the eye in the water, the radio's dead, the clock says 02:14). Halfway the engine coughs, clunks, groans and dies in smoke. They get out: what now? Geordy sees a big door far down the road, stays to fix the van and sends the band to look; maybe there's an answer there. Then play: just ahead of the van lies the frequency gun (pick it up, R draws it, A fires; whoever carries it keeps it, flag `gun_holder`), then the long road east to the tower; its door leads into Sync Signal. Skippable, plays once. | `static_map_arrived`, `static_map_walked` |
| Sync Signal | `scenes/levels/sync_signal.tscn` (`SyncSignalLevel`) | Five rooms (Split Frequency, Carrier Lock, Echo Sync, Phase Gauntlet, Master Sync); every big gate needs several members at once; Joep's Signal Rewire hack panels; Frequency Hunters, Echo Doubles, carrier lasers. The Master Switch clears the static. Result card: FINISHED, or COMPLETED with the three voices, the fragment and Geoff's switch. | level: `r1_gate_open`, `r2_stairs`, `core_synced`, `r4_synced`, `master_unlocked`, `master_thrown`, `static_cleared`; Game: `sync_signal_finished` |
| Back | map, Café De Kat's door | "Tour day 1 complete! The Static is quiet... for now": the end, for now. Geordy: the van radio stays off. | |

(`Story.chapter()` stays at "C" on the map; "D" is the level selection's
chapter, story flags = `cafe_finished`.)

## The Lost Cats (Chapter D's camp, Phase 1)

Plan and status: [`plan-lost-cats-basecamp.md`](plan-lost-cats-basecamp.md).
For now it is reached only from the level selection (chapter `D2`); the
cutscenes that lead into it ("Escalation", "Now what?") come with the
Chapter C rework.

| Step | Where | What happens | Flags |
|---|---|---|---|
| Now what? | the Static map by the tower door (`Camp/Wake`) | Joep wakes alone, 1 HP, the gun in his holster. The door is sealed. The van and Geordy are gone (west at their spot: tyre tracks going east). The road goes on east past the tower. | Game: `lost_cats`, `gun_holder` = joep |
| The camp | the village at x 12,000–13,000 (`Basecamp`) | Old houses, the van with its bonnet up, a broken Satellite Desk still humming. Day 1: scavenge, build, hold the shield at night, explore east. | `camp_found` (Game; the level selection's "day 1" start sets it as a level flag) |
| Static Sally | her ON AIR booth, x 17,200 | Rewire her booth's panel (Joep); she moves in once there's a Signal Cot and broadcasts for the shield. | `sally_freed`, `sally_home` |

Before `lost_cats` the camp isn't there: the road ends at the tower as
before (a wall, the room's bounds).

**Testing**: the title menu's **Level selection** starts any chapter (map or
level), any soundcheck room, the Static film, the Static map or any Sync Signal room, with the story flags (`TitleScreen.story_flags`)
and level flags (`Game.level_flags`) it would have by then.

After chapter A the storage is the band's garage-to-be: the yard shows "THE
GARAGE: coming soon" (paint and upgrade the van, unlock instruments) — to be
developed. The band's base (party board, couch) is in the studio: the studio
door on the canal belt; from the base a door leads on to the practice hall
(the abilities test level).
