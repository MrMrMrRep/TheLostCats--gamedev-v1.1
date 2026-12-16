# Editing the world map

The world map is now a normal scene: `scenes/world/world_map.tscn`. What you
see in Summer is what the game uses. Move things, copy them, delete them,
press Play.

**Rule of thumb:** you place things and tune numbers; code does the drawing
and the behaviour.

> **Can't see the scene tree, the Inspector or the 2D view?** Turn on
> **developer view** in Summer first.

> The old generator `tools/build_world_map.gd` is **retired**. Don't run it:
> it would wipe out all your edits. It refuses to run anyway.

---

## 1. The scene, top to bottom

The top folders are **depth layers**. Things lower in the list are drawn
**in front of** things higher up. Inside most layers there is a folder per
**district**, west to east:

`WestRoad · Viaduct · Hotels · ParkTheater · OldTown · CanalBelt · Flats · Industry · Storage · Airport`

| Folder | What's in it |
|---|---|
| Sky | The sky and clouds (code only, fills the screen in the game) |
| Background | Far scenery that moves slower than the street: skyline, polder, turbines, windmills |
| Bridges | Retired empty folder: the side openings were removed (2026-12-10) |
| Buildings | Canal houses (CityBlock), hotels, church, market, flats, mall, storage, airport… |
| Road | The motorway ramp (Highway), the street you walk on (Street) and its invisible floor |
| StreetLife | Lamps, benches, bins, bikes along the street, in stretches |
| PeopleBack / TrafficBack | Walkers and cars **behind** the band (code; see Zones) |
| Signs | Speed signs, the fork, the overhead motorway signs (gantries) |
| RoadBlockWest/East | The ends of the map (the van stops here) |
| Places | Things you use: doors, the storage gate, Geordy, Start, bikes, van, P spots, packages |
| Band | The band |
| PeopleFront / TrafficFront | Walkers and cars **in front of** the band |
| Water | Ditch, canal, ditch: the water strips (resize them like boxes) |
| Houseboats | One node per boat |
| Birds, WaterLife… | Birds (code), ducks and boats on the water |
| FrontGround | The viaduct and grass bank in front of the road |
| Canopies | The big tree clumps that hide the joins between districts |
| Foreground | Things very close to the camera (round hotel, big trees), moving faster than the street |
| MapHud, DialogueBox, DevHint | Screen texts |
| Zones | The district stretches (see 4) |
| Markers | The rule lines (see 3) |

To move a piece to another depth, drag it into another layer folder in the
Scene panel. To move it to another district, you only drag it in the view.
The district folders are just for keeping things tidy.

## 2. Moving, copying, adding

- **Move:** drag it in the 2D view. Only left/right matters for most things;
  the street line is at y = 288.
- **Copy:** select it and press Ctrl+D (Cmd+D on Mac), then drag the copy.
  Copies look the same. Change `seed_value` in the Inspector to get a
  different-looking one (other windows, colours, shops).
- **Delete:** select it and press Delete.
- **Add something new:** copy something that's already there. That's easiest.

Useful settings in the Inspector:

| Piece | Settings |
|---|---|
| Canal houses (CityBlock) | `houses` (how many), `style` (canal / old town / ring), `shop_rate`, `shop_signs`, `sign_text`, `seed_value` |
| Kit row (CityBlock with `kit` on, 6400–18706) | `district` (hotels, park, oldtown, wallen, canal, flats, industry: which houses), `seed_value` (another mix). It fills from where it stands to the next row or landmark by itself, the houses shoulder to shoulder |
| Kit opening (SideOpening, under Bridges) | Not used since 2026-12-10: the rows have no openings (the script stays for the record). `kind` (canal, street, steeg), `district` (its view), `seed_value` |
| Parked cars (Zone `parked_cars`) | Never on a P spot, in front of a map door or an NPC (`Traffic._keep_clear()`); the storage's zone has none, so only the band's van stands there |
| Kit landmark (KitLandmark) | `piece` (lm_theatre, lm_mall, lm_band_storage…, or a gap seen straight on: the steegjes `gap_alley`, `gap_bell`, `gap_hofje`, `gap_warehouse`, the pocket park `gap_park` and the lane `gap_lane`, where a block starts, with that block moved to its right edge; see city-layout §18–§21), `sign_text` on its board, `repeat`, `on_pavement` (off by the motorway) |
| Quay steps (QuaySteps) | `steps`, `run` (tread depth), `landing` (art px); y 288, before `QuayTrees` and `Water`, where no houseboat is moored; the elms keep off them (city-layout §19) |
| Big buildings (WorldBuilding) | `kind` (mall, church, hotel, flats, airport…), `sign_text`, `seed_value` |
| Bridge | `width`, `kind`, `landmark` (the Pontsteiger view); the side-street kind is retired (2026-12-10) |
| Canopy (tree clump) | `width`, `seed_value` |
| StreetLife stretch | `kind` (district style), `length`, `keep_clear` (gaps for doors) |
| Viaduct / grass bank | `kind`, `length`, `top` |
| Gantry | `signs` ("Place\|Road" per panel) |
| Water strip | Drag its edges like a box; the canal's `street_gap` 44 and `quay_rows` 13 make it mirror the quay wall, then the houses' feet (city-layout §19) |
| Door | `target_scene`, `closed_text`, `sign_text`, `width` |
| P spot (ParkingSpot) | `width` (the van can only stop inside it) |
| Package | `coins` |

**Don't rename these** (code looks for them by name): `Start`, the markers,
`Band`, `MapHud`, `DialogueBox`, `Birds`, `Places`. Copy the van or the bikes
only if you also give the copy its own `save_id` (that's where the game
remembers where it was parked).

## 3. Markers: the rule lines

The coloured vertical lines with a flag (only visible in the editor). Drag
them left/right.

| Marker | What it does |
|---|---|
| **FootLimit** | West of this line is motorway: no walking, no cycling. The band stops here and says so. |
| **ScenicFrom** | West of this line the van's view slowly zooms far out: the road trip. |
| **RoadTransition** | The city street begins here. West of it the street looks like a motorway, cars drive motorway-style and the van keeps to its lane. *Moves the street look with it.* |
| **SpeedLimitStart / SpeedLimitEnd** | Between these the van can't go faster than the city speed (see vehicle config). |
| **TownWest / TownEast** | The town: no birds here, and the background shows the skyline instead of polder. *Moves the background with it.* |
| **CanalStart** | Where the canal water begins. *Moves the canal's left edge with it.* |

The signs that go with them (`Sign50`, `Sign100`) and the tree clumps that
hide the joins (`Canopies`) are normal pieces: move them along by hand.

## 4. Zones: what goes on in each district

The coloured bands just under the street (only visible in the editor), one per
district. Click one to see its settings:

- `length`: how long it is (the orange line is its east end)
- `people_per_screen`: how many walkers you see at once (0 = nobody)
- `bikes_only`: no cars here, only bikes (old town, canal belt)
- `parked_cars`: cars parked along the street

Drag a zone or change its length to move where a district starts or ends.
Zones may touch but shouldn't overlap. Changes show when you press Play.

## 5. People you can talk to (NPCs)

Geordy is in `Places/Storage`. To add someone: copy Geordy, drag the copy,
and in the Inspector:

- turn **off** `tour_quest` (only Geordy gives the tour quest)
- `speaker`: their name in the dialogue box
- `talk_lines`: what they say, one box per line
- `tint`, `sprite_frames`, `face_left`: how they look

## 6. Background layers (parallax)

Background and Foreground move at a different speed than the street. In the
editor they shift along when you scroll, just like in the game. **What you
see in the middle of your screen is what the game shows when the band stands
there.** So: scroll to the spot, then drag the background piece to where it
should be. (Turn off `editor_preview` on the layer if you want it to stand
still.)

Along the canal belt the old skyline and back street step aside (`skip` on
their `Scenery`) for three canal-kit layers: `CanalSkyline`, `CanalBackRow`
and `CanalYards`. Each has one `Backdrop` child: `span` (world x range),
`base` (world y of the strip's foot: lower = less of it above the roofs) and
`seed_value`. See `docs/city-layout.md` §8.

Single pieces at a chosen spot are `BackdropPieces` nodes
(`scripts/world/backdrop_pieces.gd`, city-layout §21): `CanalLandmarks/Landmarks`
(the church tower, the station, the museum, the gate tower, the high-rise
over the roofs) and `PolderFar/Factories` (the smoking factories in the
fields by the east motorway). `pieces` (art in
`assets/sprites/world/scenery/`), `xs` (world x where each stands as the
camera passes), `lifts` (per piece, world px higher than `base`), `base`
(world y of their feet), `texel` (world px per art px: 0.5 is further off),
`day_tint`, `wind` (where the smoke drifts).

## 7. Code-only things

Made by code every frame, so you can't place them one by one:

- **Sky and clouds:** always fill the screen.
- **Walkers and traffic:** where and how many comes from the Zones and the
  traffic/people config files.
- **Birds:** fly over outside town (TownWest/TownEast); herons and gulls also
  stand on the canal water and fly off when the band comes near (the
  constants at the top of `scripts/world/birds.gd`).
- **Water reflection:** the water strips reflect what's above them.
- **The row behind each kit row:** another mix of the same district, darker,
  peeking over the lower houses (`seed_value` changes it too).
- **Terraces, kiosks, vending machines, carts, ads, light strings
  (CityLife):** placed along the kit rows by district and by how close they
  are to the red light district; they keep clear of doors and NPCs, so
  moving a WorldDoor or an NPC moves them out of the way. Numbers: the
  constants at the top of `scripts/world/city_life.gd`.
- **Floating plants (WaterPlants):** lily pads, duckweed, drifting leaves on
  the canal and reeds along the ditches, seeded along the water strips; set
  `seed_value` or `spacing` on the `WorldWaterPlants` node to change them.
- **Street cats (Cats, CatsFront):** sit, wash, nap and walk along the town's
  pavement, watching the band and slinking off when it comes close
  (`scripts/world/cats.gd`; the constants at its top).

---

## 8. Tuning numbers (config files)

All in `resources/config/`. Double-click a file, change numbers in the
Inspector, press **Ctrl+S (Cmd+S)**. While the game runs from Summer it picks
up the change within a second; otherwise press Play again.

Speeds are in **pixels per second** (the band walks 85; a canal house is about
60 px wide). Zoom: higher = closer (3 = very close, 1 = normal, 0.5 = far).

### vehicle_config.tres: bikes and van
| Value | Now | Meaning |
|---|---|---|
| bikes_top_speed | 150 | Bikes at full speed |
| van_top_speed | 295 | Van on the open road |
| city_speed | 190 | Van's limit between the SpeedLimit markers |
| *_pull | 420 / 240 | How hard it speeds up from standstill |
| *_brake | 520 | How hard it brakes when you steer the other way |
| *_rolling, *_drag | 60, 0.3 / 34, 0.12 | How quickly it rolls to a stop when you let go |
| skid_from | 60 | Braking faster than this: the van skids (smoke, marks) |
| pitch_* | | How much the van body tilts and bounces |
| van_lane | Left | The motorway lane the van keeps to (Left: next to the median); it takes the other one to overtake |
| overtake_look, overtake_clear | 90, 60 | How far ahead it looks for something slower in its lane; how far behind the other lane must be free |
| lane_change | 14 | px/s: how gently it changes lane (and crosses over when it turns around) |

Where the lanes are (motorway 2 each way, the city's edges 1 each way, the
centre 1) is code, not a config: `scripts/world/road_lanes.gd` (`RoadLanes`),
with the tapers where their number changes (x 5600-6000, 7702-7822,
16436-16556, 18706-19100). Traffic, the van and the road's markings all
follow it.

### radio_config.tres: the van radio
| Value | Now | Meaning |
|---|---|---|
| volume_db | -7 | In the van |
| outside_db, muffle_hz | -5, 1400 | Out of the van: this much quieter, and muffled (low-pass) |
| near_px / hear_px | 40 / 300 | Out of the van: as loud as it gets within near_px of the van, silent (and stopped) past hear_px |
| duck_music | 0.75 | The map's music turns down this much while you're next to the playing van |
| static_seconds | 0.35 | The crackle between two stations |
| fetch_ahead | 12 s | When the next 60 s piece is fetched |
| fallback_url | the Pages build's `stations/` | Where exported builds (not the web one, not the editor) get the pieces |

The stations themselves: `tools/make_radio_stations.py` (dial order, names,
which broadcasts) makes `audio/stations/` and `resources/radio/stations.json`.

### basecamp_config.tres: Chapter D's camp (the Static map, east of the tower)
| Value | Now | Meaning |
|---|---|---|
| day / dusk / night / dawn_seconds | 150 / 20 / 80 / 6 | One day at the camp |
| day_tint, dusk_tint, night_tint | white, pink, blue | The light over the map (a CanvasModulate) |
| desk_hp, desk_regen, desk_radius | 80/140/220/350, 1/2/3.5/5.5, 150/300/330/360 | The Satellite Desk's shield per tier (0 broken .. 3 Master Relay): HP, HP/s, px each side |
| desk_cost, desk_names | 40 scrap; 80 + 25 wire; 120 + 40 + 8 tubes | Upgrading the Desk |
| building_hp | 120 | Every building's HP in a breach |
| antenna_hp, antenna_radius, antenna_cost, antenna_needs_desk | +40/90/160, +15/30/50%, ... , 0/2/2 | Antenna Masts per tier |
| cot_cost, bench_cost, bench_bonus | 25; 30 / 65 + 15; +25% / +50% | Signal Cot; Scavenger Bench (more scrap from piles) |
| lance_cost, lance_needs_desk, lance_every, lance_range, lance_damage, lance_stun | ..., 3, 1.2 / 0.7 s, 220 / 320 px, 1, 0.5 s | Signal Lance turrets |
| van_bay_cost, van_bay_shield, fragment_shield, sally_regen | 50 + 10, +30, +25, +1.5/s | The van bay, a Clear Signal Fragment, Sally on air |
| camp_hp_regen | 0.25 HP/s | Joep inside the shield by day |
| mite / hunter / brute | hp, speed, shield_dps, building_dps, contact, drops | The night raiders |
| waves, wave_growth, spawn_gap | 3 nights, +25%, 0.9 s | Who comes when (s into the night, kind, side, count); later nights repeat the last, bigger |
| scavenge_time, pile_stock, pile_yield, start_res | 0.8 s, 4, ..., 10 scrap | Digging in a pile, hauls per day, what one gives, what's at the camp on day 1 |
| quiet_night_cut | 4 s | Every raider down: dawn this soon |
| knockout_scrap_loss, night_lost_scrap_loss | 25%, 30% | Losing |

Where things stand (the Desk, plots, piles, rifts, Sally) is in the scene
(`scenes/world/static_map.tscn`, `Rooms/Road/Camp`). The map's zones are
`scripts/basecamp/static_strip.gd` (`zones()`): ten of them from x 0 to
28,800, each `[name, x0, x1, ground, layers]`. The ground is one of
`assets/static/map/ground_*.png` (made by `python3 -I tools/static_art.py
ground` from SpriteCook's road, cracked earth and stones); a layer's copies
are placed at a fixed spot or scattered (`scatter`: min gap, max gap, seed).
To move a zone's border, change its x0 and the zone before it's x1 together.
The water's line is `StaticSceneryPresets.MAP_WATER` (238: right under the
ground's front edge).

### map_camera_config.tres: the world map camera
| Value | Now | Meaning |
|---|---|---|
| zoom_walk / zoom_walk_moving | 1.5 / 1.333 | Standing / walking at full pace |
| zoom_bike_slow / zoom_bike | 1.4 / 1.2 | On the bikes, slow / fast |
| zoom_van_slow / zoom_van | 1.333 / 1.1 | Van parked / at speed |
| zoom_road | 0.5 | The road trip (west of ScenicFrom) |
| zoom_out_time / zoom_in_time | 1.4 / 2.2 s | How long one zoom glide takes (it eases in and out every drawn frame; no slow creeping tail) |
| scenic_time, idle_zoom_time | 9 / 6 s | The road trip opening up; the idle wander out |
| tempo_settle | 2.5 | Seconds before the zoom calms down after slowing |
| idle_after, zoom_idle, drift_* | 15 s, 1.1 | Standing still a while: the camera slowly wanders out and sways |
| focus_cap, fit_margin, focus_lead | 170, 80, 34 | How the shot frames the group |
| walk_look_ahead / drive_look_ahead | 80 / 160 | How far the view leads ahead |
| water_share, water_min, water_max | 0.13, 22, 160 | How much canal shows under the street |

### band_map_config.tres: the band walking on the map
| Value | Now | Meaning |
|---|---|---|
| walk_speed | 85 | Walking speed on the map |
| walk_gap | 26 | Distance between members |
| catch_up, jog_factor | 90, 1.9 | When someone is this far behind they jog, at this speed |
| sprint_factor | 2 | Holding left Shift on the map: everyone moves this many times faster |
| pause_every, pause_length | 5–12 s, 0.4–1.3 s | Little stops (a look around, a sip) |
| jam_after | 60 s | Standing still this long: they line up and play together |
| jam_spacing, jam_order | 26, Nikki Joep Germ Geoff Jay | The line-up, left to right |
| ride_gap | 30 | On the bikes: distance between riders (a loose group, like walking) |
| ride_sway, ride_catch_up, ride_sprint, ride_follow | 10, 120, 1.2, 1.4 | How loosely they ride, when they pedal hard to catch up, how firmly they keep their spot |

### traffic_config.tres: cars and bikes on the road
How many vehicles per screen (motorway / town), speeds per kind of vehicle,
how much slower they drive in town, the mix of bikes, buses, vans and trucks,
and how full the parking lanes are. Every vehicle keeps to a lane
(`RoadLanes`) and to its distance from the one ahead (the band's van too);
in the one-lane centre cars only go east (westbound ones turn off before it).

**Draw order on the map** (`z_index`): the band and the pavement 0, traffic
behind the van 1, the van 2, traffic in front of it 3, and what stands in
front of the road 4 (QuayTrees, FrontGround, Canopies, Foreground). Put
anything new that stands in front of the road under one of those four.

### canal_config.tres: boats and birds on the canal
`houseboat_size`, `boat_size`, `bird_size` (1 = about real height next to
the band: a houseboat roof reaches the street, a tour boat is ~160 px long,
lengths are kept short so they don't block the view), `houseboat_drop` (how
far out from the quay wall the moored boats float), `lane_depth` (world px
below the waterline of the farthest and nearest sailing lane) and
`depth_scale` (size in those lanes: nearer is bigger). Boats that sail by
draw over the houseboats, the far lanes first.

### people_config.tres: walkers
`busy_scale` (more or fewer people everywhere), walking speeds, share of
kids, how often someone stops to look in a window.

### Jumping, running in levels: `resources/profiles/<member>.tres`
One file per band member (geoff, germ, jay, joep, nikki), grouped in the
Inspector: **Run** (speed, how fast they start and stop), **Jump** (height,
time to the top, fall speed), **Forgiveness** (coyote time, jump buffer,
corner help). These are for the levels; on the map everyone walks at
`walk_speed`.

### day_config.tres: day and night
The clock starts at **08:00** and runs only on the world map. It shows
top right under the coins. A full day now takes 15 real minutes.

| Value | Now | Meaning |
|---|---|---|
| start_hour | 8 | Clock time when a new game starts |
| clock_runs | on | Off: time stands still (handy while building) |
| night_minutes | 3 | Real minutes from 22:00 to 05:00 |
| dawn_minutes | 1 | 05:00 to 07:00 |
| morning_minutes | 4 | 07:00 to 12:00 |
| afternoon_minutes | 4 | 12:00 to 17:00 |
| evening_minutes | 2 | 17:00 to 20:00 (golden hour) |
| dusk_minutes | 1 | 20:00 to 22:00 |
| *_starts | | When each part begins (clock hour), if you want to shift them |
| lights_on_from / lights_full_at | 19 / 21 | Street lights and windows come on one by one |
| lights_dim_from / lights_off_at | 5.5 / 7 | ...and go off again in the morning |
| night_windows | 0.55 | How many windows are lit deep in the night |
| bedtime_from / bedtime_until | 0 / 3 | After midnight the homes' windows go dark one by one... |
| night_owls | 0.15 | ...until only this share of them is still lit (shops, neon and the red windows stay on) |
| early_risers_from / early_risers | 5 / 0.45 | Towards morning the first early risers switch a light on again |
| world_tint, sky_top/mid/low | | The colours over the day (click a gradient to edit: left = midnight, middle = noon) |

Click (or tap) the clock: a little panel opens with **-1 h** and **+1 h**
to turn time back or on; click the clock again to close it. Or press **N**
to jump an hour ahead (Shift+N back). Turn off `time_buttons` to make the
clock just a clock; `sleep_fade` sets how slowly the screen fades when the
band sleeps.

**Lights you can place:**
- `WorldLight`: a glow that comes on at night, with an optional pool of
  light on the street. Put one on a lantern, a sign or a doorway.
  Settings: `radius`, `color`, `pool`, `comes_on` (0 = first at dusk, higher
  = later in the night).
- `WorldLampRow`: a row of motorway lamp posts. Two are already in
  `Signs` (MotorwayLampsWest, MotorwayLampsEast). Settings: `length`,
  `spacing`, `height`.

House windows, street lamps, cars and the van light up by themselves.

### Stamina: `resources/config/stamina_config.tres`
Per member (pool, regen) and per skill: run, Jay's lift, The Germ's rage
punch, and each instrument skill, plus their shared cooldown. What the skills
do: [`skills.md`](skills.md).

---

## 9. The base (the studio)

`scenes/levels/base.tscn`: one room, the studio, entered through the studio
door on the map (`Places/CanalBelt/StudioDoor`, targeting this scene). The
whole band hangs out here.

- **Party board** ("TOUR", on the wall): E opens *Who goes out?*. Press 1–5
  or click to choose who comes along, then E. Only the chosen members show up
  on the world map and go into levels from there. On the map, **Tab / Q /
  1–5** switch who you control (on foot).
- **Furniture** (`BaseProp`): couch, fridge, beer crate, rug, lamp, posters,
  drums, amps with guitar and bass, keys, mic. Pick the `kind`, drag it,
  copy it.
- **Upgrades:** each piece has `min_base_level`. It only shows once the base
  is at that level (`Game.base_level`, 1 for now). Example: `PosterTour` is
  level 2. Later, upgrades can raise the base level.

## 10. Music, sounds and game feel

- **Music:** calm on the map, in the base and on the title screen
  (`audio/music/map_calm.wav`), tense in levels (`level_tense.wav`). Both
  loop.
- **Sounds** in `audio/sfx/`: jump, land, hit, death, pickup, coin, door,
  switch, bass, hack, lever, break, pound, punch, squeak, talk, sleep.
- These are simple placeholder chiptunes made by `tools/make_audio.py`. To
  use your own, put a `.wav` (or `.ogg`) with the **same name** in the same
  folder.
- **Game feel:** a puff of dust when you jump or land (bigger on hard
  landings), a quick squash and stretch, a short freeze when you get hit or
  hit a rat, and screen shake on the Germ's ground pound, breaking things and
  getting hurt.
