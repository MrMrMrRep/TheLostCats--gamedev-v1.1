# Skills and abilities (v2, 2026-10-28)

The one place for what each band member can do in a level. Replaces the M6 set
(Joep's climb, Nikki's double jump and hover, The Germ's shield). Code:
`scripts/abilities/` (one `MemberAbility` per member) and
`scripts/characters/band_member.gd` (the moves everyone shares). Numbers:
`resources/config/stamina_config.tres` and `resources/profiles/<member>.tres`.
Test level: `scenes/levels/abilities_test.tscn` (a station per member, see the
end). Tests: `tests/test_abilities.gd` (69 checks).

## Controls

| Action | Keyboard | Gamepad | Touch |
|---|---|---|---|
| Walk | arrows / WASD | stick, d-pad | stick |
| Run | hold Shift | L3 | push the stick all the way |
| Crouch | hold down | down | stick down |
| Jump | Space / C | A | JUMP |
| Punch (swings a weapon if one is selected) | J / X | X | PUNCH |
| Special skill (each member has one) | K / Z | Y | the member's own: HACK, LIFT, RAGE, BRIDGE, TALK |
| Play the instrument (just the animation; L again puts it away) | L | RT | PLAY |
| Door, talk, hack panel; with nothing near: use the selected item | E | B | E (on the map named for what's in reach: TALK, ENTER, OPEN, DRIVE, RIDE) |
| Use item (a beer is drunk) | R | (B with nothing near) | hold the character box: the inventory, USE |
| Next item / give / drop | T / F / V | R3 / LT / — | the inventory: tap a slot, GIVE / DROP |
| Next member | Tab / Q, 1-5 | — | tap the character box (in a level: tap a member's card) |
| Zoom in / out (55% to 145%) | + / - | — | the pause menu: Zoom in / Zoom out |

The phone pad only shows the buttons that do something there (`TouchPad.set_context`):
in a level JUMP, PUNCH, the two skills, E, GATHER and pause; on the world map JUMP, E
and pause; in the van PARK (at a P sign) and RADIO; on the bikes OFF.

On the world map only walking (Shift sprints) and jumping work: the skills are
for the levels (`BandMember.map_mode`).

## Everyone

| Move | What it does | Numbers |
|---|---|---|
| Walk | the member's own speed (profile `run_speed_tiles`) | Joep 7.5, Nikki 8.5, others 5.5 tiles/s |
| Run | hold Shift: 1.35x faster, longer jumps | 12 stamina/s on the ground; not while exhausted |
| Crouch | hold down on the ground: half height (14 px), 0.45x speed. Fits under 1-tile gaps; stays down while something is overhead | |
| Wall-slide | push into a wall while falling: slide at 40 px/s | no wall jump |
| Punch | knocks rats back (stunned). Breaks nothing | 22 px reach, 0.35 s |
| Punch with a weapon | the selected item has `weapon` (the mic stand): longer reach, knocks rats out | mic stand 40 px |
| Standing still | they breathe (idle); now and then (every 12-30 s) a sip or a smoke for a few seconds (`BandMember.SNACK_EVERY`, `SNACK_LENGTH`); after a minute the instrument comes out and they play until they move (`BandMember.FIDGET_TIME`). On the world map the band lines up instead, Nikki, Joep, the Germ, Geoff, Jay from left to right, and they all start playing together (`BandMapConfig.jam_after`, `jam_order`) | 60 s |
| Beer | R drinks it: +1 HP for anyone. Joep: quick for 5 s. Nikki: heals members within 2 tiles too | |

Every member has **one** special skill (K). The instrument skills (shockwave,
slap bass, Drumbeat Master, the grapple, the bubble gun) are gone for now; L
only gets the instrument out and plays it (it may come back later). Skills
cost stamina ("Too tired"); Nikki's bridge needs a moment between uses ("Not
yet..."). Everyone has a stamina pool; Geoff's is smaller (60).

## Per member

| Member | The skill (K) |
|---|---|
| **Joep** (keys) | **Hack** the nearest electrical thing within 40 px: hack panels, electronic door locks (`Door.hack_lock`), security cameras, amps. A **wall plug** wired to a device reaches it through the wall (cameras up high: hack the plug outside their view). (E on a hack panel works too.) |
| **Jay** (bass) | **Lift and throw**: next to a flight case he lifts it over his head (0.7x speed, 20 stamina/s, dropped when he runs out or gets hit); K again throws it ~4 tiles. Next to a member: throws them ~4.3 tiles up. Pushes cases by walking into them |
| **The Germ** (drums) | **Rage punch** (30): charges ~4.5 tiles on fire, straight through rats (knocked out), wooden crates, glass and fragile walls; ends in a shockwave that stuns rats around him. People stop the charge. In the air: a **slam** straight down (cracked floors) |
| **Nikki** (guitar) | **Temporary bridge** (50): a bridge of notes straight ahead (7 tiles), or with up held a **ramp** rising 5 tiles. One-way platforms the whole band can use; they fade after 8 s (`NoteBridge`) |
| **Geoff** (vocals) | **Persuade** (15): talks the nearest person within 80 px out of the way (bouncers, sound guy, security, bartenders, early-bird fans, managers) and opens staff-only doors (`Door.charm_lock`). Not rats ("Can't charm a rat"), not machines. E up close works too. **While Geoff is selected everything is 30% cheaper** (`Game.price()`) |

## Gating matrix (for level design)

| Obstacle | Who | How |
|---|---|---|
| 1-tile-high gap | everyone | crouch |
| Wooden crates, cracked floor | The Germ | rage punch / slam |
| Glass, fragile wall | The Germ | rage punch |
| Hack panel, electronic lock, camera, amp | Joep | hack (K); out of reach: its wall plug |
| Security camera (shuts its gate when it sees you) | Joep | hack its wall plug from outside its view |
| Ledge 2 tiles | Jay (2.3), Joep/Nikki (3.3) jump; others need a step | Jay lifts/pushes a flight case there |
| Ledge 4 tiles | nobody alone | Jay throws someone; Nikki's ramp (5 tiles) |
| Pit wider than a running jump | Nikki | her bridge takes everyone |
| Gate with a lever up high | Jay | throws someone up to the lever |
| Bouncer, sound guy, manager | Geoff | charm |
| Security, fans | Geoff | charm |
| Staff-only door | Geoff | charm |
| Spikes on the way | Jay / Nikki | a flight case over them, or a note bridge |

## Level props (`scripts/props/`, `scripts/enemies/`)

`SwitchPanel` (lever / hack panel), `Door` (`locked` + `key_id`, `hack_lock`,
`charm_lock`), `Gate` (`open()` / `close()` / `trigger()`), `MovingPlatform` (`travel`, `period`), `SecurityCamera` (`view`,
`facing`, `targets` it shuts), `Amp`, `WallPlug` (`target`),
`Breakable` (glass / fragile wall / wood / cracked floor), `FlightCase`,
`Hazard` (spikes / electric), `Rat`, `Bouncer` (any person: `role`, `refusal`,
`agreement`, `distractible`), `Vendor` (`item`, `base_price`), `CoinPickup`,
`ItemPickup`, `SleepingMember` (a member waiting somewhere: `wake_item`,
`take_item`, `idle_line`).

## The test level

`scenes/levels/abilities_test.tscn` (behind the studio door and the storage
gate on the map) is generated by
`tools/scene_edits/2026_10_28_make_abilities_test.gd`, then edited by hand. One
hall, west to east: BASICS (crouch beam, mic stand, rat pen) → JOEP (wall plug
to the panel that kills the electric floor, a camera with its own wall plug,
an amp) → JAY (glass wall for The Germ, flight case, 2-tile ledge with spikes, a
throw shelf) → THE GERM (crates, cracked slab, rats, a lever gate, a
moving platform over a pit) → NIKKI (8-tile pit, 5-tile wall) →
GEOFF (bouncer, security, sound guy, tip jar, bar, staff door to
the green room) → exit to the map.
