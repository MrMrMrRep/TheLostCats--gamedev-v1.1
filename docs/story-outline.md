# The Lost Cats: story outline (tour day 1)

Quick map of the story. Use it to reorder, skip, edit or add parts.
Details: `story.md`. Flags live in `Game`; `Story.chapter()` / `Story.objective()` read them.

## The idea in 5 lines
- A band on tour: Jay, Nikki, Joep, the Germ, Geordy (driver) and singer Geoff.
- Geoff is lost, so the band must find him first.
- Then they play the first gig at Café De Kat.
- The gig goes wrong: the van drives into "the Static".
- Day 1 ends when the Static is quiet. For now.

## Flow at a glance
| # | Chapter | Place | Goal | Ends when |
|---|---|---|---|---|
| 0 | Intro film | map, in front of the storage | meet, get the mission | `intro_seen` |
| A | The gear | map + Storage level | load 4 instruments | van boarded, `quest_geoff = searching` |
| B | Get Geoff | map + The International | find Geoff's flip-flop | van boarded, `quest_cafe = active` |
| C | Soundcheck Gone Wrong | Café De Kat level | find Geoff, play the gig | `cafe_finished` |
| D | Static Between Stations | film + Static map + Sync Signal level | clear the Static | `sync_signal_finished` |
| End | Back at Café De Kat's door | map | "Tour day 1 complete!" | (end, for now) |

---

## Intro film
- **Where:** map, in front of the storage.
- **Start:** title screen, Start tour (`intro_pending`).
- **Beats:**
  - Jay bikes in, meets Nikki and Joep.
  - The van arrives (Geordy driving, the Germ in the back).
  - "Anyone seen Geoff?" "Nope."
  - Mission: gear first, then Geoff (last seen at the International).
- **End:** Geordy calls Jay over for the gate code (`intro_seen`).
- Skippable (E / Enter / Space).

## Chapter A: the gear
**Start:** the band stands on the street, Geoff still missing.
**End:** all four instruments in the van, everybody boards (`quest_geoff = searching`).

Map steps
1. Talk to Geordy → gate code 4-0-2-5 (`gate_code`).
2. Keypad on the gate is broken → Joep hacks it (`HackPuzzle`, 2 boards) → `storage_gate_open`.
3. Enter the Storage level.

Level: **Storage** (`storage.tscn`) — every room needs more than one member.
| Room | Puzzle | Skills |
|---|---|---|
| Dock | dead goods lift | Joep hacks it |
| Floor 2 | stud wall | Jay slaps |
| Floor 2 | roller shutter | Germ holds the plate, Joep hacks the motor (`shutter_jammed`) |
| Floor 2 | 6 broken floor tiles | Nikki's bridge |
| Floor 2 | cracked slab → pocket | Germ stomps |
| Floor 2 | 5-tile shelf with a beer | Joep double jumps |
| Beth's room (hidden) | t-shirts → key (`beth_key`); optional Monster can for Geordy (+25 coins) | — |
| Unit 13 | the four instruments (`loaded_<member>`) | see below |

Unit 13 instruments
- Joep's keys: high shelf (double jump).
- Germ's drums: under a cracked slab (stomp).
- Nikki's guitar: caged on a pin (poke).
- Jay's bass: behind a thick wall (boosted slap, Joep boosts).
- Geoff's mic: he has it with him.

Finish: carry them to the van (`van_loaded`, `storage_unlocked`) → all to Geordy: "Everybody in the van!" (`by_the_van`) → E at the van: "Next stop: the International!"

## Chapter B: get Geoff
**Start:** drive west to the P by the International door.
**End:** Geoff in the party, van boarded: "To Café De Kat: the first gig!" (`quest_geoff = done`, `quest_cafe = active`).

Level: **The International** (`the_international.tscn`)
- Geoff waits at the bar: he lost a flip-flop.
- It is in the attic. Route:
  - **Lobby:** Jay slaps the glass key cabinet → HOTEL key.
  - **Landing:** heavy luggage → Joep boosts Jay's slap (or Four + Slap).
  - **Corridor:** Joep hacks the camera's wall plug, Nikki pokes the lift button (hold up + A).
  - **Attic:** take the flip-flop.
- Return to Geoff (`geoff_found`), all five leave by the front door.

## Chapter C: Soundcheck Gone Wrong
**Level 1:** `soundcheck.tscn`, behind the Café De Kat door.
**Start:** four band members arrive in the rain. Geoff is asleep somewhere (MISSING card).
**End:** the gig is played, exit through the encore door (`cafe_finished`) → end card (FINISHED / COMPLETED with all 5 side quests).

Rules
- Solo respawn at your own checkpoint.
- Doors take only the active member.
- Geoff now wears gig clothes (`geoff_dressed`).

Rooms in order
| Room | Teaches / needs | Flags |
|---|---|---|
| R0 Alley | crate, pillars, fragile wall, plate, live puddle, pit | `alley_cable_off` |
| R1 Hub | 3 floors, freight lift, side-quest NPCs (driver, sound engineer, stage hand, merch, promoter) | — |
| R2 Loading bay | chain ramp (Jay), bridge (Nikki), plate + goods lift, main fuse | `fuse_installed` |
| R3 Basement | Germ stomps 2 floors, Joep hacks gate, boosted stomp down chimney, breaker | `breaker_on` |
| R4 Cellar | water and gators, thick wall (Four + Slap), pump clog | `broken_pump_clog`, `pump_running`, `combo_done` |
| R5a Fire escape | light feet only: crumbling steps, wall-jump shaft, gondola | — |
| R5b Neon roof | JAYATHECAT sign, wind, roof guard, skylight hatch | `sign_fixed` |
| R6 Green rooms | hack + poke drop the case; Geoff found; Showstopper clears corridor | `case_dropped`, `singer_found`, `corridor_cleared` |
| R7 Rig / R7G Gallery | catwalks, spotlights, counterweight truss B, winch pin | `gallery_plate`, `pin_out`, `truss_lowered` |
| R8 Stage | truss over the pit, security waves, 5 cue marks → encore exit | `wave_started`, `wave_cleared`, `encore` |

## Chapter D: Static Between Stations
**Start:** the van leaves Café De Kat at 02:14 in the rain.
**End:** the Master Switch clears the Static (`sync_signal_finished`).

| Step | What | Flag |
|---|---|---|
| D1 Film | `static_transition.tscn`, 75 s comic, skippable: hand on the radio, storm, crash into the Static | `static_film_seen` |
| D2 Static map | `static_map.tscn`: van crawls along the causeway, dies; Geordy stays to fix it | `static_map_arrived` |
| D2 Walk | pick up the frequency gun (R draws, A fires), walk east to the tower | `gun_holder`, `static_map_walked` |
| D3 Sync Signal | `sync_signal.tscn`, 5 rooms (below) | see below |
| D4 Back | map, Café De Kat's door: "Tour day 1 complete! The Static is quiet... for now." Van radio stays off. | — |

Sync Signal rooms
| Room | Flags |
|---|---|
| 1 Split Frequency | `r1_gate_open` |
| 2 Carrier Lock | `r2_stairs` |
| 3 Echo Sync | `core_synced` |
| 4 Phase Gauntlet | `r4_synced` |
| 5 Master Sync | `master_unlocked`, `master_thrown`, `static_cleared` |
- Every big gate needs several members at once.
- Enemies: Frequency Hunters, Echo Doubles, carrier lasers.
- Joep uses Signal Rewire hack panels.
- COMPLETED = three voices + fragment + Geoff's switch.

---

## Open threads (not in the story yet)
- The garage (yard sign "THE GARAGE: coming soon"): paint and upgrade the van, unlock instruments.
- Studio base (party board, couch) → practice hall (abilities test level).
- `Story.chapter()` stays "C" on the map; "D" exists only in level selection.

## How to change the story
**Reorder**
- A → B is fixed by flags: B needs `quest_geoff = searching` (set by boarding the van).
- B → C is fixed by `quest_cafe = active`.
- C → D by `cafe_finished`.
- To swap chapters, change which flag each one sets/needs in `scripts/story/story.gd`.

**Skip**
- Set the later chapter's start flags directly. The title menu's **Level selection** already does this (`TitleScreen.story_flags`, `Game.level_flags`).

**Edit**
- Dialogue/objectives: `scripts/story/story.gd`, `world_intro.gd`.
- Rooms: the level scenes. Storage and Soundcheck are generated by `tools/scene_edits/`. The world map is hand-edited (never run `build_world_map.gd`).

**Add**
- New chapter: add a quest flag, an `Story.objective()` line, a door/trigger on the map, a level scene, an end flag.
- New room: add a room with its own level flags, then gate the next room on them.
- Update `docs/story.md`, `tests/test_story.gd` and the matching level test.

**Per-step checklist**
1. Start flag (what unlocks it)?
2. End flag (what it sets)?
3. Which members are needed (see `docs/skills.md`)?
4. Objective text for the HUD?
5. Test updated?
