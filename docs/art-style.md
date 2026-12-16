# Art Style — World Map ("Amsterdam canal, Kingdom Eighties feel")

**Status: palette and zoom approved; first pass built into the world map (2026-10-19): sky + clouds, skyline, back street, polder layers, canal houses, 3 bridges, live canal reflection, birds, zoom zones, band van. Not built yet: the road trip between cities, day/night, foreground reeds, van radio.** Mocks: `docs/art/style_mock_city_2x.png`, `docs/art/style_mock_polder_2x.png` (rendered by `tools/style_mock.gd`, the same palette and layer stack as below).

## 1. In one line
Crisp pixel art at a native 1× grid, an Amsterdam canal front seen **from across the water**: a saturated blue sky with big clouds, narrow gabled houses in **slate blue + Dutch orange + warm brick**, cream trims, and a **canal in the foreground that mirrors the street**.

## 2. What we take from the references
| Reference | We take |
|---|---|
| "Love this one" (blue/orange) | The palette backbone: slate/steel blues against Dutch orange, navy instead of black, cream/white trims, boats, a patterned quay |
| Pixel canal houses | Dithered sky gradient, 1-px cornices and window frames, step/bell/neck gables, roof tiles |
| Flat vector row | Facade variety: warehouse doors, arched windows, stone plinths, a pier |
| Pastel silhouette row | Shop awnings, arched ground floors, no two neighbours the same colour |
| Live wallpaper | The layer order: skyline → houses → trees/lamps → street (bikes, cars) → railing → quay → water. Day/evening/night later |
| Canal (Kingdom Eighties) | Water fills the bottom ~35% of the screen with a full mirror reflection, per-row jitter and light streaks; reeds on banks; puffy clouds |

## 3. Palette (32 colours; hex)
| Group | Colours |
|---|---|
| Sky | `#7fb0ea` top · `#a9cbf2` mid · `#d4e5f8` horizon · sun `#fff1b8` |
| Clouds | `#f6f9fe` light · `#d3e0f3` shade · `#b4c8e6` underside |
| Haze (far skyline) | `#9db6d8` · `#86a2c9` |
| Facades (mix, no neighbours alike) | slate blue `#5b7fa6` · light blue `#8fb0d2` · deep blue `#41587a` · **Dutch orange `#e07a2e`** · light orange `#f2a65a` · salmon brick `#d08a72` · terracotta `#b8604a` · dark brick `#4e2c26` · plum brown `#5c4149` · ochre `#c9a15a` |
| Details | trim `#f2e8da` · white `#fbf8f2` · glass `#1e2433` · lit window `#f4cf78` · door/navy `#232c42` · roof tiles `#3b2522` |
| Street & quay | cobble `#8a8292` / `#6c6476` · curb `#b9b1bb` · quay stone `#6f6a72` / `#524e58` · iron `#2a2830` |
| Water | canal `#2b5779` · deep `#1f4060` · highlight `#9cc4e4` · ditch `#3f7396` |
| Greens | leaves `#3f6b34` `#5d8c3e` `#86b44f` · grass `#6ea142` `#8dbc52` `#a9cf63` · far fields `#9cc06a` |
| Rural | barn `#a8432f` / `#6b3a2a` · mill wood `#5a4636` · sails `#efe6d2` · turbines `#e9eef2` · road `#4a4a52` |

Rules: **no pure black** (the darkest colour is navy/glass); **light from the top-left** (the right edge of each facade is 1 shade darker); orange is an accent (about 1 in 4 houses, awnings, boats), not the majority.

## 3b. The Static's palette and art (an exception, 2026-12-11)

"Static Between Stations" (chapter D, [`level-sync-signal.md`](level-sync-signal.md)) is a world between radio stations with its own palette, taken from the reference paintings "Static overworld map 1/2" (petrol-teal night, coral and pink rock, a sick-green moon, signal red) and kept in `scripts/fx/static_palette.gd` (`StaticPalette`):

| Role | Colours |
|---|---|
| Night, darkest first (no pure black) | void `#141516` · night `#1b1d1d` · indigo `#1f3132` · fog `#2a4b49` · fog light `#466a6b` |
| Teal / cyan (sea, ridges, the clear signal) | `#7fe0cf` · `#2a6471` · `#223338` |
| Coral and pink rock | coral `#d35856` · pink `#cb4a63` · magenta `#df5f79` / `#7c3346` · plum `#96466d` · salmon `#e69a95` |
| Moon and "clear" green | moon `#529867` · `#86c48a` · `#408155` |
| Warm (the sunset rooms, the van) | dusk `#e5401f` · ember `#f4842e` · warm `#f4ac4c` · red `#ef3a1c` · blood `#4a0d0a` · rust `#87433a` / `#352121` |
| Light | paper `#dbcfcb` · hot `#f2e9e2` · scan `#8ca6a5` |

**The art is painted, not drawn in code.** Every picture of the Static was generated with SpriteCook (HD, from the reference paintings and the band line-up as style guides; the asset ids are in `assets/static/spritecook-assets.json`) and composed by `tools/static_art.py` (crop, seam-dither, resize) into `assets/static/map/` (the overworld's layers), `assets/static/level/` (Sync Signal's skies, props and ground tile) and `assets/static/film/` (the comic film's panels). The raw picks are in `assets/static/src/` (Godot ignores it). The code lays them out: `StaticScenery` (`scripts/fx/static_scenery.gd`, presets in `static_scenery_presets.gd`) draws parallax layers with bobbing rocks, a blinking eye, drifting parts and blinking aerial lights; the sea is `StaticWater`. These pictures aren't held to the 32 colours and `tools/check_palette.py` doesn't cover them; the rules that hold: no pure black, light from the top-left, the band stays the brightest, most saturated thing on screen.

The film is HD comic art (linear filtering) with a grade pass (`shaders/comic_grade.gdshader`): the city's warm colours first, then from 43 s to 56 s it snaps the page to the Static's colours, with grain and a vignette. The Signal Rewire minigame keeps its CRT pass (`shaders/crt_signal.gdshader`).

## 4. Screen layout (world map, 640×360 view at 1×)
- Sky: y 0–206 (the houses take the lower part)
- **Street (the band's feet): y 206**, 14 px cobbles + curb
- Quay wall with railing and bollards: y 220–228
- **Canal: y 228–360** (about 35% of the screen), reflecting everything above it

This replaces today's layout (street at y 288 with a thin canal strip).

## 5. Layer stack (back → front) and parallax
| # | Layer | Parallax | Notes |
|---|---|---|---|
| 0 | Sky gradient + dither | 0 | Static; later day/evening/night palettes |
| 1 | Sun | 0.02 | |
| 2 | Far clouds | 0.05 + slow drift | |
| 3 | Near clouds | 0.12 + drift | |
| 4 | Skyline silhouette (rooftops, church towers, cranes) | 0.2 | Hazy blue |
| 5 | Back street (smaller muted houses + trees) | 0.45 | Shows through **gaps** in the front row |
| 6 | Trees, lamps | 0.8 | |
| 7 | **Play layer**: canal houses, doors (studio, venue), street, bikes, NPCs, band | 1.0 | **Bridges** (3 in Amsterdam, 96 px each): the house row opens, you look down a side canal (houses on both banks shrinking to a vanishing point), iron railing on the deck, stone arch in the quay wall |
| 8 | Quay wall, railing, bollards, moored boats | 1.0 | |
| 9 | **Canal water**: live reflection of the play layer (screen-reading shader: mirror + rolling ripples + drifting glints + light streaks). Drawn after the road (z 4), so the van, the traffic and the quay trees are mirrored too; like a photo of a canal: the quay wall's face first, then straight on to the band, the cars and the houses' feet (the road and the pavement are flat and never show in a mirror at water level), then the houses, the sky (2026-12-10, 2026-12-11) | 1.0 | Priority item |
| 10 | Foreground (reeds, a boat bow, a lamppost) | 1.3, darker | Sparse, never blocks the band |

**Life on the water (2026-12-14)**: `WorldWaterPlants` (`scripts/world/water_plants.gd`) floats lily pads with the odd flower, mats of duckweed and drifting leaves on the canal, and clumps of cattail reeds along the polder ditches. One small SpriteCook texture per kind (`assets/sprites/world/scenery/water_*.png`, cut by `tools/spritecook/water_plants.py`; the asset ids are in `spritecook-assets.json`), drawn at the world's art density just under the waterline and shaded with depth, seeded and sparse (110–280 world px apart), only near the camera (`ViewWindow`), behind the houseboats and boats. It fills the empty water in front of the quay.

## 6. Zones along the map
| Zone | Where | Back layers (4–6) | Play layer | Water |
|---|---|---|---|---|
| **Centrum** | Studio ± ~1.5 screens | Dense skyline, churches | Dense canal houses, shops, awnings, bikes | Canal with houseboats |
| **Outskirts** | Further out | Fewer, lower houses; more trees; a tram/bike path | Sparse houses, tree-lined street, service station | Canal → wider "vaart" |
| **Polder** | Beyond the city (towards festival/stadium later) | Big sky, **wind turbines** on the horizon (rotors turn), a distant **highway** with small cars, striped fields with ditches | **Dike road**; farms, **old windmills** (sails turn), **cows**, trees | Wide ditch with reeds |

Zones blend over ~400 px (layers 4–6 crossfade by camera x), so driving out of town feels like a journey.

## 7. Characters on this background (for the sprite work)
- The band at map scale: **27 px tall** (houses are ~3.5–4 characters tall), feet on the street line
- Same rules: no pure black (outline with the darkest shade of each colour), light from the top-left, stay inside this palette's family. Skin/clothes ramps of 3–4 shades
- See §8 for the technical handoff

## 8. Sprite handoff spec (for the sprite-animation session)
So new band sprites drop straight into the engine:
- **One PNG sprite sheet per member**, transparent background, character facing **right**. Path: `assets/sprites/characters/<instrument>_<name>/<instrument>_<name>_sheet.png` (`keys_joep`, `bass_jay`, `guitar_nikki`, `drums_germ`, `singer_geoff`)
- **Cell 56×56 px**, rows = animations, frames left to right; **feet touch the bottom edge of the cell**, body centred horizontally; body about **22×32 px** (the collision box is 12×28)
- **Minimum animations** (row names): `idle`, `run`, `jump_start`, `jump`, `fall`, `land`, `hurt`, `death`
- **Ability animations** (any order, any frame count): Joep `climb`, `wall_slide`; Jay `push`, `throw`, `bass_wave`; Nikki `hover` (standing on the guitar); The Germ `punch`, `air_attack` (ground pound), `shield`, `shield_up`; Geoff `talk`, `bubble`; everyone `drink`, `ride_bike` (sitting)
- Per sheet, describe it in a `<instrument>_<name>.json` next to the sheet (same shape as `public/assets/amwoods/assets.json`; `tools/sync_sprites.sh` copies finished sheets in from the separate `the-lost-cats--assets` repo) (`frame_size`, `columns`, `animations: [{name, frames: [[col,row]...], fps, loop}]`). The engine builds the SpriteFrames from that
- **NPCs in the band's format**: Geordy (tour manager, drives the van) is `assets/sprites/characters/npc_geordie/` (built by `tools/spritecook/geordie.py` from `tools/spritecook/geordie_src/`, then `tools/build_member_frames.py npc_geordie`): `idle_breathing`, `walk`, `idle_drinking` (energy drink), `idle_smoking` (cigarillo), `rock_out` (devil horns, headbang). Pink hair under a black paisley bandana, short dark beard, black skull tank top, tattoo sleeves. An `Npc` with a sheet like this is drawn at the band's size and plays its `idle_extras` now and then; in the van he sits at the wheel (`Vehicle.driver`)
- Silhouettes should tell members apart at 32 px: Geoff (mic, singer pose), Jay (bass), Joep (keys/keytar), Nikki (guitar), The Germ (drumsticks, sturdy build)

## 9. Decisions so far (2026-10-19)
1. **Palette**: approved as in the mocks.
2. **Water is not everywhere**: it fades out with the zones (city canal → polder ditch → no water in Germany, hills instead). See §10.
3. **Driving between cities** is part of the game (§10).
4. **Day/night cycle**: wanted; proposal in §11.
5. **Zoom**: 3× studio, 2× city, 0.5× road trip with radio and birds (§10).
6. **Bridges** in the city (§5, layer 7).

## 10. Zoom levels and the road trip
The camera zoom tells you what kind of moment you're in:

| Where | Zoom | View | Feel |
|---|---|---|---|
| Studio / storage (home base) | **3×** | 213×120 | Close, cosy, detailed |
| City streets on foot / bikes (Amsterdam, Essen) | **2×** | 320×180 | The walkable map |
| Driving the van in town | **1×** | 640×360 | A little wider while driving |
| On the road between cities | **0.5×** | 1280×720 | Wide, calm, "meditation", radio and birds |

Zoom changes ease (~1.6 s) when you enter or leave a zone. It's pixel-perfect at 3×, 2×, 1× and 0.5×; in between there's brief shimmer, acceptable during a smooth ease. The camera keeps the canal at the bottom of the screen: the more you zoom out, the more water and sky you see (`world_map.gd` `_apply_zoom`).

**The road trip** (e.g. Amsterdam → Ruhrpott/Essen–Düsseldorf):
- You get in the van at a P sign, choose the next tour stop, and drive: the camera eases out to 0.5×, **the van radio starts** (the band's music, a calm mix), **birds** fly in loose flocks, clouds drift
- Scenery zones pass in parallax: Amsterdam centrum → outskirts → **polder** (ditches, cows, old mills, turbines) → border → **Germany: rolling hills** in 3 parallax layers, forests, half-timbered villages → **Ruhrpott**: mine headframes, chimneys, slag heaps, then the city
- **Water fades with the zones**: the canal strip shrinks into a ditch and then disappears; the ground rises to fill the screen (no hard cut)
- **Length**: a target of **60–90 s** per leg, tunable in one number. Playtest it: long enough to breathe, short enough not to bore. You can stop on the way (services, a detour)
- Light gameplay while driving: steer/speed, maybe overtake, the police at night (§11), fuel later
- **Idea (2026-10-19): the leg as a semi-cutscene.** You drive out of the city yourself, the landscape changes and the camera zooms out, the radio keeps playing; at some point fade out → load → fade in on the German side (radio switches to German stations). Not decided yet
- **Idea: junctions.** A stop on the road where you choose where to go, e.g. Düsseldorf, or down to Calais for the ferry to the UK

**Built so far (2026-10-19)**: zones along the map, west to east: country road (polder, farms, mills, turbines) → highway joining from the distance → hotels → park + theatre → old town (churches, market, bars, local shops) → canal centre → new apartment blocks → industry/outskirts → our storage. Traffic on two lanes (behind and in front of the band).

## 11. Day/night cycle (proposal)
- **Time only runs on the world map / road**, never in levels (gigs are their own scenes)
- **One tour day ≈ 8 minutes of map time**: morning 2 min → afternoon 3 min → evening 1.5 min → night 1.5 min. Visiting a gig skips you to after the show (night). Sleeping (studio/hotel/van) jumps to the next morning = next tour day
- **Visual**: sky palette and lighting shift (day → golden evening → blue night), sun/moon, stars; windows light up, street lamps and van headlights glow (as in your night references)
- **Gameplay** (after v1, one at a time): venues open in the evening ("soundcheck at 4"); shops have opening hours; NPCs move around (Geordy at the studio by day, at the venue at night); **police patrol the highway at night** (GDD); calmer radio by night; more fans in the evening
- **v1**: the visual cycle plus venue opening hours. The rest after v1

## 12. Band van (first pass: `public/assets/vehicles/band_van.png`)
- Boxy 70s/80s panel van (reference 1 shape) with reference 2's detail: dark outline, roof shine, highlight band, tinted windows with reflection streaks, chrome bumpers and grille, headlight/indicator/tail light, hubcaps, shadow
- **Black** (GDD: "Black Band Van") with a Dutch-orange/cream **retro stripe** and a small cat logo on the sliding door
- Sheet: 4 frames of 112×56 px (wheels turn), facing right. Previews: `docs/art/band_van_preview_4x.png`, `docs/art/band_van_on_street_2x.png`. Drawn by `tools/van_sprite.gd`, so colours and details are easy to change
- Next, if you like it: suspension bob, exhaust puff, brake light, open sliding door for boarding

## 13. Refinement pass against the reference street scene (2026-10-25)
Benchmark: a bright pixel street (clear azure sky, white clouds, hazy high-rises far behind, tidy street level). What changed:
- **Camera**: walking zoom 1.5 (1.33 at full pace), bikes 1.4/1.2, van 1.33/1.1 (`map_camera_config.tres`). The whole house front, roofs and sky are in shot, like the reference; the old 2.5 cropped the roofs and gave uneven pixels.
- **Order on the street**: in town the road lane and our van sit on the canal edge of the cobbles (`traffic.gd` LANE_Y, `vehicle_config.lane_town` 18), so car roofs stay below the band's knees. Only a few people walk on the quay side in front of the band (`people_config.front_share` 0.2).
- **Depth**: the skyline layer draws a pale modern city far behind (towers with antennas and setbacks, blocks with rooftop tanks, chimneys, cranes, a gas holder) behind the hotels and from the outskirts to past the airport (`scenery.gd` `_far_city`, FAR_CITY_WEST / FAR_CITY_EAST). The old centre keeps its low roofline. At night it darkens to silhouettes with lit windows. The far polder fields no longer run under the town (they showed as green stripes between the industry buildings).
- **Colour grade** (`shaders/color_grade.gdshader`, added by `world_map.gd` and the title): the palette's teal (sky, haze, water, teal facades) is turned towards azure; brick, wood, greens and the band stay. Daytime sky top is T4 (was T3). Strength 0 in the shader turns it off.
- **Water**: calmer mirror (3-tap blur, ripple 0.45, more water colour).
- **UI**: one pixel font for every Control (`scripts/ui/ui_font.gd`, the sign letters plus lower case; installed by the Game autoload), 1 px outlines and navy shadows; the map HUD is two small panels; time-skip buttons only in F3 developer mode; the controls line fades out after 10 s. Venue signs and the title screen use the same letters; the title shows the map's skyline, street and quay.

## Water and night lights (2026-12-10)

- **Reflections**: `shaders/water_reflection.gdshader` mirrors the screen above the water. The Water node draws at z 4, after the band, the van (z 2), the traffic (z 1, 3) and the quay trees, before the front layers (viaducts, tree clumps) that stand in front of the canal. The houseboats and the water life float on top (z 4, after the Water node). The canal's mirror is a true one (2026-12-11): first the quay wall's face just above the waterline (`WorldWater.quay_rows`, 13 world rows: the wall and anything on it, like the steps down to the water), then it skips the flat road and pavement and goes on 44 rows above the waterline (`street_gap`), at the houses' feet. So down the water: the quay wall, the band and the cars from the knees up, the houses, the sky. The ditches keep `street_gap` 24, `quay_rows` 0.
- **Ripples**: the mirror sways sideways (`wobble`, world px) and stretches up and down (`stretch`) in slow rolling waves anchored to the world, calm by the quay and livelier further out; thin glints and troughs drift along the surface in lanes and shimmer (`glints`). The mirror is broken into two-row bands that slide apart (`band_shift`), the ripple troughs hide part of it (`trough_hide`), so the reflection is never complete; the water gets darker and bluer further down (`depth_rows`, `tint_far`) and towards the bottom of the view (`deep_dark`). The title screen's water is a little livelier and mirrors the cats (it draws after them).
- **Lamps** (`NightGlow.add_lamp`): a halo with a soft 1/d²-like falloff, a cone of light down to the ground and a warm pool where it lands; the motorway lamps too (`add_cone`). Lit windows spill a little light around their frame.
- **Night windows, subtler** (2026-12-11): the glass glows at about half the old strength (`NightGlow.GLASS_ON`) with a smaller spill (`SPILL`), and only where a real window is: `tools/spritecook/kit_windows.py` re-finds every kit piece's windows (a whole window with a lighter frame round the glass; no door glass, sign boards, railings, flower boxes or single panes) and rewrites only `CanalKit.WINDOWS`. The canal's mirror keeps its bright reflections: the water shader lifts warm light at night (`WorldWater.light_gain`, 2.3).

## The graphics pass (2026-12-10)

| What | Where | Notes |
|---|---|---|
| Lamp-lit people | `NightGlow.light_at()` (a register of every lamp's light), `WorldMap._process`, `Npc`, `WorldPedestrians` | At night the band, the NPCs and the passers-by get lit in the lamp's colour when they stand under one (up to `LIT_GAIN`), and stay dark in between |
| Soft shadows | `scripts/fx/soft_shadow.gd` | Under the band (also in levels), the NPCs, the passers-by and the band's van (the traffic draws its own); fainter at night and in the air |
| Street light by area | `NightGlow.lamp_colour()` | Warm white in town, orange sodium on the motorway, the industry and at the storage, cool white at the airport |
| Night bloom | `shaders/color_grade_bloom.gdshader` (`bloom`, set by `WorldColorGrade`) | Bright lights bleed a soft glow, from the screen's mipmaps, in the colour grade's own pass (no extra full-screen pass); at night only (by day the plain grade: no mipmaps built) |
| Living windows | `NightGlow` (`WINDOW_TV`, `WINDOW_PERSON`, `WINDOW_SWITCH`) | A few lit windows flicker with a TV, show someone moving behind the curtain, or switch off for a while; redrawn a few times a second, near the camera only |
| Canal life | `scripts/world/canal_life.gd` | Tour boats (lit at night), sloops with a flag and people on board, rowing boats, all with a wake; ducks and swans leaving ripple rings. Near real size next to the band (lengths kept short), in lanes out from the moored houseboats: nearer lanes are lower on screen, bigger and drawn last. Sizes in `canal_config.tres` |
| Moon on the water | `water_reflection.gdshader` (`moon_x`, `moon`), `WorldSky.moon_uv_x` | A pale shimmering column under the moon |
| Weather and air | `scripts/world/weather.gd`, `scripts/world/atmosphere.gd`, `shaders/atmosphere.gdshader` (layer 29) | Morning mist over the canal, the sunset (and sunrise) glow around the sun, now and then a shower: streaks, a duller overcast scene, the wet street mirroring what's above it, rings on the water. Dev: `-- --weather=rain / mist / dry` |
| Sky | `scripts/world/sky.gd` | A third, high thin cloud layer; twinkling stars; now and then a shooting star |
| Street details | `scripts/world/street_details.gd` | Chimney smoke, Dutch flags on the landmarks and Amsterdam flags on a few houses, curtains moving by day, pigeons on the roofs that fly off when the band comes close |
| The International | `PaintedRoomArt.lights`, `dust` | The painted lamps glow and flicker a touch; dust drifts in the attic window's light |
| Zoom | the pause menu (Zoom in / out), `+` / `-` | `Game.view_zoom`: 55%, 70%, 85%, 100%, 115%, 130%, 145% on top of the camera's own, on the map and in the levels. Zoomed out the map's view tilts: the far layers rise (`WorldParallax.tilt`, up to `WorldMap.TILT_LIFT`), so we look over the roofs and further away, and more water shows |
| Sky changes | `WorldSky._Gradient` | When the sky's palette colours change (dawn, dusk) the new sky blends in over 2.5 s instead of jumping |

## Water birds (2026-12-15)

`WorldBirds` (`scripts/world/birds.gd`) now also puts life on the canal itself: a heron stands at the water's edge, hunched, and dips for a fish now and then; gulls sit on the water, bobbing. Both take off (up and away, flapping) when the band comes within `WATER_SCARE` (96) world px, and another turns up further along after a while. Drawn in code in the palette at the world's scale, at z 4 so they stand in front of the water but never in front of the band's feet. Numbers: the constants at the top of `birds.gd`.

(2026-12-16: gulls also stand on the quay coping between the elms, pecking and preening; they fly off with the same `WATER_SCARE`. `QUAY_Y` is the coping's height.)

## Street cats (2026-12-16)

`WorldCats` (`scripts/world/cats.gd`), two instances on the map (`Cats` behind the band, `CatsFront` on the quay side), puts cats along the town's pavement: they sit, wash, nap and patrol a little stretch, drawn in code in the 32 colours at the band's density. They stop and watch the band from `LOOK` (40) world px and slink off when it comes within `SCAT` (16); at night their eyes catch the light. Only the ones near the camera are drawn (`ViewWindow`, 30 Hz). Numbers: the constants at the top of `cats.gd`.

## Refinement pass (2026-12-10)

- **People** are SpriteCook sprites now (walkers and cyclists, `PeopleKit`),
  drawn 1 texel = 1 art px like the facades, feet snapped to the art px grid.
- **Depth**: the row behind is darker (`CanalRow.BACK_TINT`) and slides a
  little with the camera; the hazy strip behind it turns blue with distance;
  the near layer (factor 1.35) may use 1 texel = 1 world px (the big tree):
  it is closer to the camera.
- **UI** uses the world palette (`UiStyle`): navy panels (T0), teal edges (T2),
  gold accents (O2), cream paper for bubbles and key caps (W4), whole-pixel
  borders and 2 px corners.
- Colours drawn in code stay palette colours: a `darkened()` green can snap to
  a grey through the palette filter (the old west bank did).

