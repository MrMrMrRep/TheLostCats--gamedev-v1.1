# City layout, scale rules and detail — world map (Amsterdam)

_2026-10-19. From the reference set in `~/Desktop/New Folder With Items` (16 screenshots + `Details.png`)._

## 1. What the references do that we didn't

| Reference | What makes it feel alive and real |
|---|---|
| `Details.png` (brick street) | **Every surface has a texture**: brick courses, slate roofs, sandstone. Dark outline around each building, light from the left, shadow under every sill and cornice. Chimneys with pots, dormers, a roof vent. Trees *overlap* the facades. Street furniture is sparse but present: a bench, a planter, bins, a tree pit. Nothing is busy, everything has a frame, a sill, a step |
| Shop row (Paris-style) | Shop front = painted wooden frame + signboard + display window with goods on shelves + glass door + two wall lamps + plants in pots. Balconies with iron railings and flower boxes. Bollards on the kerb |
| NY street (thrift / pub / nails) | Variation per shop: every sign has its own colour and lettering; posters in windows; parking meters, hydrant, bin bags. Fire escapes and lintels make the upper floors read |
| Market square / terrace | People, tables, chairs, umbrellas, A-boards, crates of produce — the ground floor is where life happens |
| Corner with bus | Street signs, a traffic light, a no-parking sign, bike rack, benches, trees with light/dark leaf clusters |
| Skylines, rooftops | Depth from layers: haze-blue towers far back, roofs with water tanks/AC units, trees between blocks |
| Canal city with bridge | Brick bridge arches, buildings packed tight with different heights and gable shapes, trees between |
| Park | Hedge, bench, two-tone lamp posts, tree canopies with 3 leaf tones and a dark outline |
| Airport (3 shots) | Long low terminal with a glass band, control tower, planes and service trucks on the apron, light poles, city skyline far behind |
| Industry | Cranes, chimneys, scaffolding, sand heaps |

**Level of detail rule**: every element gets *frame + shadow + one highlight*; one small story per house (a cat in a window, a bike against the wall, flowers) — not more.

## 2. Pixel density

The band sprites are drawn at **2× the world grid** (54 px tall, shown at half size). The old houses were drawn at 1× — that's why they looked blocky next to the band.

**From now on the city is drawn at the sprites' density** ("art px" = half a world px), so a brick, a window frame or a sign letter is as fine as Joep's beard. At 2× city zoom one art pixel is one screen pixel of the 640×360 view — crisp.

## 3. Scale rules (world px; the band is 27 px tall)

| Thing | Size | vs a member | Note |
|---|---|---|---|
| Band member | 27 tall | 1× | |
| Front door | 17 × 34 | 1.25× | the studio door (22 × 38) was already right |
| Shop door | 16 × 34 | 1.25× | with glass panel |
| Window | 11 × 18 | 0.65× | with frame, sill, lintel |
| Ground floor | 44 | 1.6× | shop fronts live here |
| Upper storey | 38 | 1.4× | slightly compressed (real ≈ 2×) so most houses fit the 2× view |
| Canal house | 54–72 wide, 3–4 storeys, 145–185 tall incl. gable | | 3 window bays |
| Car | 62 × 22 | 2.3× long, 0.8× high | |
| Our van | 81 × 34 (sprite at 0.75) | 3× long, 1.25× high | was 108 × 46: too big |
| Delivery van | 76 × 32 | | |
| Truck | 150 × 42 | | |
| Bike + rider | 26 long, 27 tall | | |
| Street tree | trunk 40–50, crown 44–64 wide | | crowns overlap facades |
| Lamp post | 44 | | |

All traffic uses these sizes, so on the highway at 0.5× zoom the cars are as big as ours.

## 4. Layout west → east, and why

```
 W                                                                                              E
 |== country road (polder) ==|highway|hotels|park·theatre|OLD TOWN|=== CANAL BELT ===|ring/flats|industry·storage|road|airport hotels·AIRPORT|
   farms, mills, cows,        joins    town   green edge   churches,  studio, Café      new blocks  station, mall,   ...  terminal, tower,
   turbines, van at a farm    the road edge   + culture    market,    De Kat, 6 bridges  parked     car park, self        planes taking off
                                                           bars       houseboats         cars       storage, OUR STORAGE
```

| District | Where | Why there | Buildings | Street | Traffic / parking |
|---|---|---|---|---|---|
| Country road | far west | the way to the next city; long and calm | polder layers | dike road, 2 lanes | highway traffic both lanes |
| Highway merge | west town edge | cars into town come from the ring road | — | — | ramp traffic |
| Hotels | west edge | by the ring road, near the centre | hotels | lamps, flags | parked cars, taxis |
| Park + theatre | after the hotels | Amsterdam's parks and theatres sit at the edge of the old city | park, theatre | trees, benches, lamps | parked cars |
| Old town | towards the centre | oldest streets: churches, the market, bars | churches, market, narrow houses full of shops/bars | terraces, A-boards, bikes, planters | **no cars** (pedestrian), bikes |
| Canal belt | centre | the postcard: canal houses with gables, bridges | canal houses (brick/painted, hoist beams), studio, Café De Kat | elms on the quay, bollards, bike racks, benches, houseboats | **no cars: one-way, no parking**, only bikes |
| Ring / new flats | east of the belt | 19th–21st century growth around the centre | apartment blocks | young trees, bike sheds | cars parked along the street, some traffic |
| Industry + storage | east | cheap land by the ring road; where bands keep their gear | station, mall, car park, self storage, our storage | tall lamps, fences | traffic + parked cars |
| Airport | far east, outside town | airports sit outside the city by the motorway; with hotels next to them | airport hotels, terminal, control tower, apron with planes | light poles, fences | traffic, planes taking off |

## 5. Ground rules per district (for later additions)

- Centre: bikes, never cars. Trees every 2–3 houses. One bench per ~3 screens.
- Old town: one terrace per bar, an A-board per shop, planters; trees only on squares.
- Ring: parked cars bumper to bumper with gaps at driveways; trees in pits every ~100 px.
- Industry: lamps every ~140 px, fences, no trees on the street side.
- Every building row varies height, gable and material; no two neighbours share a colour.

## 6. Built (2026-10-19)

- **Canal houses** (`city_block.gd`) at sprite density with brick/plaster textures (`pixel_art.gd`), outline + light, sash windows with lintels/sills/curtains/flower boxes/lit rooms (and the odd cat), step/neck/bell/spout/cornice/mansard tops with hoist beams and chimneys, doors with stoops and fanlights, shop fronts with signboards, display windows, gooseneck lamps, awnings, A-boards, café terraces. Three styles: canal belt, old town (narrow, more shops/bars), ring (wider, flat cornices, balconies)
- **Street life** (`street_life.gd`) per district: elms, canal lamps, Amsterdammertjes, bike racks, benches, bins, planters, meters, tall lamps, flags; doors and bridges kept clear
- **Pedestrians** (`pedestrians.gd`) at band scale on both sides of the street (far side behind the band, slightly smaller/hazier; quay side in front), window-shopping pauses, bags, backpacks, dogs; kids have their own hats, hair styles, scarves, toys and sizes; busier in the old town
- **Traffic** (`traffic.gd`) at real scale (car 62×22, van 76×32, truck 150×42, bus 170×40, bike + rider); old town + canal belt car-free (bikes only); parked cars along the ring, industry and airport road; our van drawn at 0.75 (81×34)
- **Houseboats** on the canal, with their own reflection
- **Airport** at the far east past the storage: two airport hotels, terminal, control tower, airfield with a parked plane and take-offs every ~40 s
- Doors on the big buildings (mall, self storage, storage, theatre, hotel, flats) now 34+ px

**Not yet**: the other big buildings (church, theatre, hotels, mall…) still use the older, coarser drawing; background layers (skyline, back street) are still 1×; people don't react to the band; night lighting.

## 7. Views into the city (2026-10-19)

The bridges and side-street gaps are **one-point perspective views** from eye height (`bridge.gd`): facades along both sides recede to a vanishing point with skewed windows, doors, awnings and roof edges; the left row is lit, the right in shade; trees, lamps and people on the quays; a brick bridge further down the side canal; haze with depth. Six canal views (150 px wide) and two side streets (110 px, cobbles, pavements, cyclists).
**Landmark**: the view at the bridge east of the studio ends at the **Pontsteiger** (Houthaven) — low wing, two towers, the top block on its white truss, sky through the gap.

## 8. Canal belt rebuild: the SpriteCook canal kit (2026-10-28)

The canal belt (x 9884–16436) is rebuilt from one SpriteCook kit, after the approved concept (`spritecook-assets.json`: `concept_canal_belt_rebuild`). Everything is drawn at **1 texel = 1 art px** (scale 0.5), never stretched, so the whole stretch has one pixel size.

Layer stack, back to front:

| Layer | Node | Parallax | Art |
|---|---|---|---|
| Sky, clouds, sun/moon | `Sky` | 0 | unchanged (day/night) |
| Skyline with church towers (pale haze; dark silhouettes at night) | `Background/CanalSkyline` | 0.2 | `skyline_a`, `skyline_b` |
| Back row of houses (hazy) | `Background/CanalBackRow` | 0.5 | `back_row` |
| Backyard trees (in clumps) | `Background/CanalYards` | 0.8 | `yard_a`, `yard_b` |
| Openings: a side canal, side street or steeg in one-point perspective **between two complete corner houses** (flat kit fronts; their own side walls and roofs run into the depth) | `Bridges/*` (`SideOpening`) | 1 | `open_canal_a`…`d`, `open_street_a`/`b`, `open_steeg` |
| The front row: **flat** facades, no side walls | `Buildings/CanalBelt/*` (`CityBlock.kit`) | 1 | 15 houses + 3 door houses |
| Pavement (the band walks on it; the houses stand 8 px further back), kerb, cobbles (bikes, the odd car), coping, quay wall, brick arches over the side canals | `Road/Street` (`kit_span`) | 1 | `paver`, `setts`, `quay_wall` |
| Elms on the quay edge, **in front of** the band and the traffic | `QuayTrees` | 1 | `elm_0`…`elm_4` |

Rules the code keeps:
- **Depth only in the gaps.** Facades are flat; the side walls you see belong to the openings' corner houses.
- **No overlaps.** A kit `CityBlock` fills from its position (or the east edge of an opening just west of it) to the next block, the next opening or the end of the canal-kit street (`CityBlock.kit_span()`), exactly: whole facades, thin party-wall joints of at most 3 px, and where whole houses don't fit, one **steeg** (a narrow alley), which only ever stands between two houses. Move a block in the editor to move a row's start.
- Neighbours never share a gable shape (`CanalKit.GABLES`, also across a door house); a double-wide merchant house now and then.
- **Doors stay put.** The studio and the venue rows start with their door house, centred on their `WorldDoor` (same x and interaction area), with the sign in the empty band above the door (`CanalKit.SIGNS`). Those doors have `draw_door = false`: the art is the door.
- The street's brick arch sits under each side canal's water (`SideOpening.mouth()`, measured from the art: `CanalKit.MOUTHS`).
- Quay trees keep clear of doors, bikes, parcels, P spots and openings (`QuayTrees._keep_clear`).
- Night: every kit window is lit by `NightGlow` (rects found by the slicer, `CanalKit.WINDOWS`).
- Traffic: the canal belt and the old town stay "bikes only" zones, but `TrafficConfig.quiet_cars` (0.12) lets the odd car or delivery van through.

Making or changing the kit: the raw SpriteCook sheets are in `tools/spritecook/canal_kit_src/` (the `open_*` ones are SpriteCook edits of composites: kit front + view + kit front, so the corner houses match the row); `python3 -I tools/spritecook/canal_kit.py` cuts them into `assets/sprites/world/canal2/` and writes `scripts/world/canal_kit.gd`. The scene change itself: `tools/scene_edits/2026_10_28_canal_kit.py`.

## 9. Old town, red light district and flats (2026-10-28)

The same kit system now runs from the old town (x 7822) to the end of the flats (x 17276). Each kit `CityBlock` has a `district` (its house pool, `CanalRow.POOLS`); each `SideOpening` too (its views, `SideOpening.DISTRICT_PIECES`). Landmarks are `KitLandmark` nodes: the rows stop at them like at an opening.

| x (world) | District | Houses | Openings and landmarks |
|---|---|---|---|
| 7822–8990 | **Old town** (Nieuwmarkt side) | shops with shutters: cheese, brown café, bike shop, antiques, curiosa; old houses with geraniums | church (`lm_church`), an old-town side street with a tower at the end, the **Waag** with market stalls (`lm_waag`), and right where the red lights start (8790.5–8990) **Hotel-Café International** (`lm_international`, §12) |
| 8990–9884 | **Red light district** (De Wallen), zone `RedLight` (`red_light`) | the oldest leaning houses: brown bars (BRUINE KROEG), coffeeshops, red-neon windows with red curtains | a Wallen steeg with red windows, the **Oude Kerk** (`lm_oude_kerk`), the Oudezijds Achterburgwal canal |
| 9884–16436 | Canal belt | §8 | §8 |
| 16436–17276 | **Flats** (the ring) | 19th-century blocks with balconies: supermarket, café with awning, launderette | a ring side street with trees; asphalt road with a centre line in front (`Street.kit_roads`), parked cars |

**The red light district at night** (`RedLightNight`, `scripts/world/red_light.gd`):
- Every red-curtain window glows deep red with a halo and a red tube light along its top (`CanalKit.NEON`, found by the slicer); most first-floor windows over the bars get red curtains too (`CanalRow.RED_FLOOR` / `RED_SHARE`); the ground-floor ones throw a red sheen on the pavement. A red haze hangs over the street, and the canal mirrors it all. The red windows stay on all night.
- Neon signs on about half the Wallen houses (heart, cocktail, BAR, leaf, guitar, star) buzz on at dusk and flicker now and then; the hearts beat, the star twinkles, and about half of them have a ring of chasing bulbs.
- Strings of little red and pink bulbs are swagged along the house fronts over the bars' signboards (dark bulbs by day), twinkling, with a slow wave of light running along them.
- Night people come out (from `night_now` 0.35): a hoodie, a woman in a leather jacket, a man in a long coat, a man in a cap, a tourist with a beer. They stand around and the smokers' cigarettes glow and smoke; the daytime walkers thin out to a quarter there.
- Some of them are sellers: when the band's leader walks past (30 px) one leans in, "Psst... want something?", with a little sound and a speech bubble. It never stops the game and there is nothing to buy yet; the same one waits 14 s before asking again. Tuning: the constants at the top of `red_light.gd`.

**Next**: the park/theatre and hotels west of the old town, and the industry and airport in the east, are still in the older style; then the ring road lanes and parking after concept 2.

## 10. Hotels, park and theatre, industry, airport (2026-10-29)

The kit now covers the whole town, x 6400–18706, plus the airport. New pools (`CanalRow.POOLS`: `hotels`, `park`, `industry`), new openings and landmarks, all from SpriteCook:

| x (world) | District | Rows | Openings and landmarks |
|---|---|---|---|
| 6400–7092 | **Hotels** (on the viaduct) | boutique hotel, hostel, café with awnings, a few canal houses | the **hotel street** (asphalt, trees, flags; `open_hot_street`), the **Grand Hotel** (`lm_grand_hotel`) |
| 7092–7822 | **Park and theatre** | the park's railings: fence with lamp, gate, willow pond | the **stage-door steeg** behind the theatre (`open_th_steeg`), the **theatre** (`lm_theatre`) |
| 17276–18366 | **Industry** | sawtooth workshop, white shed, small office, loading-dock warehouse; they stand apart on their yards | service station (`lm_station`, its shop door on `StationDoor`), mall (`lm_mall`, WINKELCENTRUM), car park (`lm_carpark`), the **industrial road** (`open_ind_road`), self storage (`lm_selfstorage`), an **industrial steeg** with pallets and a forklift (`open_ind_steeg`) |
| 18366–18706 | **The band's storage** | sheds to the town's end | the storage shed (`lm_band_storage`, THE LOST CATS - STORAGE; its roller door behind `StorageGate`) |
| 19386–20330 | **Airport** (by the motorway) | – | two hotels (`lm_ahotel_a` AIRPORT HOTEL, `lm_ahotel_b` SKY INN), the terminal (`lm_terminal`, three halls: `KitLandmark.repeat`), the tower (`lm_tower`); `on_pavement = false`: they stand on the street line |

What's new in the rules:
- **Side streets connect.** Where a side street's own road leaves its piece (`CanalKit.ROADS`: its kerb-to-kerb columns, measured on the piece, and asphalt or cobbles), the street runs it across the pavement into the road, widening towards the kerb with kerb stones round the corners (`Street._kit_road_mouth`, from `SideOpening.road_mouth()`). Asphalt carries on the piece's own bottom row; cobbles carry on as setts. Street furniture keeps out of the mouths and no car parks across one. Steegs have no mouth: the pavement runs on past them.
- **Standing apart.** The park and the industry (`CanalRow.OPEN_JOINTS`) have open gaps between their pieces (up to 6 / 56 px, no dark party wall, no steeg): sheds stand on their own lots and the back layers show between them.
- **Landmark signs.** A `KitLandmark` can letter its empty board (`sign_text`, `CanalKit.SIGNS`).
- **Modern windows.** Glass towers fool the window finder, so their window grids are measured by eye (`WINDOW_GRIDS` in the slicer).
- Doors stay put: the station is placed so its shop door is on `StationDoor` (17376, `draw_door = false`), the storage so its roller door is behind `StorageGate` (18431); Geordy, the van, the P spots don't move.
- Back layers: the canal skyline, back row and yards run 6400–17276; the industry and the airport keep their modern skyline. Quay elms along the park's canal from 7092.
- Asphalt (`Street.kit_roads`) in front of the hotels and the park (6400–7822) and from the flats to the town's end (16436–18706); cobbles in between. Over the viaduct the viaduct's own deck is the road.

The scene change: `tools/scene_edits/2026_10_29_outer_districts.py` (after `2026_10_28_districts.py`).

## 11. The road: lanes, tapers and the van (2026-11-01)

One road runs the whole map, and its lanes come from one place
(`scripts/world/road_lanes.gd`, `RoadLanes`): traffic, the band's van and
the street's markings all follow it.

| x (world) | Road | Lanes |
|---|---|---|
| west of 5600, east of 19100 | motorway: the westbound carriageway behind the median, the eastbound in front (we drive on the right) | 2 each way, a dashed line between them |
| 5600-6000, 18706-19100 | taper: the far carriageway sweeps down to the street, the median ends, each carriageway's two lanes merge (the lane line stops) and a footpath grows in above the road | 2 → 1 each way |
| 6000-7822, 16436-18706 | the city's edges (hotels, park, flats, industry, storage): asphalt, a dashed centre line, parking along the far kerb | 1 each way |
| 7702-7822, 16436-16556 | the two lanes come together, the centre line stops | 1 each way → 1 |
| 7822-16436 | the centre (old town, red light district, canal belt): cobbles | 1, one-way east for cars (westbound cars turn off before it); bikes ride both ways |

**The van:** in its lane for the way it faces; turning around it moves over
to the other side. On the motorway it keeps to `VehicleConfig.van_lane`
(Left, next to the median) and takes the other lane to pass something
slower ahead, back when it's past. At the city's edges it overtakes on the
oncoming lane when that's clear. It can't drive through what's ahead in its
lane (it follows it); bikes keep to the side and it passes them. Parked, it
stands against the far kerb (on the motorway: the hard shoulder).

**Traffic** keeps its distance to what's ahead in its lane (the van too)
and is drawn in depth order around the van: behind it at z 1, in front of
it at z 3 (the van is 2); the far carriageway behind the band. What stands
in front of the road (quay elms, viaducts, tree clumps, the foreground) is
z 4.

The scene change: `tools/scene_edits/2026_11_01_roads.py`.

**Openings checked (2026-11-01):** all sixteen side canals, side streets and
steegs were looked at in the game. One didn't fit: the canal belt's side
street (SideStreet1, `open_street_b`) showed its corner house's side wall
as a blank salmon block. It's repainted (SpriteCook edit of
`canal_kit_src/open_s1b.png`): windows on every floor and a downpipe, in the
shaded tone of its front. Parked cars now keep a whole car length clear of
every side street's mouth.

**Steegjes and openings refined (2026-11-01, from playtest screenshots):**
- The steegjes in the rows (`CanalRow.ALLEY`) were a slice cut from the
  middle of a wide street view, without walls. Now they're real steegjes
  (SpriteCook edits of two kit fronts with an 84 px gap): the two houses'
  side walls run into them, cobbles, a lantern; red-lit in the Wallen
  (`CanalRow.ALLEY_VIEWS`: `alley_canal`, `alley_wallen`). A narrower one
  is drawn from the piece's two edges, so both walls always show.
- The Wallen canal's corner houses got proper roofs and chimneys on their
  side walls (they ended in a flat cut).
- The industrial road is flanked by a low brick warehouse and a corrugated
  one, in scale with the sheds (it had a tall canal house and a tall
  wooden building).

## 12. Hotel-Café International (2026-11-02)

The band's favourite bar, on the Warmoesstraat: the last building of the old
town before the red light district (x 8790.5–8990, `Buildings/OldTown/International`,
a `KitLandmark` with the piece `lm_international`). Painted with SpriteCook
from photos of the real place: the cream ground floor with big black-framed
windows and benches, the gold "CAFE INTERNATIONAAL" sign band with the red
HOTEL panel, the round hanging sign, dark brick upper floors with white
windows, the ship mural on the corner. It replaced the two old-town houses
that stood there (`West13_Houses`).

Its middle door (`Places/OldTown/InternationalDoor`, x 8891) leads into the
level `scenes/levels/the_international.tscn` (find Geoff; see
`project-plan.md`), whose exit brings the band back out at this door.

The scene change: `tools/scene_edits/2026_11_02_international.py`. The piece
is in the kit like the other landmarks (`tools/spritecook/canal_kit.py`,
source `canal_kit_src/intl_a.png`).

## 13. The rows closed up, the storage cleared (2026-12-10)

- **No more openings.** All sixteen `SideOpening`s are gone (the six side
  canals with their bridges, the side streets, the steegs; the `Bridges`
  node stays, empty), and the rows no longer cut steegjes between houses.
  Each kit row now runs on to the next row or landmark, so the houses stand
  shoulder to shoulder where the openings were. A row is filled with whole
  facades and thin party-wall joints; when they're a touch too wide a
  facade stands up to 4 art px over its neighbour (`CanalRow.OVERLAP`), and
  a short stretch between two landmarks spreads what's left over its seams,
  up to 16 art px each (`CanalRow.STRETCH`). The filler also prefers rows
  where the same facade doesn't come back within a few doors.
- **The storage is the band's.** Its zone has no parked cars, and no car
  parks on a P spot or in front of a map door or an NPC anywhere
  (`Traffic._keep_clear()`), so Geordy and the storage gate are always in
  plain sight, with only the band's van at its P spot.

The scene change: `tools/scene_edits/2026_12_10_close_rows.py` (and the
storage zone's `parked_cars` off).


## 14. A livelier city: heights, the centre, the row behind (2026-12-10)

- **Heights.** 54 new SpriteCook facades (13 raw renders, `tools/spritecook/heights_src`,
  cut by `raw_sheet.py` into `canal_kit_src`, then `canal_kit.py` as before)
  give every district taller and lower houses: from a two-storey corner shop
  (169 art px) to a six-storey grand hotel (391), against about 255 for the
  older kit. `CanalRow.TALL` mixes them into each district's pool; the storey
  scale is the old kit's (a window about 15 x 29 art px).
- **The city centre.** The row filler picks each house by where it stands
  (`CanalRow.pool_at`): within `CENTRE_NEAR` (750 world px) of the red light
  district's middle the old town and the canal belt get the centre's
  restaurants, cocktail bars, casino and souvenir shops (`CENTRE`), the Wallen
  a cocktail bar or a casino between the red windows; out to `CENTRE_EDGE`
  (1350) the trendy spots: coffee bars, vinyl, vintage, plants, ramen
  (`TRENDY`). Neon signs (`RedLightNight`) now hang on the centre's bars too,
  fewer and fewer away from the red light (none past `CENTRE_EDGE`).
- **The row behind.** Every row (not the park or the sheds) has a second
  fill of the same stretch behind it (`CityBlock.back_row()`), drawn
  `BACK_RAISE` (22 art px) higher and darker (`BACK_TINT`): it shows over the
  lower houses and between the gables. Its windows light up dimly at night,
  only where they show over the front row.
- **Red windows.** In about half of them a woman stands, backlit: a dark
  shape that shifts her weight and drifts a step now and then
  (`NightGlow.WINDOW_LADY`, `CanalRow.LADY_SHARE`).
- **On the pavement and the walls** (`WorldCityLife`, added by the map at
  runtime; props from `tools/spritecook/props_kit.py`, `PropKit`): terraces in
  front of the cafés, bars and restaurants with people at the tables (they
  take a sip now and then) and a heater glowing at night; kiosks with papers,
  vending machines, flower and fries carts, ad columns, more of them in the
  centre; poster ads where a facade has plain wall (`AdSpots`, from
  `tools/spritecook/ad_spots.py`) and billboards on the low flat roofs, both
  lit at night; strings of warm white bulbs from house to house in the
  centre. They keep `KEEP_CLEAR` (24 world px) from doors and the people you
  talk to. The numbers are the constants at the top of `city_life.gd`.

## 15. More props, more water, no morning haze after 07:00 (2026-12-10)

- **Props.** A second SpriteCook round (`props_street_b`, `props_street_c`,
  `props_terrace_b`, `props_patrons_b` in `spritecook-assets.json`, cut by
  `props_kit.py`): ice cream and stroopwafel carts, a herring stand, a paper
  rack, a mailbox, a bench, a tulip box, a bottle bank, a food truck, a flower
  stand, a cash machine, a planter tree; navy, cream and yellow parasols, high
  tables (with someone on their own chair: `SOLO`), hedges and easels. Each
  district has its own pool (`STREET`: the share of facades, the props), the
  park and the industry strip included; a pavement prop keeps `STREET_GAP`
  from the one before. **Never two of a kind side by side**: a pick skips the
  family (the name without its number: `parasol_red2` is a `parasol_red`) of
  the last two props (`WorldCityLife._pick`); tested in `test_world`.
- **Zoom**: 55% to 145% (`Game.VIEW_ZOOMS`); at 55% the view tilts the most.
- **Mist** rises from 04:00 to 05:00 and is gone by 07:00 (`WorldWeather.MIST_HOURS`).
- **Water** (after the reference shots of reflections on a city lake): about
  twice the water strip (`MapCameraConfig.water_share` 0.26), the mirror broken
  into rows that slide apart (`band_shift`), ripple troughs that hide part of it
  (`trough_hide`), more glints, darker towards the bottom of the view (`deep_dark`).

## 16. Refinement: the second row, people, the UI, the west bank (2026-12-10)

- **The row behind** (`BackRowLayer`, made by each kit `CityBlock` at
  runtime): see §17 (whole houses only, behind every front row).
  The hazy strip behind (`Background/CanalBackRow`, `base`
  292) sits lower and is tinted blue with distance (`CanalBackdrop.BACK_HAZE`).
- **Street props** (`WorldCityLife`): wall props (`WALL_PROPS`: vending
  machines, the cash machine, kiosks, paper racks) stand against the party
  wall between two houses; everything else stands `FRONT` (9) world px out on
  the pavement with a shadow, terraces `TERRACE_FRONT` (6).
- **Passers-by** (`PeopleKit`, cut by `tools/spritecook/people_kit.py` from
  `tools/spritecook/people_src/`, ids `people_*` in `spritecook-assets.json`):
  eleven 8-frame walk cycles at band size (50-56 art px), never the same look
  twice in a row; the last three are SpriteCook reskins of existing walks
  (a woman in an orange beanie, one in a cream trench coat, a man with a
  satchel). Kids are drawn in code with their own hats, hair, scarves, toys
  and sizes; when it rains about seven in ten carry an umbrella (drawn in
  code, `UMBRELLA_SHARE`). **Cyclists**: eight riders (64 art px) by the
  bike's seed in `WorldTraffic._bike`.
- **Birds** (`WorldBirds`): geese in V flocks over the polder, gulls
  everywhere, pigeon flocks low over the roofs in town, and small groups of
  pigeons pecking on the pavement that fly up when the band gets within
  `SCARE` (38) px.
- **Park**: the tree canopies cut straight at the piece edges are rounded off
  with leaf clumps (`tools/spritecook/round_canopy.py`, run after
  `canal_kit.py` on `park_fence`, `park_gate`, `park_pond`).
- **West road**: the grass bank (`FrontGround/WestRoad/GrassBank`) rises
  from a strip to a tall slope towards the viaduct (`WorldFrontGround.bank_depth`),
  in palette greens, with the ditch (`Water/DitchWest`, now to x 4600) running
  on in front; the near tree is a SpriteCook lime (`scenery_big_tree`,
  `assets/sprites/world/scenery/big_tree.png`). Canopies (`WorldCanopy`) turn
  their top rows half see-through while the band walks behind them.
- **Fields and far city**: a stand of hazy trees where the far fields meet
  the town; the far towers have a lit left edge, a shaded right side, glass
  mullions and different crowns.
- **Cobbles to asphalt**: a stone threshold where a kit road (`kit_roads`)
  starts or ends (`WorldStreet._kit_threshold`).
- **Smoother scrolling**: the parallax layers move after the camera
  (`process_priority`) and snap to screen pixels, not world pixels; boats,
  rotors and street details redraw at 30 Hz (`ViewWindow.due`).
- **UI** (`UiStyle`): HUD panels with a teal edge and a soft shadow, a gold
  quest badge; the "[E] talk" prompt is a pill with a key cap (`PromptPill`),
  `say()` lines are speech bubbles (`SpeechBubble`, wrapped at 26 letters);
  the dialogue box has a gold frame, a name plate and a bouncing arrow, and
  the controls line hides while someone talks. NPC quest marks are gold
  badges.

## 17. Phone playtest fixes: whole back houses, tree clumps (2026-12-10)

- **Layering**: every block's back row hangs from one node, `BackRows`
  (`BackRowLayer.back_host`), which the game puts right before `Buildings`.
  So back houses are drawn behind *every* front row and landmark. Before,
  a block's back row was part of the block and painted over whatever came
  before it in the tree. With the parallax slide, that put it over the
  neighbouring block, the churches, the Waag and the International.
- **Whole houses only** (`BackRowLayer.placed`): a back house stands only
  where the row in front is low over its whole width, plus the parallax
  slide on either side (`reach_for`). Every column has to show at least
  `MIN_SHOW` (18) art px, `MEAN_SHOW` (40) on average. Its gable and both its
  sides always show: no slivers through a slot between two tall gables, no
  side cut through its windows. The ends of a block count as tall, so
  nothing slides out over a neighbour. The facades come from the block's
  fill, then the district pool. The least used one that fits goes in the
  middle of the room it fits in, never the same as either of the last two.
  The slide is gentler (`PARALLAX` 0.05, `MAX_SHIFT` 10 world px).
- **Backyard trees** (`Background/CanalYards`): whole clumps
  (`yard_a_clump`, `yard_b_clump`, made by `tools/spritecook/yard_clumps.py`
  from the seamless strips): round crown ends, a scalloped underside and three
  trunks each down to the ground. `CanalBackdrop.YARD_TRUNKS` (56) draws them
  that much lower, so the crowns stay where they were. A clump stands whole
  or not at all. Where the street opens up (the Waag's square, the park,
  the town edge), they're trees standing on the ground, not floating
  rectangles.
- **Flags**: a landmark's flagpole stands on its roof
  (`WorldStreetDetails.landmark_pole`: the piece's first opaque pixel under
  both of the pole's art columns). The storage's flag no longer hangs in the
  air over its sloping roof.


## 18. Steegjes again, seen straight on (2026-12-11)

The old openings (§11, removed in §13) were one-point perspective views:
side walls and cobbles running to a vanishing point. That doesn't fit a
side-view street where every front is drawn flat. The canal mirrors it too,
so the converging lines came back in the water. The new gap is drawn the
way the fronts are:

- **`gap_steeg`** (104 × 240 art px = 52 world px wide, SpriteCook source
  `canal_kit_src/steeg_a.png`, cut by `tools/spritecook/canal_kit.py`,
  `GAPS`): a steeg seen straight on, with no vanishing point and no side
  walls. At its end stands a set-back house with a stepped gable, in the
  shade of the house to its left (light from the top-left). A wall lantern
  hangs on the corner of the left house, and there are two wheelie bins, a
  bike and a strip of cobbles. Above the set-back house is open sky, so the
  backyard trees and the skyline show through. Its edges are solid over the
  ground floor (80 art px): no see-through at street level. The render's own flanking
  walls are cut off, because the row's houses stand there.
- **Placement**: a `KitLandmark` with `piece = &"gap_steeg"`, standing where
  one block ends, and the next block moved to the steeg's right edge. The row
  before it ends at its left edge and the row after it starts at its right
  edge (`CityBlock.kit_span`), so both neighbours are whole houses. There are two now, both on the canal:
  `Buildings/CanalBelt/Steeg1` (x 10706, `Block50_1` moved to 10758) and
  `Steeg2` (x 13242, `Block90_1` moved to 13294). Scene edit:
  `tools/scene_edits/2026_12_11_steegjes.py`. To add another, put a
  KitLandmark with that piece where a block starts, and move that block 52
  world px on, to the steeg's right edge. Don't leave the block at the
  steeg's x: the block after it would then take the steeg as its own start
  too and draw over it. Blocks with a door
  (Studio, Venue) and their `WorldDoor`s should stay clear.
- **Night**: the set-back house's windows light up (NightGlow, the windows
  found by the slicer) and so does the lantern's glass (`GAP_LAMPS`).
- **Reflection**: the water mirrors the screen above it
  (`water_reflection.gdshader`), so a flat-on gap comes out as a straight,
  upside-down copy of itself in the canal, like the fronts on either side.
  The old perspective openings didn't. Checked with the ripples off.

## 19. More steegjes, steps down to the water, a truer mirror (2026-12-11)

- **Three more designs**, cut the same way (`canal_kit.py`, `GAPS`; sources
  `canal_kit_src/steeg_b/c/d.png`, SpriteCook, with steeg_a and two canal
  fronts as style guides):
  - `gap_hofje` (81 × 256 art px, 40.5 world px): a white garden wall with
    an arched gate into a hofje, a tree over the wall, a bench and a bike in
    front.
  - `gap_warehouse` (105 × 240, 52.5 world px): an old brick house with
    green shutters at the end of an alley, crates and a sack truck.
  - `gap_bell` (100 × 239, 50 world px): a white bell gable with hollyhocks.
    The flanking wall on its right is kept below the lantern (`GAP_SIDES`:
    the columns outside the house are cleared above that row), so the
    lantern hangs whole, like steeg_a's shaded left side.
  Each has its lantern's glass in `GAP_LAMPS` (lit at night).
- **Placed** (`tools/scene_edits/2026_12_11_steegjes_more.py`), each where a
  block started, that block moved to its right edge (piece width / 2):
  `Steeg3` bell at 11564 (`Block70_0` → 11614), `Steeg4` warehouse at 12516
  (`Block80_1` → 12568.5), `Steeg5` hofje at 13718 (`Block100_0` →
  13758.5), `Steeg6` bell at 15956 (`Block140_0` → 16006). Six steegjes now,
  in four designs, about one every 900 px of canal.
- **Steps down to the water** (`QuaySteps`, `scripts/world/quay_steps.gd`):
  stone steps built against the quay wall's face, seen straight on like the
  wall. A flight of 5 steps (4 art px rise, 7 deep) from under the coping
  down to a landing just above the waterline, an iron rail on the canal side
  that starts over the coping at the road, a mooring post on the landing,
  algae where the water laps. Drawn in code in the palette, lit from the
  top-left, with a shadow on the wall to the right. `QuaySteps1` stands at
  13722, in front of the hofje, where no houseboat is moored. It sits before
  `QuayTrees` and `Water` in the tree (z 4), so the canal mirrors it with the
  wall, and the elms keep off it (`QuayTrees._keep_clear`). To add more,
  put a QuaySteps node there at y 288 where no houseboat lies
  (`Houseboats/*` spots).
- **The mirror, like a canal photo**: a real mirror at water level shows
  the quay wall's face, then everything that stands up behind it from the
  bottom of what's visible over the edge; it never shows the flat road or
  pavement. So the canal's water shader now mirrors the wall first
  (`quay_rows` 13 world px) and then jumps to 44 px above the waterline
  (`street_gap`), at the houses' feet: the stones, then the band and the
  cars from about the knees up, the doors, the houses, the sky. Scene edit:
  `tools/scene_edits/2026_12_11_canal_mirror.py`. The ditches keep the old
  values (no quay wall there).

## 20. Steegjes as drawn (2026-12-11, later)

The cut-down steegjes of §18 and §19 didn't look like their SpriteCook
drawings. Their flanking walls were cut off, their colours were merged to
64, and, the main thing, the whole map's palette filter
(`WorldPalette.snap_tree`) snapped them to the 32 colours. A white gable
came out grey in the shade and yellow in the sun, and the brick side walls
came out flat navy. Now:

- **Four drawings, chosen by hand** (SpriteCook, sources in
  `canal_kit_src/`):
  - `steeg_alley`: a set-back brick house with a stepped gable, bins and a
    bike. Piece `gap_alley`, 150 × 426 art px, 75 world px wide.
  - `steeg_bell`: a white bell gable with hollyhocks. Piece `gap_bell`.
  - `steeg_hofje`: a hofje gate under a tree, a bench. Piece `gap_hofje`.
  - `steeg_warehouse`: an old warehouse house with shutters and crates.
    Piece `gap_warehouse`.

  Bell, hofje and warehouse are 107 × ~288 art px, 53.5 world px wide. All
  four are drawn at the band's scale (the bikes match). They replace
  gap_steeg and the earlier hofje, warehouse and bell renders.
- **Kept whole**: `canal_kit.py` (`GAPS`, `keep_colours`) only cuts off the
  strips of the neighbours' own brick fronts at the render's outer edges. It
  keeps the shaded side walls, the alley floor and every colour, and makes
  no pure black. The side walls' columns go to `CanalKit.GAP_SIDES`.
- **Side walls to the neighbours' height**: `KitLandmark` draws a steeg in
  three parts. Each side wall is cut from the top to the height of the kit
  house beside it in the row (`side_heights()`), so a wall never stands up
  above its own house.
- **Not palette-snapped**: `WorldPalette._snap_one` skips the steegjes, like
  the kit rows beside them.
- **Placed** (`tools/scene_edits/2026_12_11_steegjes_redo.py`), each with
  the block after it moved to its right edge:

  | Steeg | Piece | x | Block moved |
  |---|---|---|---|
  | Steeg1 | alley | 10706 | Block50_1 → 10781 |
  | Steeg3 | bell | 11564 | Block70_0 → 11617.5 |
  | Steeg4 | warehouse | 12516 | Block80_1 → 12569.5 |
  | Steeg2 | alley | 13242 | Block90_1 → 13317 |
  | Steeg5 | hofje (with the quay steps in front) | 13718 | Block100_0 → 13771.5 |
  | Steeg6 | bell | 15956 | Block140_0 → 16009.5 |
- **Night**: the set-back houses' windows (found, none narrower than 10 px,
  so flowers and crates don't light up) and each lantern's glass
  (`GAP_LAMPS`) light up.

## 21. Room between the houses, landmarks, factories (2026-12-11, later)

- **The alley house lower.** `gap_alley`'s set-back house loses its two
  upper floors (`canal_kit.py`, `GAP_LOWER`: rows 142–290 out between the
  side walls; the walls stay whole). It now stands well below the row with
  open sky above it, so the steeg reads as a gap, not as one more house.
- **Wider gaps** (SpriteCook, sources `canal_kit_src/steeg_park.png`,
  `steeg_lane.png`, cut by `canal_kit.py` `GAPS`):
  - `gap_park` (404 × 480 art px, 202 world px): a pocket park, a lime tree
    over a bench and a lamp post, a garden wall behind, a railing with a
    gate in front. Drawn at half scale, so doubled with EPX (`GAP_SCALE`,
    `epx()`: crisp, rounded diagonals). Its side walls run up to 480
    (`GAP_TALL`) and are cut to the houses beside them like the steegjes'.
  - `gap_lane` (202 × 480, 101 world px): a little lane with bollards, a
    bike rack, bins, a lantern, and the backs of low houses at its end.
  - Night: the lane's back windows, its lantern and the park's lamp light up
    (`GAP_LAMPS`).
  - Placed (`tools/scene_edits/2026_12_11_wide_gaps.py`), each with the
    block after it moved to its right edge:

    | Gap | Piece | x | Block moved |
    |---|---|---|---|
    | Park1 | park | 10310 | Block50_0 → 10512 |
    | Lane1 | lane | 11116 | Block60_0 → 11217 |
    | Lane2 | lane | 14218 | Block110_0 → 14319 |
    | Park2 | park | 14752 | Block120_0 → 14954 |
- **Landmarks over the roofs** (`Background/CanalLandmarks`, a
  WorldParallax at factor 0.3 between the far skyline and the back row; its
  `Landmarks` child is a `BackdropPieces`). Five pieces from one SpriteCook
  sheet (`canal_kit_src/sky_landmarks.png`, cut and hazed by
  `tools/spritecook/backdrop_pieces.py`): a crowned church tower (x 10420,
  over Park1), the station (8300, the old town), the clock gate tower
  (12150, by the studio), the museum (13560), a new high-rise (16700, the
  flats). Each stands at `base` 212 less its `lift`, so even the low ones
  show over the roofs when the camera zooms out, and in the gaps.
- **Factories by the east motorway** (`Background/PolderFar/Factories`, a
  `BackdropPieces` at half scale, `texel` 0.5): two dirty works with
  chimneys, tanks, a cooling tower and conveyors, standing on the field line
  at x 18980 and 20950. Their painted smoke is topped by puffs from every
  chimney (`BackdropPieces.SMOKE`): blocky discs that swell, drift off with
  the wind and thin out over 9 s. At night they're dark silhouettes against
  the city lights.

