# Skills and abilities (v3, 2026-12-11)

The one place for what each band member can do in a level. Source: the band's
CHARACTERSKILLS doc (2026-12-11). Replaces v2 (one special per member: hack,
lift and throw, rage punch, the bridge, persuade). Code: `scripts/abilities/`
(one `MemberAbility` per member) and `scripts/characters/band_member.gd` (the
moves everyone shares, and Joep's movement extras). Numbers:
`resources/config/stamina_config.tres` and `resources/profiles/<member>.tres`.
Test level: `scenes/levels/abilities_test.tscn` (a station per member, see the
end). Tests: `tests/test_abilities.gd` (52 checks), the frequency gun
`tests/test_freq_gun.gd` (16).

## Controls

| Action | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Walk | arrows / WASD | stick, d-pad | stick |
| Jump (Joep: again in the air) | Space / C | A | JUMP |
| Crouch / crawl (Joep), guard (the Germ) | hold down | down | stick down |
| Climb a rope | up / down on it | up / down | stick |
| A: attack (each member's own) | J / X | X | the member's own: TALK, POKE, SLAP, HACK, HIT |
| B: special (each member's own) | K / Z | Y | SHOW, BRIDGE, SLAP, BOOST, STOMP |
| Play the instrument (just the animation; L again puts it away) | L | RT | INST |
| Door, talk, panel; with nothing near: use the selected item | E | B | E |
| Use item (a beer is drunk, a weapon is swung, the frequency gun drawn / holstered) | R | (B with nothing near) | hold the character box: the inventory, USE |
| Fire the frequency gun (drawn; hold: keeps firing; the arrows aim 8 ways) | J / X | X | the member's A button |
| Next item / give / drop | T / F / V | R3 / LT / — | the inventory |
| Next member | Tab / Q, 1-5 | — | tap a member's card |
| Zoom in / out | + / - | — | the pause menu |

There's no run button in levels any more: each member has one speed. On the
world map Shift still sprints (`BandMapConfig.sprint_factor`); the skills are
for the levels (`BandMember.map_mode`).

## The band

| Key | Member | Role | Power / HP / slots | Weight (stamina x) | Speed (tiles/s) | Jump (tiles) |
|---|---|---|---|---|---|---|
| 1 | **Geoff** (vocals) | persuade, the rare Showstopper, always lost | 2 / 2 / 2 | light (0.80) | 7.6 | 2.5 |
| 2 | **Nikki** (guitar) | long-range poke and the Riff bridge; loud | 3 / 3 / 3 | medium (1.00) | 6.9 | 3.15 |
| 3 | **Jay** (bass) | mid-range slap, walls, plates | 4 / 4 / 4 | heavy (1.20) | 5.9 | 2.2 |
| 4 | **Sexy Joep** (keys) | agile support: double jump, wall jump, crawl, hack, boost | 2 / 2 / 2 | light (0.75) | 7.9 | 3.2 (+ double: ~5.8) |
| 5 | **the Germ** (drums) | short-range tank, guard, floors | 5 / 5 / 5 | heavy (1.25) | 6.2 | 2.5 |

Joep leads at the start. **Power** is what a member can push (crates up to
their Power), hold down (heavy plates: Power 4+) and how hard they hit.
**Slots** is the inventory size. Skills cost stamina times the weight.

## Everyone

| Move | What it does |
|---|---|
| Walk, jump | Celeste-style: coyote time, jump buffer, variable jump height, corner correction |
| Ropes | up / down on a rope climbs it; jump off it |
| Water | x0.5 speed, jumps x0.8 height |
| Wind | pushes by force / weight: the light ones fly further |
| Weapon | R with a weapon selected (the mic stand) swings it |
| Frequency gun | Walk over it: into the holster (on the hip). R with it selected draws it (in the fist) or holsters it. Drawn, A fires instead of the member's own attack (held: every 0.22 s): a teal bolt, 12 tiles, 1 dmg + 0.8 s stun, aimed with the arrows: ahead, up, down, left, right, the four diagonals (nothing held: ahead). It cuts ropes and pins and breaks what a poke breaks; walls stop it. Selecting another item, a respawn or losing it holsters it. Whoever carries it keeps it from scene to scene (Game flag `gun_holder`). For now it lies in the road by the broken-down van on the Static map |
| Beer | R drinks it: +1 HP |
| Parked | a member you switch away from stays where they are: on a plate, in an enemy's way, guarding, holding a bridge, armed |

## Per member

| Member | A (J) | B (K) | Extras |
|---|---|---|---|
| **Geoff** | **Persuade** the nearest person within 3.3 tiles: bouncers, staff, managers; staff-only doors (`Door.charm_lock`). Not rats, not machines, not enemies on the attack | **Showstopper**: hold to charge ("One more chorus—", 0.6 s), release: "EVERYBODY!" Everything within 12 tiles stops: security and roadies become fans, crowds stampede to the bar (`CrowdBlocker`), animals freeze. 1-2 per level: the Level keeps the charges (one fills over 90 s with Geoff around, 45 s boosted) | Everything is cheaper while he's selected (`Game.price()`) |
| **Nikki** | **Poke**: a bolt of feedback, 10 tiles, aimed with the arrows (8 ways); 1 dmg + a flinch. Hits ropes and pins (`pokeable`) | **Riff bridge**: 6 tiles of notes from the front foot (up / down: rises / falls 1 tile), 5 s. Switch away while it's up and he holds the note: it stays until he's selected and moves, pulsing noise every 1.5 s. One at a time; not cast from a bridge ("Need solid ground") | Loud: casts and pokes wake enemies within 8 tiles (`NoisePulse`, walls block it) |
| **Jay** | **Slap**: a wave 3 tiles ahead, 1 dmg + 1.5 s stun; breaks fragile walls, knocks down what hangs on chains (`slappable`) | The same slap on release; hold B and switch away to **arm** him (6 s) | Heavy: holds heavy plates, pushes crates |
| **Sexy Joep** | **Hack**: hold still at a panel, lock, camera or amp (1.7 tiles) for a 1 s channel ("Patching..."); moving or a hit cancels it | **Boost** the nearest bandmate within 3 tiles: 8 s of stronger skills (bridge 9 tiles / 8 s, slap 5 tiles + thick walls, stomp radius 3 + thick floors, Showstopper charges twice as fast) | **Double jump**, **wall slide + wall jump**, **crouch-crawl** through 1-tile vents (only he can). **Head-bop**: landing on a small enemy does 1 dmg and refunds the double jump |
| **the Germ** | **Sticks**: 1.25 tiles ahead, 1 dmg; the 3rd hit of a quick chain does 2 | **Four on the Floor** on release: stuns everything within 1.5 tiles (1 dmg + 2 s) and caves in cracked floors. Hold B and switch away to **arm** him (6 s) | **Guard**: hold down on the ground: hits do 1 less, thrown things bounce off the front. Stays up when you switch away |

### Four + Slap (the combo)

Arm one heavy (hold B, switch away), then fire the other's special next to
them: the armed one goes off by itself in the same frame. Radius 4, 2 dmg +
3 s stun, breaks every wall and floor (thick ones too). Sets the level flag
`combo_done`.

## Gating matrix (for level design)

| Obstacle | Who | How |
|---|---|---|
| 1-tile vent / hatch | Joep | crawl |
| Ledge 3-5 tiles, a shaft | Joep | double jump; wall jumps up a shaft (not wet walls) |
| Ledge 3 tiles | Joep, Nikki | jump |
| Pit wider than a jump | Nikki | Riff bridge (6, boosted 9); held while someone else crosses |
| Glass, fragile wall | Jay | slap (wood: any hit) |
| Thick wall | Jay boosted, or Four + Slap | |
| Cracked floor | the Germ | stomp |
| Thick floor | the Germ boosted, or Four + Slap | |
| Chain / rope holding something | Jay (slap the chain) / Nikki (poke a rope or pin) | |
| Hack panel, electronic lock, camera, amp | Joep | hack (A) |
| Heavy plate, stiff lever, heavy crate | Jay / the Germ | park on it / push |
| Bouncer, sound guy, manager, staff door | Geoff | persuade |
| A crowd, a wave of security | Geoff | Showstopper |
| Thrown bottles | the Germ | guard in front of the others |
| Sleeping enemies | everyone | keep Nikki quiet near them |

## Level props (`scripts/props/`, `scripts/props/soundcheck/`, `scripts/enemies/`)

`SwitchPanel`, `Door` (`locked` + `key_id`, `hack_lock`, `charm_lock`,
`requires_flags`), `Gate` (`open()` / `close()` / `on_plate()`), `Breakable`
(glass, fragile wall, wood, cracked floor, thick wall, thick floor),
`FlightCase`, `Hazard`, `Rat`, `Bouncer`, `Vendor`, `CoinPickup`,
`ItemPickup` (also the frequency gun: `ItemData.gun`, `GunHand`, `FreqShot`, `FreqZap`), `SleepingMember`. The Soundcheck set: `Enemy` (twelve kinds on
one state machine: sleep / patrol / alert / chase / stunned, noise wakes
them), `HazardArea` (spikes, live water, water, KO; can be disabled or drained
by a level flag), `PressurePlate`, `Lift`, `RopeClimb`, `OneWayLedge`,
`CrumbleBlock`, `HangingRamp` + `RampAnchor`, `PokeTarget`, `CrowdBlocker`,
`FuseBox`, `Hatch`, `TimedPlatform`, `WindZone`, `WetWall`, `SteamVent`,
`Spotlight`, `ShadowZone`, `CueMark` + `EncoreGate`, `QuestNpc`,
`QuestAmp`, `QuestCase`.
The Static set (`scripts/props/static/`, [`level-sync-signal.md`](level-sync-signal.md)):
`SignalHackPanel` (Joep only: the Signal Rewire board), `SignalPlatform`,
`FrequencyHunter` (slap knocks back + stuns, persuade looks away,
Showstopper stuns), `EchoDouble` + `EchoSpawner` + `EchoTrapFloor` (stomp),
`CarrierLaser`, `SyncLever`, `SyncLock`, `FrequencyDoor`, `SyncCore`,
`ResidualVoice` (Geoff), `CableLink` (Nikki's sustained bridge),
`StompTrigger` (the Germ's stomp), `MasterSwitch`, `ClearSignalFragment`.
None of them changes a member's abilities.

## The test level

`scenes/levels/abilities_test.tscn` (the practice hall; also in the title
menu's Level selection) is generated by
`tools/scene_edits/2026_12_11_make_practice_hall.gd`. One hall, west to
east: BASICS (pillars, the mic stand, a rat pen) → JOEP (hack panel to a gate,
a 5-tile shelf for the double jump, a low beam to crawl under) → JAY (glass,
a fragile wall, a flight case, a 3-tile ledge) → THE GERM (crates, rats, a
cracked slab with a beer under it, a thick wall for Four + Slap) → NIKKI (a
spiked pit to bridge, a rope to poke that opens a gate) → GEOFF (a rat,
bouncer, security, sound guy, a crowd for the Showstopper, tip jar, bar,
staff door to the green room) → exit.
