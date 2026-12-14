# The Lost Cats — Project Plan & Status

_Re-baselined 2026-12-14, `main` at `de9948c`; the plan spans October–December (Phase A (§6) done 2026-10-28). Written from the repo: the docs in `docs/`, the code, the configs and the GitHub state. It sits above [`v1-plan.md`](v1-plan.md) (the milestone checklist), [`gdd-review.md`](gdd-review.md) (design decisions), [`art-style.md`](art-style.md) / [`city-layout.md`](city-layout.md) (look) and [`editing-the-world.md`](editing-the-world.md) (how to edit)._

---

## 1. The game in short

**"The Lost Cats: Nine Lives on the Road"**: a 2D side-view pixel game about a real band on tour.

| Pillar | Reference | What it means here |
|---|---|---|
| Co-op puzzles | The Lost Vikings | 5 band members, each with one thing only they can do; levels gate on those |
| Controls | Celeste | Tight shared controller (coyote, buffer, jump cut, corner correction); members differ only in speed, jump height and one verb |
| Look and pace | Kingdom Eighties | A calm, reflective world map (walk, bike, van) between tense levels (gigs) |

**Cast and skills** (v3, 2026-12-11; full reference and gating matrix in [`skills.md`](skills.md)). One speed per member (no run), ropes for everyone; two buttons per member, A (J) and B (K). Power / HP / slots grow with weight: Geoff and Joep 2, Nikki 3, Jay 4, the Germ 5.

| Member | Instrument | A | B | Extras |
|---|---|---|---|---|
| Geoff | vocals | persuade people, staff doors | the Showstopper (1-2 per level): security become fans, crowds clear | cheaper prices |
| Nikki | guitar | poke, 10 tiles, aimed | Riff bridge, 6 tiles, held when you switch away | loud: wakes enemies |
| Jay | bass | slap: stun, fragile walls, chains | slap; armed for Four + Slap | heavy plates |
| Joep | keys | hack (a 1 s channel) | boost a bandmate (8 s) | double jump, wall jump, crawl, head-bop |
| the Germ | drums | sticks (3-hit chain) | Four on the Floor: stun, cracked floors; armed for Four + Slap | guard (hold down) |

**Loop** ([`story.md`](story.md)): chapter A — an intro film at the band's storage, Geordy's gate code, Joep hacks the broken keypad (a wiring puzzle), the storage level (the four of them; Geoff is still lost): every member's one skill up to unit 13, Beth's key, the instruments one each into the van, everybody in → chapter B — drive to Hotel-Café International (park in the P by the door), where Geoff sits at the bar without his flip-flop; find it, all five back in the van → chapter C — Level 1 "Soundcheck Gone Wrong" behind the Café De Kat door: eleven rooms, Geoff asleep in the green rooms, the stage and the encore → chapter D — "Static Between Stations": a 75 s comic film (the van radio glitches the band into the Static), the Static map (the road to the radio tower), then Level 2 "Sync Signal": five rooms of simultaneous multi-member gates, Joep's Signal Rewire hack panels ([`level-sync-signal.md`](level-sync-signal.md)) → back on the map, "Tour day 1 complete!" (the end, for now). The title menu's Level selection (for testing) starts any chapter, soundcheck room, the Static map or Sync Signal room. The base is in the studio.

**v1 goal** (from `v1-plan.md`): a vertical slice that proves the controls feel good for all 5, the co-op puzzles are fun, and the calm map balances the tense levels. It should *play* right; it doesn't have to look final.

---

## 2. Style guide (condensed)

Full version: `docs/art-style.md`, `docs/city-layout.md`.

- **Look**: crisp pixel art, an Amsterdam canal front seen from across the water. Saturated blue sky, big clouds, narrow gabled houses in slate blue + Dutch orange + warm brick, cream trims, a canal mirroring the street.
- **Palette**: 32 fixed colours (table in `art-style.md` §3). Checked by `tools/check_palette.py`; `shaders/palette_snap.gdshader` + `color_grade.gdshader` keep the world on palette (teal pushed towards azure).
- **Rules**: no pure black (darkest = navy `#232c42` / glass `#1e2433`); light from the top-left (right edge one shade darker); orange is an accent (~1 in 4 houses); every element gets frame + shadow + one highlight; one small story per house, no more; no two neighbours share a colour.
- **Pixel density**: the city is drawn at the band sprites' density ("art px" = half a world px). Band = 27 world px tall on the map.
- **Scale**: door 17×34, window 11×18, car 62×22, our van 81×34, canal house 54–72 wide (`city-layout.md` §3).
- **Layers** (back → front): sky, sun, clouds, far skyline, back street, trees/lamps, play layer, quay, water (live reflection shader), foreground (parallax 1.3).
- **Camera**: walk 1.5× (1.33 moving), bike 1.4/1.2, van 1.33/1.1, road trip 0.5×. Levels 2×.
- **UI**: one pixel font for everything (`scripts/ui/ui_font.gd`), 1 px outlines, navy shadows.
- **Characters**: 56×56 cells, facing right, feet on the bottom edge, ~22×32 body; required rows idle/run/jump_start/jump/fall/land/hurt/death + ability rows (§8 of `art-style.md`).
- **Audio**: map ~80–90 BPM dub/reggae (calm), levels ~140–160 BPM ska-punk (tense), 1.5 s crossfade. Current files are generated placeholders (`tools/make_audio.py`).

---

## 3. Tech stack and connectivities

| Area | What's used |
|---|---|
| Engine | **Summer Engine 0.7.3** (a Godot 4.7 fork) on macOS. On Linux / cloud agents: official **Godot 4.7.2** (Summer has no Linux build; see `.summer/AGENTS.md`) |
| Language | GDScript only (the `[dotnet]` section in `project.godot` was a leftover, removed 2026-12-14) |
| Renderer | Forward+ (desktop); web export runs on Compatibility/WebGL2 |
| Display | 640×360 viewport, integer scaling, nearest filter, pixel snap |
| Autoloads | `Game` (state, quest flags), `SceneRouter` (doors + fades), `Audio` (crossfade, SFX), `Pause`, `TouchPad` (on-screen gamepad for phones) |
| Data | All tunables in `resources/config/*.tres` and `resources/profiles/*.tres` (hot-reload while running from Summer) |
| Hosting | **GitHub Pages** from the `gh-pages` branch: https://mrmrmrrep.github.io/TheLostCats--gamedev-v1.1/, published by `.github/workflows/web.yml` after Tests pass on `main` |
| Other export | `summer.games` preset (writes `TheLostCats -gamedev-v1.1.zip` into the repo root; now git-ignored) |
| CI | `.github/workflows/tests.yml`: all headless tests on PRs and on `main`, quick and slow suites side by side (`tools/run_tests.sh --quick` / `--slow`, Godot via `tools/install_godot.sh`, import cached) |
| Assets repo | `the-lost-cats--assets` (separate repo): finished band sprites, copied in by `tools/sync_sprites.sh` |

**MCP servers / external services** (`.cursor/mcp.json`)

| Server | Used for |
|---|---|
| `summer-engine` (`npx summer-engine@latest mcp`) | Editor control from an agent (Cursor) |
| `spritecook` (`https://mcp.spritecook.ai/mcp/cursor`) | AI pixel-art edits of the side openings and house rows (`tools/spritecook/README.md`, asset ids in `spritecook-assets.json`) |

**Agent skills** (`.agents/skills/`, locked in `skills-lock.json`, source `gamedev-skills/awesome-gamedev-agent-skills`; `.grok/skills` symlinks a subset).
Relevant to this game: `godot-2d-movement`, `platformer`, `godot-gdscript(-patterns)`, `godot-gdscript-headless-testing`, `godot-nodes-scenes`, `godot-resources`, `godot-signals-groups`, `godot-physics`, `godot-tilemap`, `godot-animation`, `godot-shaders`/`shader-programming`, `godot-ui-control`, `game-ui-ux`, `camera-systems`, `game-feel`, `audio-design`/`godot-audio`, `level-design`, `puzzle`, `dialogue-systems`, `save-systems`, `input-systems`, `performance-optimization`, `screenshot-testing`, `create-game-assets`, `godot-export`, `itch-publish`, `steam-publish`.
Not relevant (can be removed to cut noise): `fps-shooter`, `card-game`, `tower-defense`, `roguelike`, `survival-crafting`, `godot-3d-essentials`, `godot-multiplayer`, `godot-csharp`, `visual-novel`, `rpg`, `procedural-gen` (until the procedural map), `ai-behavior-trees-utility-ai`.

**Claude Code skills** (`.claude/skills/`): the relevant ones above are linked from `.agents/skills/`, plus three project skills: `lostcats-tests` (run/write the headless tests), `lostcats-web-deploy` (Pages build), `lostcats-playtest` (the M11 procedure).

**Cloud sessions**: `.claude/hooks/session-start.sh` installs Godot 4.7.2 (checksum-verified) as `godot` / `Summer` and imports the project. It is registered in `.claude/settings.json` (with allow rules for `godot`, `Summer` and `tools/run_tests.sh`; see §6, Phase A).

---

## 4. Build status

### Milestones (`v1-plan.md`)

| Milestone | Status | Notes |
|---|---|---|
| M0 Setup | ✅ | |
| M1 Assets index | ✅ | |
| M2 Baseline scene | ✅ | |
| M3 Celeste controller + stamina | ✅ | hands-on feel check still open |
| M4 Band / party system | ✅ | hands-on check still open |
| M5 Level framework | ✅ | |
| M6 Abilities | ✅ → reworked as M6b | skill set v3 (2026-12-11): one speed (no run), ropes for everyone, two buttons (A/B) plus each member's own skill ([`skills.md`](skills.md)) |
| M7 Items & inventory | ✅ | |
| M8 World map | ✅ (well beyond scope) | 18k+ px city, traffic, day/night, radio, airport. **Rebuilt** (2026-10-28/29) from the SpriteCook kit, the whole town 6400–18706 plus the airport: hotels, park and theatre, old town, red light district (De Wallen, with its night life), canal belt, flats, industry, the band's storage; side streets run into the street ([`city-layout.md`](city-layout.md) §8–10) |
| M9 Slice level "Café De Kat" | ✅ | `scenes/levels/venue_puzzle.tscn`: BackEntrance, Storage, Bar, Backstage, Finale; Gwinny hidden NPC; end screen |
| Story level "The International" (2026-11-02) | ✅ | `scenes/levels/the_international.tscn`: Bar, Stairs, Corridor, Attic, on SpriteCook paintings of the real Hotel-Café International (Warmoesstraat). Geoff starts lost (`Game.missing`: not on the map, at the base or on the party board) and sleeps in the attic; Nikki's ramp to the key, The Germ through the luggage and holding the lift gate, Joep hacking the camera's wall plug; exit sets `geoff_found`, then Geordy: "load the van" (`quest_geoff`) before the café gig. Generator: `tools/scene_edits/2026_11_02_make_the_international.gd`; art: `tools/spritecook/international.py` |
| Story chapters A and B, one skill per member (2026-12-10) | ✅ | Intro film (`WorldIntro`), the wiring-puzzle hack (`HackPuzzle`), the storage level (`scenes/levels/storage.tscn`: Dock, Floor2, BethRoom, Unit), `VanDock` / `InstrumentPickup` / `LevelNpc`; The International reworked (Geoff at the bar, flip-flop in the attic). Each member has one skill (K); L only plays the instrument. Base moved into the studio. See [`story.md`](story.md); test `tests/test_story.gd` |
| Story swap, city room and skyline (2026-12-11) | ✅ | Chapters reordered: A the gear (storage, four of them), B get Geoff at The International (P by its door), C the gig, then "Tour day 1 complete!". Smooth zoom (per-frame smooth damp; +/- glides), subtler night windows on real windows only, steady tourist boats, pocket parks and lanes between the houses, landmarks over the roofs, smoking factories by the east motorway. See [`story.md`](story.md), city-layout §21 |
| Skills v3 + Level 1 "Soundcheck Gone Wrong" (2026-12-11) | ✅ | New skill set from CHARACTERSKILLS ([`skills.md`](skills.md)); `scenes/levels/soundcheck.tscn` (11 rooms, enemies on one state machine, side quests) replaces the old venue puzzle as chapter C; storage, The International and the practice hall reworked for the new skills (new puzzles: Floor 2's shutter plate + hack, unit 13's four instrument puzzles, the International's glass cabinet, heavy luggage and poke-button lift); title menu Level selection. Tests `test_abilities` (52), `test_soundcheck` |
| M10 Pace, audio & juice | ✅ (one item open) | crossfade 1.5 s (`audio.gd`), dust/squash/hit-stop/shake (`scripts/fx/`), 18 SFX, title + pause. Open: zoom tween on world ↔ level doors (they fade only) |
| M11 Playtest, tune & balance | ❌ not started | no `docs/v1-playtest-notes.md` |

Extra work outside the v1 plan: day/night cycle (`day_config.tres`), base / party board (`scenes/levels/base.tscn`), touch gamepad + mobile fullscreen for the web, title "pick who starts", canal loading screen, final sprite sheets for Joep, Jay, Nikki, The Germ and Geoff.

Chapter D (2026-12-11): "Static Between Stations" — the van-radio film out of the soundcheck, Level 2 "Sync Signal" (five rooms, simultaneous multi-member gates), the Signal Rewire hack minigame (Joep's panels), the Static props and enemies, its own palette and placeholder sounds; tests `test_signal_rewire`, `test_sync_signal` ([`level-sync-signal.md`](level-sync-signal.md)).

Performance pass (2026-11-02): the map-wide drawings (the street, the polder, the skyline) only draw what's near the camera (`scripts/world/view_window.gd`), about 980 → 180 draw calls a frame in town; the van radio plays pre-rendered loops instead of synthesising every sample in GDScript, which stuttered whenever a frame ran long (since 2026-12-12 the radio plays recorded broadcasts instead, see above).

The Static's look (2026-12-11): all of the Static's art is now painted with SpriteCook (HD, styled on the reference paintings; ids in `assets/static/spritecook-assets.json`, composed by `tools/static_art.py`) in a new palette from "Static overworld map 1/2" (`art-style.md` §3b). The film is a 92 s animated comic (panels, pans, a page tear, balloons; the city's colours turn into the Static's). New: the Static overworld map (`scenes/world/static_map.tscn`, 1x camera, parallax layers, the eye, the mirror sea, the tower door into Sync Signal). Sync Signal's rooms are wider (R1 88 tiles; a walk to the first phase floor) with a painted parallax backdrop per room (`StaticScenery`) and a cracked-earth floor. Screenshot tools `tools/level_capture.gd`, `tools/film_capture.gd`. Tests `test_sync_signal` (106).

The Static map's arrival (2026-12-12): the map is twice as long (9,600 px, doubled to the west). It opens with a 71 s skippable cutscene (`StaticArrival`): the van crawls in with everyone talking, breaks down halfway (smoke, sputters, a clunk, a weird groan), they get out, Geordy saw a big door way down the road and stays to fix the van; then the game starts. New van sounds in `tools/make_static_audio.py`; `StaticVan` drives, carries the band in its windows and smokes. The van on this map used to be drawn behind the scenery (z -1); fixed. Zoom fix: the map's layers were pinned to the view's bottom-left, so at any zoom but 100% they slid against the road (floating poles, the sea strip rising, the foreground and the water moving, the front layer mid-screen when zoomed out). Now the parallax follows the view's middle (`StaticScenery.base_view`), the camera holds y 180 (`Level.camera_fixed_y`), sky and sea reach 60 px past the map (`overscan`), and the map goes no wider than 80% (`Level.camera_min_zoom`); the arrival ignores the player's zoom. The far tower on the horizon is gone. Tests `test_sync_signal` (124).

Geoff's gig clothes, the film reworked, Geordy (2026-12-12): Geoff wears new clothes from the soundcheck's green room on (black shirt half open, grey baggy trousers, flip-flops, beanie, sunglasses, tattoos; a second sheet `singer_geoff_gig` drawn and animated with SpriteCook from the user's photo, `MovementProfile.gig_frames`, `Story.dressed_for_gig()`). The film is 75.5 s: Geoff redrawn in the new clothes and likeness, no complaining in the van (they're scared), a chaos stretch when the radio turns (hard cuts, lightning, thunder, rain, shake, TV snow, the radio's noise flat out), the van head-on, a new picture of the world ripping open; the slow side view is 3 s and the tower page is gone. On the bikes he rides in them too (`bike_ride_geoff_gig.png`, `tools/make_bike_riders.py`). No Geordy and no van in Sync Signal R1 (they stayed on the map). On screen it's "Geordy" everywhere; identifiers keep `geordie`. Tests `test_sync_signal` (128), `test_soundcheck` (42).

The van radio (2026-12-12): the procedural songs are replaced by the user's recorded broadcasts on four stations, plus off: R in the van turns the dial 1 ChillX 69.7 FM (The Slow Lane, then its 8-bit broadcast, then again), 2 Pixel FM (Saturday Selects), 3 Space FM, 4 Dance Dance Retribution (DDR), 5 off. The stations are live: each one is a loop running against the real clock (`VanRadio.live()`, Unix time plus each station's own start), so tuning back in finds it further on, and nothing has to play to keep it going. Only what you hear plays: one 60 s piece at a time (Ogg Vorbis, mono, 22 kHz, ~30 kbps; 226 pieces, 53 MB in `audio/stations/`, made by `tools/make_radio_stations.py` from the .m4a sources, which aren't in the repository), the next one fetched 12 s before it's needed. That folder isn't imported or packed (the web .pck stays 20 MB): the game reads it from the project folder, the web build fetches it a minute at a time from `stations/` next to index.html (the Web workflow copies it there), other exports from the Pages URL. Out of the van the radio plays on from the parked van, quieter and muffled (a low-pass on its own `Radio` bus), fading with distance and stopping past 300 px (live again when you come back); the map's music turns down while it's that close. Numbers: `resources/config/radio_config.tres`; the dial stays put (`Game.radio_channel`). Tests `test_radio` (16).

The frequency gun (2026-12-12): an electric / frequency weapon anyone can carry: a tuning-fork blaster drawn and animated with SpriteCook (the gun, the shot's crackle, the hit's burst; `tools/spritecook/freq_gun.py`). It lies in the road by the broken-down van on the Static map for now. Walk over it: in the holster on the hip; R draws it into the fist or holsters it; drawn, the attack button fires (held: every 0.22 s), 8 ways with the arrows; 12 tiles, 1 dmg + stun, cuts ropes and pins, walls stop it. The numbers are on the item (`resources/items/freq_gun.tres`). Whoever carries it keeps it from scene to scene (Game flag `gun_holder`). Code: `ItemData.gun`, `GunHand`, `FreqShot`, `FreqZap`; sounds `freq_shot`, `freq_zap`, `gun_draw`, `gun_holster` (`tools/make_static_audio.py`). Tests `test_freq_gun` (16).

The Lost Cats, the basecamp, Phase 1 (2026-12-13): the new storyline's Chapter D ([`plan-lost-cats-basecamp.md`](plan-lost-cats-basecamp.md), from the design doc "Static Between Stations, Complete Basecamp Concept"): Joep alone in the Static, a Kingdom-style camp. The Static map runs on east of the tower to 18,000 px (only with Game flag `lost_cats`; before that it ends at the tower as it did). The east is built like Kingdom Two Crowns' islands: a strip of zones from a recipe (`StaticStrip`: the far side, the village, the dish field, the booth), each with seeded, scattered layers on top of the map's own (`StaticScenery` `zone` / `scatter`). The camp (`Basecamp`): day, dusk, night, dawn; scrap, wire, tubes and fragments from piles (`ScrapPile`, `ResourceDrop`); plots to build and upgrade (`BuildPlot`: the Satellite Desk T0–3, cots, antennas, bench, lances, the van bay); the Desk's shield (`SignalShield`); night raiders out of two rifts (`NightRaider`: mites, hunters, brutes) that chew on the shield, then the buildings, then the Desk; Static Sally rescued from her booth (Signal Rewire) and broadcasting from a cot. Numbers: `resources/config/basecamp_config.tres`. Art by SpriteCook (`assets/static/camp/`, `npc_sally`). Level selection: "The Lost Cats: Joep wakes (map)" and "...the camp, day 1". Tests `test_basecamp` (50).

The Static map's zones (2026-12-13): the whole map (now 28,800 px) is cut into ten zones (`StaticStrip.zones()`: the causeway, poppy marsh, the eye's shore, far side, village, dish field, the booth, salt flats, wire forest, drowned town), each with its own ground underfoot (`assets/static/map/ground_*.png`: asphalt, clay, basalt, rust, cobbles, salt, moss, slate) and its own scattered backdrop; only the sky, moon and far ridges are shared. The dishes are rare (five on the whole map). The water comes up to the ground's front edge (`MAP_WATER` 238; the stone embankment is gone). New piles and fragments in the three new zones. Details: [`plan-lost-cats-basecamp.md`](plan-lost-cats-basecamp.md) "The map's zones".

Performance pass 2 (2026-12-11, the Soundcheck): 220–300 ms frames (3–4 FPS) in R0–R2, and physics falling further behind every frame. Cause: every enemy asked `Level.room_at()` for every band member each physics tick, and `room_at()` searched the whole level tree (~1,100 nodes) every call; the slower the frame, the more physics ticks ran to catch up. Fix: the rooms are collected once (`Level.rooms()`). Second: the brick / stone / drape back walls (`SoundcheckRoomArt`) were thousands of 1 px rects (11,700 drawn items in the fire escape), and the alley and roof rebuilt theirs every frame for the rain; now one tiled texture per pattern, drawn once (pixel-identical), and only a small weather layer redraws while on screen. Result (software GL in the cloud, so slower than real hardware): every room 13–18 ms a frame, 60 physics ticks a second; drawn items 250–730 per room. Guards in `tests/test_soundcheck.gd`; measure with `tools/profile_rooms.gd`. Then the practice hall (and the storage and the base, same `BaseRoomArt` wall): ~17,000 brick rects → one tile (`PatternTexture`, shared with the Soundcheck walls); 19,367 → 1,040 drawn items, 17.5 → 10.8 ms a frame.

### Code and tests

- ~46.8k lines of GDScript in `scripts/` + `tests/` (239 scripts in `scripts/`), 8 shaders.
- 19 headless test scripts (`tests/`): baseline movement, movement feel, band, level, critical path, abilities, items, world, controls, base, basecamp, soundcheck, the International, story, touch pad, sync signal, signal rewire, radio, frequency gun. Most count their checks (`EXPECTED_CHECKS`) so a crash can't pass.
- Static check: all 238 `res://` references in scripts, scenes and resources point at files that exist.
- `EXPECTED_CHECKS` per test (17 of the 19 declare it; touch pad and critical path do not): abilities 52, base 9, controls 39, world 132, soundcheck 42, story 79, sync signal 128.
- The Web export works headless and boots in Chromium without console errors.

### Deployment

- Live build last deployed **2026-10-27 03:44 UTC** ("Update the browser build with the studio row").
- Since then on `main`: canal terrace, centre quay, streets/quay/bridges, backyard trees, loading screen, instrument clips → **the live build is ~10 commits behind**. Fixed once Phase A reaches `main`: the web workflow republishes on every push.

---

## 5. Problems and issues

### High: gets in the way now
1. ✅ _fixed in Phase A_ — **No CI.** 12 good test suites, but nothing runs them on push or PR. With ~20 PRs merged in two days (mostly art), a gameplay regression would go unnoticed.
2. ✅ _fixed in Phase A_ — **Manual, stale web deploy.** The export goes to a folder outside the repo and gets pushed to `gh-pages` by hand; the live link is behind `main`.
3. **M11 never happened.** The whole point of v1 (does it play right?) is unmeasured: no timings, no death counts, no outside players. Recent work is almost all world-map art polish.
4. **Scope drift into the map.** The map grew from ~6 screens (3,840 px) to 18–20k px with traffic, airport, day/night and radio — items the plan put *after* v1. Meanwhile there is exactly one real level.

### Medium: repo hygiene (costs every clone and every agent)
5. ✅ _removed in Phase A (still in history)_ — **~17 MB of binaries that don't belong in git**: `docs/art/v3_ingame/branch.bundle` (8.2 MB), `mac.bundle` (3.1 MB), `lostcats.bundle` (3.1 MB), `TheLostCats -gamedev-v1.1.zip` (1.9 MB, an export output), `docs/art/v3_ingame/v3res.tgz` (1 MB). Git bundles inside the repo duplicate history. Pack is 37 MB.
6. **Stand-in assets**: `assets/sprites/characters/_temp/` (old Germ/Nikki/Geoff sheets) are no longer used by the game, but `tools/make_bike_riders.py` still reads them, so they stay. The `public/assets/amwoods/` knight is still the stand-in for NPCs (bouncer); Geordy has his own sheet (2026-12-10).
7. **Machine-specific files committed**: ✅ `.claude/launch.json` removed (stale `/private/tmp/...` paths). `.vscode/settings.json` (`/Users/jaya/...`) kept so the owner's editor setup isn't deleted on pull.
8. **Generator scripts and one-off edits pile up in `tools/`** (`style_mock*.gd`, `scene_edits/2026_10_*`, the retired `build_world_map.gd`). Fine as history, but they should be marked or moved to `tools/archive/`.
9. ✅ _removed 2026-12-14_ — **Leftover `[dotnet]` section** in `project.godot` (review §5 said to drop it).
10. ✅ _generated by the web workflow; `"dev"` in the repo_ — **Build stamp is hand-edited**: `scripts/ui/title_screen.gd:19` `const BUILT := "28/10  00:17"`, changed in nearly every commit message. Should be generated at export time.

### Medium: docs out of date
11. ✅ `v1-plan.md` M10 is unticked although built; the "Running the tests" block only lists macOS paths and 9 of the 12 tests.
12. ✅ `editing-the-world.md` §8 said `zoom_walk` 3.0 / van 1.7–1.3; the config has 1.5 / 1.33–1.1 (`art-style.md` §13 is right).
13. ✅ `art-style.md` §8 says band sheets go in `public/assets/band/<id>/`; they actually live in `assets/sprites/characters/<instrument>_<name>/`.
14. ✅ (README) `README.md` is 7 lines: no description, controls, run/test commands or links to the docs. The GDD itself (Notion export) isn't in the repo.
15. ✅ `.summer/AGENTS.md` repeats the Linux section twice.

### Low / later
16. **No save system**: "remembered" (van position, packages, quest) only lives in memory; a reload starts over. Fine for a slice, needed before more levels.
17. **Placeholder in-level SFX/music** (generated chiptunes, ~1.6 MB of WAV); the map radio is recorded now (226 Ogg pieces, 53 MB in `audio/stations/`, four live stations), so only the levels' SFX and music are still placeholders.
18. **Open design questions**: road trip as semi-cutscene or driven; junctions; police at night; Nikki's cable bridge and Joep's traps (cut from v1); five-character switching fatigue (review §3.3).
19. **Real-people risk** (review §6): agree with the band on likenesses and the drinking/joint jokes before any public release; age rating for stores.
20. **The later Static levels** are no longer missing: the Static map now runs east of the tower to 28,800 px (ten zones plus the basecamp, Chapter D; [`plan-lost-cats-basecamp.md`](plan-lost-cats-basecamp.md)), and after Sync Signal the band is back on the city map. Two wiring minigames exist side by side: `HackPuzzle` (the storage keypad, the city) and `SignalRewireMinigame` (the Static); merge them if a third use comes up.

---

## 6. Plan: next steps

### Phase A — Stabilise ✅ (2026-10-28)
1. ✅ **CI**: `.github/workflows/tests.yml` runs `tools/run_tests.sh` on push to `main`, on pull requests and on manual dispatch (not on every branch push; Godot 4.7.2 via `tools/install_godot.sh`, cached).
2. ✅ **Deploy**: `.github/workflows/web.yml` on `main`: tests → stamp `const BUILT` with the commit time → Web export → commit to `gh-pages`. Pages keeps serving that branch, so no Pages setting changes.
3. ✅ **Repo clean-up**: bundles, export zip and `v3res.tgz` removed; `.gitignore` covers `/build/`, `/*.zip`, `*.bundle`; `[dotnet]` section removed (2026-12-14); stale `.claude/launch.json` removed. History rewrite to shrink the pack: optional, not done.
4. ✅ **Docs**: M10 ticked, stale numbers/paths fixed, `CLAUDE.md` + README, merged `AGENTS.md`.
5. ✅ **Agent setup**: cloud SessionStart hook installs Godot; skills for all phases exposed in `.claude/skills/` (+3 project skills).
6. ✅ **Hook registered**: the SessionStart hook and allow rules are in `.claude/settings.json`. ⏳ **Owner to do**: merge this work into `main`, and check the first Web build run.

### Phase B — Finish v1 = M11 (1–2 weeks)
5. Freeze new map art for now. Play the slice end to end: title → map → Geordy → storage (A) → International (B) → Café De Kat / Soundcheck (C) → Static film → Static map → Sync Signal (D) → back on the map ("Tour day 1 complete!"); the basecamp (D2) is level-selection only.
6. Measure against the targets: map leg 1–3 min, level 8–15 min, rooms 1.5–3 min, deaths R1 0–1 / R2–3 1–3 / R4+finale 2–5; each ability needed at least once.
7. Tune only in `.tres` files. Do the open hands-on feel checks from M3/M4.
8. 2–3 outside players via the web link (phones too: touch pad). Write `docs/v1-playtest-notes.md`.

### Phase C — v1.x / v2 (after the playtest)
9. Save system (`save-systems` skill): quest flags, coins, van/bike positions, packages, base level, clock.
10. Second level, to check the gating matrix holds up beyond one venue; decide on Nikki's cable bridge / Joep's traps.
11. Real NPC sprites (bouncer, the soundcheck crew and enemies; Geordy done), real music (dub map / ska-punk levels), OGG audio.
12. The road trip to the Ruhrpott (art-style §10), then police at night, economy, upgrades — one at a time, as in the GDD review.

### Skills / tools per phase
| Phase | Skills | Tools / connections |
|---|---|---|
| A | `lostcats-tests`, `lostcats-web-deploy`, `godot-gdscript-headless-testing`, `godot-export` | GitHub Actions, GitHub Pages, Godot 4.7.2 Linux build |
| B | `lostcats-playtest`, `level-design`, `puzzle`, `physics-tuning`, `camera-systems`, `platformer`, `game-feel`, `screenshot-testing`, `performance-optimization` | Web build on phones, `tools/map_capture.gd` / `world_shots.gd` |
| C | `save-systems`, `dialogue-systems`, `audio-design`, `godot-audio`, `create-game-assets`, `godot-animation`, `godot-shaders`, `game-ui-ux`, `itch-publish` | SpriteCook MCP, Summer MCP |
