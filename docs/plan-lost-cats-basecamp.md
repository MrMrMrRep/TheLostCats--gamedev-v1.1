# Plan: the new storyline and Chapter D "The Lost Cats" (basecamp)

_2026-12-13. Sources: the owner's new storyline (chat, 2026-12-13) and
"LostCats_Static_Basecamp_COMPLETE-3.docx" (the basecamp design, version
2026-12-13). This page turns both into work: what changes, what's reused, what
gets built first and how. Phase 1 (Chapter D, the basecamp) is built first,
so it can be played and judged before anything else changes._

---

## 1. The new storyline next to the game as it is

| New chapter | What happens | What exists now | Work |
|---|---|---|---|
| **A: The get-together** | Nikki and Joep arrive by train, pick up Geoff at the International (his flip-flop), walk to the storage (side quest: a supermarket for a beer and a sandwich). Cutscene "Together": Jay cycles in, everyone lights up, the van arrives with the Germ and Geordy (Moods cigar, Monster) | The International level (four members; Geoff at the bar; his flip-flop in the attic). The intro film `WorldIntro` already has Jay cycling in, the bike lock, lighting up, the van with the Drums Motif | Rework The International for **Nikki + Joep only** (its puzzles use Jay's slap and the Germ: redo them with poke, bridge, hack, double jump, boost). Move the intro film to after the walk and add Geoff, Nikki's beer, the Germ's and Geordy's lines. A new start on the map (the station / the International's door). Supermarket side quest (`Vendor` exists) |
| **B: The Gigging Cats** | The keypad hack, then the storage: Geordy parks and gives the **elevator code**, Beth on floor 2 with the key, the instruments to the van, an optional Monster. Drive to **Café De Kater**, Soundcheck Gone Wrong, then the cutscene "The Show": on stage in front of a digital crowd, 8-bit Jaya the Cat music | Keypad `HackPuzzle`, the storage level, Beth, the Monster side quest, the drive, Soundcheck (11 rooms, the encore) | The storage now with **all five** (Geoff is found in A): tune the rooms for five, the goods lift takes Geordy's code instead of a hack. Rename Café De Kat → Café De Kater (to confirm, §6). New cutscene "The Show" after the encore (an 8-bit track needed) |
| **C: Into the Static** | The film; the van crawls in and breaks down; the big door. **Sync Signal becomes "Can we fix it?"**: find the tools, hints that others were here; the last room is a **workshop / weapon depot**, Joep hacks the weapon rack. Cutscene "Escalation": radio warning, the entities grab the cats, Joep shoots, an explosion, black, a beep. Cutscene "Now what?": Joep wakes hurt in front of the door; the van and Geordy are gone. Walk east, find the old village and the van (bonnet up). Set up camp | The film, the Static map, the arrival, Sync Signal (five rooms), the frequency gun lying by the van | Sync Signal: new goal (tools, story hints), a new last room (the depot), the gun moves from the road into the depot rack. Two new cutscenes. The map gets longer to the east (done in Phase 1) |
| **D: The Lost Cats** | The basecamp game (the .docx): Joep alone, day/night, the shield, scavenging, building, Lost Radio Souls, night defence with guns, then one recovery level per cat | — | **Phase 1 now**, the rest in Phase 2 |

---

## 2. Chapter D: what the .docx asks for, and the first slice

The loop: **day** = explore, scavenge, build, recruit; **dusk** = warning;
**night** = Frequency Hunters attack the shield around the Satellite Desk;
**dawn** = they dissolve. Progression: a bigger shield, more buildings, the
Lost Radio Souls, then the band back one by one through puzzle levels.

### Phase 1: the playable slice (built now)

Enough to judge whether the loop is fun with Joep alone, the first nights:

| Part | In Phase 1 | Later |
|---|---|---|
| Start | "Now what?" in short: Joep wakes hurt in front of the door, the van's gone (west), walk east, find the village and the van (bonnet up) → set up camp | The full cutscenes (Phase 3) |
| Day / night | Day → dusk (warning, tones rise) → night (a wave) → dawn. Lengths in `basecamp_config.tres`. The screen dims at night; the shield glows | — |
| The shield | Around the Satellite Desk: HP, regen, radius. Power adds up from the Desk's tier, Antenna Masts, the van radio (Van Bay), Clear Signal Fragments and Sally on broadcast | NPC jobs, Capacitor |
| Resources | Scrap, Wire, Tubes, Clear Signal Fragments. Scrap piles and wrecks to scavenge (E), they refill at dawn; drops from the night's enemies | Fuel / charge, morale |
| Buildings (Kingdom-style fixed plots: walk to one, E builds or upgrades it when you can pay) | Satellite Desk (tiers 0–3), Signal Cot (×2), Antenna Mast (×2, tiers 1–3), Scavenger Bench (tiers 1–2), Signal Lance turret (×2, tiers 1–2, needs Master Relay), Van Bay (tier 1: basic repair, the radio joins the shield) | Broadcast Lounge, Relay Dish, Capacitor, Workshop, Listening Post, Charging Post |
| Plots outside the shield | Can't be built until the radius reaches them (Antennas push it out) | Territory push |
| Night waves | Night 1: a few Static Mites. Night 2: more, and a Frequency Hunter. Night 3: "First Real Hunt" from the .docx (mites, two Hunters from both sides, a Carrier Brute). After that it keeps growing. They come from two rifts, one on each side of the camp | Echo Doubles at night, elites |
| Breach | Shield down: they go for the buildings; a building at 0 HP drops a tier. Joep knocked out: he wakes at the Desk and loses some scrap. No game over | Injured NPCs |
| Fighting | Joep's frequency gun (the .docx's Signal Pistol) and his head-bop; Lances shoot by themselves | More guns, gun upgrades at the Workshop |
| Lost Radio Souls | **Static Sally**, far east in her half-phased booth: Joep's Signal Rewire hack (3×3) stabilises it; she walks to camp, needs a free Cot, then broadcasts (shield regen) | Copper, the Archivist, Boom, Lowband; job assignment |
| HUD | Day number, phase and time left, the four resources, the shield bar, short messages | — |
| Testing | Level selection: "Chapter D: Joep wakes" and "Chapter D: the basecamp (day 1)" | — |

All numbers (costs, HP, regen, radius, wave sizes, day lengths, drops) go in
`resources/config/basecamp_config.tres`, starting from the .docx's tables.

---

## 3. How Kingdom Two Crowns and The Ember Guardian build their maps

Nobody has published a developer write-up on either game's map generation
(searched 2026-12-13). What follows comes from how the games play and from
the descriptions on their wikis and store pages.

**Kingdom Two Crowns**
- **One strip.** The world is a single long horizontal line. The camera only
  pans sideways; you only ever walk left and right.
- **Built outward from the centre.** The town (the campfire) is in the
  middle, and the island grows outward on both sides in a fixed order:
  - near the centre: build plots (walls at set distances, towers and farms
    on fixed spots);
  - further out: forest, which you clear to expand;
  - out by the edges: landmarks (shrines, a hermit, the merchant) and the
    Greed portals that the night waves come from;
  - at the very ends: a cliff portal and a dock.
- **A recipe per island.** Each island in the campaign follows a fixed
  recipe, getting longer and harder, with set portal counts. The details
  inside that recipe change per campaign: exact positions, and which trees
  or ruins stand where.
- **Depth from layers.** Many parallax layers (sky, far hills, forests),
  the play line, a water strip mirroring everything, and foreground grass.
  The colour of the whole picture changes through the day: dusk is warm,
  night is blue and dark.

**The Ember Guardian** (Ratbit Games)
- **Side-on, like Kingdom.** The camp sits around a central flame, and its
  light is the safe zone.
- **The loop.** By day, workers gather and build the camp. At night,
  creature waves attack the light.
- **A run is a set of nights.** Losing a night unlocks upgrades for the
  next try, and surviving five nights unlocks an endless mode.

The light radius is the same idea as our shield bubble. Its "night lost →
upgrade → try again" also fits our soft failure.

**What we take from them, keeping our Static map's look:**
1. **The map stays one strip**, our existing road. The camp goes in the
   middle of a new eastern stretch past the tower, with a rift on each side
   for the night waves (Kingdom's portals) and the far east beyond (Sally's
   booth).
2. **A recipe of zones outward from the camp**, each with its own scatter of
   props. Outward from the camp: the village, the outskirts (scrap fields),
   the rifts, then the wilds. The recipe is in code
   (`scripts/basecamp/static_strip.gd`), not hand-placed. A new zone, a
   longer map, or a later "island" means adding to the recipe.
3. **Seeded scatter instead of a strict repeat.** Our map layers now repeat
   at fixed gaps (`rep`). New layers can scatter: random gaps between a
   minimum and a maximum, slightly different sizes, some mirrored. The
   random choices come from a fixed seed, so every load is the same. That
   hides repetition without changing any of the existing layers or their
   parallax. Added to `StaticScenery` as a layer option (`scatter`).
4. **Light as the safe zone.** At night the screen dims, and the shield
   bubble glows around the Desk.

**Not done:** Kingdom's water mirror and depth fog are already in our map in
their own form (`StaticWater`, the haze bands), so I left them as they are.

---

## 4. Phases

| Phase | What | Needs |
|---|---|---|
| **1. Chapter D slice** (now) | §2's Phase 1 on the extended Static map; the zone recipe and scatter (§3); SpriteCook art for the Desk tiers, buildings, ruins, mites, brute, Sally, the van with its bonnet up; `tests/test_basecamp.gd`; this doc and the others updated | — |
| 2. Chapter D complete | The other buildings and NPCs (Copper, the Archivist, Boom, Lowband) and their jobs; morale; vehicles (bike, motorbike, van, as the Van Bay tiers); more guns and the Workshop's upgrades; the Listening Post; **the four recovery levels** (Geoff: the recursive green room; Nikki: the resonance chamber; Jay: the collapsing bass structure; the Germ: the drum well), each cat back to the camp with a bonus; a save system (needed by now: a basecamp lasts hours) | The owner's verdict on Phase 1 |
| 3. Chapter C rework | Sync Signal as "Can we fix it?" (tools, hints, the depot room with the weapon rack hack); the cutscenes "Escalation" and "Now what?"; the gun moves into the depot | — |
| 4. Chapters A and B rework | The International for Nikki and Joep; the walk to the storage with the supermarket; the "Together" cutscene; the storage for five with the elevator code; Café De Kater; "The Show" cutscene | An 8-bit Jaya the Cat track; the owner's OK on the order |
| 5. Tidy | Title cards per chapter ("The get-together", "The Gigging Cats", "Into the static", "The Lost Cats"); docs; playtest (M11) | — |

---

## 5. How Phase 1 is built

**Status (2026-12-13): built and testable.** Title menu → Level selection →
"The Lost Cats: Joep wakes (map)" (the walk east, from the tower door) or
"The Lost Cats: the camp, day 1" (straight into the camp). What's in:

- Joep wakes alone and hurt by the sealed tower door, with the gun; the van
  and Geordy are gone (walk back west to their spot: "tyre tracks, going
  east"). East past the tower the road goes on; at x 12,080 he finds the
  village and the van (bonnet up, somebody's tools): day 1.
- The camp round the Satellite Desk at x 12,600: 8 build plots plus the Desk
  and the van bay round the van (2 cots, 3 antennas, the bench, 2 lances),
  12 scrap piles from x 11,150 to 26,900, 5 Clear Signal Fragments up to
  x 28,200, rifts at ±1,000 px.
- Day 150 s → dusk 20 s → night 80 s (ends early once every raider is
  down) → dawn 6 s; the night tint (a `CanvasModulate`).
- Building: E at a plot, paid from the stash, only inside the shield's
  reach; antenna T2+ and lances wait for Desk tiers. Breach: buildings
  lose a tier at 0 HP; the Desk at 0 HP loses the night (30% scrap) and
  skips to dawn. Knocked out: 25% scrap, he comes to at the Desk.
- Night 1: 2 + 2 mites; night 2 adds a hunter; night 3 is the doc's "First
  Real Hunt" (mites, hunters, a brute); later nights repeat night 3, 25%
  bigger each.
- Static Sally at her ON AIR booth (x 17,200): rewire the panel (Signal
  Rewire, `sally_booth.tres`); she moves in once a Signal Cot stands and
  broadcasts (+1.5 shield/s).
- Not yet (Phase 2+): Copper, the Archivist, Boom, Lowband and their jobs;
  the Broadcast Lounge, Relay Dish, Capacitor, Workshop, Listening Post,
  Charging Post; more guns and their upgrades; the bike and motorbike; the
  band's recovery levels; saving the camp between sessions (it starts over
  on each load); Morale, Fuel/Charge.

- **Map**: `scenes/world/static_map.tscn` (generator
  `tools/scene_edits/2026_12_11_make_static_map.gd`, updated) grows from
  9,600 to 18,000 px (then to 28,800, 2026-12-13: see "The map's zones"
  below). The tower stays where it was (x 9,360); the new land starts past
  it. Until Chapter D (Game flag `lost_cats`) the map ends at
  the tower as before. The arrival, the van, Geordy and the gun in the road
  stay Chapter C's.
- **Code**: `scripts/basecamp/`:
  - `basecamp.gd`: the clock, resources, the shield, waves, breaches, the
    chapter switch;
  - `build_plot.gd`: a plot and its building, tiers and costs;
  - `scrap_pile.gd`: scavenging;
  - `night_raider.gd`: mites, hunters and brutes on one small state
    machine; hit by `take_hit()` like every enemy, so the gun and Joep's
    head-bop work;
  - `signal_shield.gd`: the bubble;
  - `basecamp_hud.gd`;
  - `static_strip.gd`: the zone recipe;
  - Sally: `LevelNpc` + a `SignalHackPanel` at her booth.
- **Config**: `scripts/resources/basecamp_config.gd` +
  `resources/config/basecamp_config.tres`.
- **Art**: SpriteCook, in the Static's style (Nano Banana 3, "risograph
  poster, 16-bit pixel art", with the Static's style guides). Asset ids go in
  `assets/static/spritecook-assets.json`, sources in `assets/static/src/`,
  composed by `tools/static_art.py` into `assets/static/camp/`.
- **Tests**: `tests/test_basecamp.gd` (50 checks): the chapter switch,
  building and paying, the shield's sums, a night wave against the shield, a
  breach, dawn, Sally's recruitment, fragments, a knockout, the strip's
  zones, the level selection.
- **Art** (done): `tools/static_art.py camp` writes `assets/static/camp/`
  (Desk tiers 0–3, cot, antenna 1–3, bench, lance, van bay, three ruins,
  the fallen dish, four piles, the rift, the tools, HUD icons, and the
  raiders' animation strips); Sally's sheet is `tools/spritecook/sally.py`
  + `tools/build_member_frames.py npc_sally`.

---

## 6. Questions for the owner (they don't block Phase 1)

1. **Café De Kat → Café De Kater**: rename it everywhere?
2. **The order of A and B**: the International comes first now, so Geoff is
   found before the storage. The storage then needs all five, and its puzzles
   change. OK to rework it that way?
3. **"The Show"**: which Jaya the Cat song for the 8-bit version? We'd
   need the track, or permission to make an 8-bit cover.
4. **The basecamp's length**: Kingdom islands take hours. How many nights
   should one test session of Phase 1 last? Default: 3 nights to the First
   Real Hunt, then it keeps going.
5. **Geordy** (.docx §11): found later as a special find, or tied to the
   van's full restoration?

## The map's zones (2026-12-13)

The user: more variety, different zones each with its own design, not one
road underfoot, the water up to the walking surface, far fewer dishes, a
bigger map. Now the whole map, not only the east, is cut into zones
(`StaticStrip.zones()`), each with its own ground strip and backdrop:

| Zone | x | Ground | Backdrop |
|---|---|---|---|
| the causeway | 0–3,400 | asphalt (the old road) | coral peaks, the one dish group by the van, pylons, poles |
| poppy marsh | 3,400–6,600 | red cracked clay | floating rocks, a big pylon, leaning wire poles |
| the eye's shore | 6,600–9,600 | black basalt | the eye in the sea, peaks, the tower |
| far side | 9,600–11,300 | asphalt | poles, pylons |
| village | 11,300–14,100 | red cracked clay | old houses on the ridge, the fallen dish (the camp) |
| dish field | 14,100–16,300 | rust | two dish groups, pylons |
| the booth | 16,300–18,000 | pink cobbles | one big pylon, poles (Sally) |
| salt flats | 18,000–21,800 | pale salt crust | wide and empty, a man by his car far off |
| wire forest | 21,800–25,200 | dark moss | dense wire poles, big pylons |
| drowned town | 25,200–28,800 | slate cobbles | houses half sunk in the sea, a leaning dish |

- Only the sky, the moon, the far ridges and the high hanging rocks run on
  under every zone. The dishes went from a copy every 1,600 px (two layers)
  to five on the whole map (three dish groups, the fallen dish at the camp,
  one leaning in the drowned town).
- The ground is fixed to the world (`StaticScenery` `span`); where two
  zones meet, the eastern one's edge is ragged (2 px rows, ±20 px).
- The water (`MAP_WATER` 238, was 290 under a stone embankment) starts
  right under the ground's front edge; the mirror shows that edge, then the
  band from their feet up (`StaticWater`).
- New piles (scrap, tubes, wire) and two fragments out east of the booth,
  so the new zones are worth the walk.
- The ground strips are cut and recoloured from SpriteCook's existing road,
  cracked earth and embankment stones (`tools/static_art.py ground`), with
  ramps from the Static's palette: SpriteCook's connection needed signing
  in again, so no new drawings were made this round. Zone-specific props
  (salt crystals, reeds, sunken roofs) are the next art to draw there.

