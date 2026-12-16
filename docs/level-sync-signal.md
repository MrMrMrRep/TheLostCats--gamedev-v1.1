# Static Between Stations — "Sync Signal" (as built, 2026-12-11)

Chapter D. Straight out of Soundcheck Gone Wrong the van radio glitches the
band into the Static, a world between radio stations; the first level there
is **Sync Signal**. Built from the design doc *Static Between Stations / Sync
Signal* (2026-12). This page says what is in the game and where the build
differs from the doc.

| What | Where |
|---|---|
| The film (an animated comic: van → radio glitch → the moon tears → the Static) | `scenes/story/static_transition.tscn`, `scripts/story/static_transition.gd` (`StaticTransition`), `shaders/comic_grade.gdshader` |
| The Static map (the van breaks down → the road → the tower) | `scenes/world/static_map.tscn` (generator `tools/scene_edits/2026_12_11_make_static_map.gd`), `scripts/story/static_arrival.gd` (`StaticArrival`), `scripts/props/static/static_van.gd`, `scripts/fx/static_water.gd` |
| The level | `scenes/levels/sync_signal.tscn` (generator `tools/scene_edits/2026_12_11_make_sync_signal.gd`), `scripts/levels/sync_signal.gd` (`SyncSignalLevel`) |
| The props | `scripts/props/static/` |
| The hack minigame | `scenes/minigames/signal_rewire/`, `scripts/minigames/signal_rewire/`, boards in `resources/minigames/rewire_puzzles/` (generator `tools/make_rewire_puzzles.gd`) |
| Numbers | `resources/config/sync_signal_config.tres` (`SyncSignalConfig`) |
| Look | SpriteCook art in `assets/static/` (composed by `tools/static_art.py`), `scripts/fx/static_scenery.gd` + `static_scenery_presets.gd` (`StaticScenery`: the parallax backdrops), `scripts/fx/static_palette.gd`, `scripts/levels/static_block.gd`, `shaders/crt_signal.gdshader` |
| Sound | `tools/make_static_audio.py` → `audio/music/static_ambient.wav`, `radio_detuned.wav`, 24 sfx |
| Tests | `tests/test_signal_rewire.gd` (the minigame), `tests/test_sync_signal.gd` (level, film, map, level selection) |
| Screenshots | `tools/level_capture.gd` (a level at chosen spawns; `--times=` for a cutscene, `--flags=static_map_arrived` to skip the arrival), `tools/film_capture.gd` (the film at chosen seconds) |

## The flow

1. Soundcheck R8, out of the encore exit: `cafe_finished`, the gig result,
   then the **film** (the soundcheck's `Exit` door now targets it).
2. The film (75.5 s, E / Enter / Space skips after 0.6 s), an animated comic
   on a paper page: panels slide in, the camera pans inside them, captions
   and balloons type on. Café De Kat at 02:14 in the rain, all five into the
   van; Geordy at the wheel, Geoff in front (in his gig clothes); the hand on
   the radio dial, static crawling out; the rear-view mirror, four scared
   faces. Then it goes wild (`chaos()`): hard cuts faster and faster (the
   radio, the faces, the cab, the road; `CUTS`), lightning and thunder
   (`LIGHTNING`), driving rain, the page shaking, TV snow, the radio's noise
   flat out (`static_burst`), everyone shouting; the van head-on through the
   storm; a quick pan past the red moon; the page tears; the whole world rips
   open on the Static; then calm: the skull in the mirror ("Geordy didn't
   blink"), the Static (the eye in the sea, the van on the causeway), the
   title card. The colours start as the city's and turn into the Static's
   between 43 s and 56 s. Sets `static_film_seen`, puts all five in the
   party, goes to the Static map (where the van breaks down; the old tower
   page is gone, the map's arrival tells that now).
3. The Static map (`static_map.tscn`): the same side view as the city map,
   at the map's 1x scale, 28,800 px of road across ten zones (before Chapter D
   the walk ends at the tower at 9,600 px). It opens with **the
   arrival** (`scripts/story/static_arrival.gd`, `StaticArrival`, 71 s, E /
   Enter / Space skips, once: Game flag `static_map_arrived`): from black the
   van crawls east (48 px/s) with all five in the back and Geordy at the
   wheel, and they talk (where are we, the green moon, the eye in the water,
   the dead radio, the clock stuck at 02:14). Halfway (28.5 s) the engine
   coughs, clunks, groans and dies in black smoke; it stops at x 2,000. They
   get out and talk: what now? Geordy saw a big door way down the road
   coming in (the camera pulls out wide, looking east), stays with
   the van to fix it, and sends the band to have a look. Then the game starts
   (Joep). Geordy stays at the bonnet (`FIX_LINES`, a clank now and then);
   the van keeps smoking. In the road just ahead of it (x 2,150) lies the
   **frequency gun** (`FreqGun`, an `ItemPickup`; for now: "we'll find it
   somewhere"): walk over it, R draws it, A fires, 8 ways
   ([`skills.md`](skills.md)). East of it: floating coral rocks, the eye in the
   sea (it blinks), dishes and pylons, the dark sea mirroring all of it, the
   tower at the east end. Its door (`TowerDoor`, sets `static_map_walked`)
   leads into Sync Signal. Sounds: `van_engine` (loop), `van_sputter`,
   `van_clunk`, `van_groan`, `van_die`, `steam_hiss` (`tools/make_static_audio.py`).
   **Zoom**: the map is one fixed picture (`StaticScenery.base_view`: the
   parallax follows the view's middle; the camera holds y 180,
   `Level.camera_fixed_y`). The pause menu's zoom crops it (120%) or widens it
   (80%: more starry sky over it, more sea and foreground rocks under it,
   `overscan`); 50% and 65% stay at 80% here (`Level.camera_min_zoom`). The
   arrival's shots ignore the player's zoom.
4. Sync Signal: five rooms, all five members, no solo respawn, doors move
   the whole band, one Showstopper charge.
5. Out of the exit (after the Master Switch): the result card
   (`SyncSignalLevel.ranking()`, through `GigResult.present(host, info)`),
   `sync_signal_finished`, back on the map at Café De Kat's door. The map
   objective reads "Tour day 1 complete! The Static is quiet... for now".

## Signal Rewire (Joep's hack)

A modal Circix-style board (`SignalRewireMinigame`, `RewireGrid` holds the
rules): each node's number is its exact wire count; wires run straight
between neighbours in a row or column, at most two per pair, never cross,
and the finished network is one connected piece. Mouse / touch drag, or
click one node then another, click a wire to cycle it (one, two, none);
keys and gamepad move a cursor (Space / A picks; Z / X undo, Y / RB redo,
H / Y hint, R / Back restart, Esc / B back). Hint (one wire of the
solution), Undo, Restart, Back (= cancel). Dark neon look: cyan / green on indigo, CRT scan
lines and a glitch pulse (`crt_signal.gdshader`). `hack_completed(success)`.

Panels (`SignalHackPanel`, groups `hack_panel` + `hackable`): only Joep can
use one (anyone else: "Needs Joep"); E starts his 1 s hack channel, then the
board. Solved: its flag, its targets, a burst (`SignalBurst`) + `hack_success`
+ a floating line; the effect is permanent. Cancelled or failed: closes,
"Signal lost. Try again.", the panel stays usable.

| Room | Panel | Board | Effect |
|---|---|---|---|
| R1 | StabiliseHack | `r1_split_frequency` 3×3, 6 nodes | the phase floor holds (`r1_stable`) |
| R2 | WindowHack | `r2_carrier_lock` 4×4, 8 nodes | the armed-lever window 4.0 → 5.5 s (`r2_hacked`) |
| R3 | SpawnerHack | `r3_echo_sync` 5×5, 11 nodes | one echo spawner off (`r3_spawner_off`) |
| R4 | EmitterHack | `r4_phase_gauntlet` 5×5, 13 nodes | the final laser thins and blinks (`r4_hacked`) |
| R5 | PowerNodeHack (**mandatory**) | `finale_master_sync` 5×5, 14 nodes, wires at most 2 cells long | `master_power`, live for 2.5 s; re-patch to make it live again |

## The rooms

Every major gate is a **sync lock** (`SyncLock`): its sources (levers,
plates, the damper, the cable, the power node) must be live at the same time.

| Room | Size (tiles) | The gate | Hazards / enemies | Also |
|---|---|---|---|---|
| R1 Split Frequency | 88×18 | three at once: LeverA on the high ledge (Joep: wall-jump shaft), LeverB on the middle platform, the plate in the pit (Jay or the Germ) → the frequency door (`r1_gate_open`) | phase floor (solid 3.2 s, gone 2.0 s; waveform platforms rise when it goes), a Frequency Hunter asleep over the middle | residual voice 1 (Geordy and the van stayed behind on the map) |
| R2 Carrier Lock | 36×32 | three armed levers (each stays armed 4.0 s) → the stair appears (`r2_stairs`) | scan-line platforms, a patrolling hunter (its trail lights while it patrols), a cracked floor over Lever1 (the Germ) | Lever3 in an alcove |
| R3 Echo Sync | 56×22 | three cats on the Core for 3 s (`core_synced`) | Echo Doubles: one cat alone in the open for 2 s spawns one (max 3), it replays that cat 1.2 s late and hurts on touch; switching member breaks them; the trap floor drops them (the Germ stomps it at the right time) | a void to bridge (Nikki), the calm node (Geoff), residual voice 2 |
| R4 Phase Gauntlet | 88×14 | LeverL + LeverR held together → a 4 s safe corridor (`r4_corridor`, `r4_synced`) | sweeping, rotating and fixed carrier lasers, a tunnel hunter, a bass wall (Jay) | the Clear Signal fragment (secret), the shut-off node (Geoff: nearest laser off 6 s) |
| R5 Master Sync | 44×28 | four at once within 2.5 s: plate, damper (the Germ's stomp), cable (Nikki's sustained bridge spans it), power node (Joep's hack) → `master_unlocked` → the Master Switch | the tower laser, the elite hunter (arrives 1 s after the first of the four goes live) | Geoff throwing the switch after a Showstopper: the final voice; residual voice 3 |

Each room has a checkpoint; Geordy (back at the van on the map) comes on
the radio after 20 s without input (a hint for the room) and at the big moments.

The rooms were made wider (2026-12-11) by stretching open ground into the
doc's layouts (`splits` in the generator: R1 walks 28 tiles from the start to
the first phase floor), so every room has a stretch to just walk and look.
Each room has its own painted backdrop (`StaticScenery` preset `r1`–`r5`):
an orange dusk with a cream sun (R1), a blood-red storm (R2), a dish
silhouetted against the sun (R3), a giant moon over a dish array (R4), a
pale blue sky over a wrecked dish and a flower field (R5); pylons, tangled
poles, dishes and a wreck in the middle distance at their own parallax;
dark flowers in front of the band; the floor is a cracked-earth tile.

## Enemies and props (`scripts/props/static/`)

`FrequencyHunter` (an `Enemy`, kind DRONE: a scanning cone, wakes on sight or
on a Riff bridge held 6 s in its room, a beam that hurts every 0.7 s; Jay's
slap knocks it back and stuns it, Geoff persuades it to look away 4 s, the
Showstopper stuns it 4 s; the elite: wider, faster, 5 HP), `EchoDouble` +
`EchoSpawner` + `EchoTrapFloor`, `CarrierLaser` (sweep-y, sweep-x, rotate,
fixed; can be weakened or switched off by flags), `SignalPlatform` (phase,
waveform, scan-line, always), `SyncLever` (hold or armed), `SyncLock`,
`FrequencyDoor`, `SyncCore`, `ResidualVoice` (Geoff: lore; a voice "node"
calms echoes or shuts a laser), `CableLink`, `StompTrigger` (the damper),
`MasterSwitch`, `ClearSignalFragment`, `StaticVan`, `SignalHackPanel`.

No member's abilities changed: Geoff persuade + Showstopper, Nikki's Riff
bridge, Jay's slap and wall break, Joep's movement + hack + boost, the
Germ's stomp + guard are used as they are.

## The result

COMPLETED with the Master Switch thrown, all three residual voices heard and
the Clear Signal fragment; otherwise FINISHED, with what was missed.

## Where the build differs from the design doc

- **The film**: the doc's revised beat sheet (§6: Geordy drives, Geoff in
  the front, four in the back) is used, told as an animated comic, with more
  chaos when the radio turns; it runs 75.5 s.
- **Names**: "Geordy" (the user's spelling; the doc and older code had
  "Geordie"). Identifiers keep `geordie` (node names, `npc_geordie` sprites,
  `GEORDIE_AT`, the arrival's `geordie` export) so scenes and saves don't
  break; every word on screen says Geordy. File and node paths are snake_case
  like the rest of the project.
- **Room layout**: the doc's room-by-room layout (§3) is followed; every
  number the doc gives is in `sync_signal_config.tres`, so it can be tuned
  without touching scripts.
- **Simultaneity**: the finale's momentary actions (the stomp, the hack)
  count as "live" for 2.5 s (`finale_overlap`), the plate and the sustained
  cable for as long as they're held; Split Frequency waits 0.4 s with all
  three held (no jitter).
- **Palette**: the Static has its own palette (`StaticPalette`; see
  `art-style.md` §3b), an exception to the 32-colour map palette, as the doc
  asks; the darkest colour is an indigo, not black.
- **The Static overworld map** (§7) runs from the van to the tower and on east
  through ten zones to the Chapter D camp, Static Sally's booth and the
  drowned town. The later Static levels aren't built yet. After Sync Signal
  the band is back on the city map. Zone-specific life (reeds, fireflies, salt
  crystals, gulls, smoke) is drawn by `scripts/fx/static_life.gd`; zone borders
  are named and given a wind cue by `scripts/fx/static_zone.gd`, and the eye
  holds its stare while the band is on its shore.
- **Sounds** are synthesised placeholders (`tools/make_static_audio.py`).

## Testing

The title menu's Level selection has "Chapter D: into the Static (film)",
"Chapter D: the Static (map)" and "Sync Signal R1"–"R5" (story flags of chapter D = `cafe_finished`).
`tools/run_tests.sh test_signal_rewire test_sync_signal`.
