# Control-feel audit (2026-12-14)

What was read and what came out of it, then the three tuning changes made
(each its own commit on `fm/lostcats-feel-audit`). Everything tunable lives in
`resources/profiles/<member>.tres` and `resources/config/*.tres`; no script was
changed by this audit.

## What was inspected

- `scripts/characters/band_member.gd` - the shared controller: horizontal
  accel/decel, trapezoid gravity integration, coyote + buffer, variable jump
  cut, apex hang, corner/ledge correction, fast fall, drop-through, water, wind,
  ropes, wall slide (Joep), crouch, hurt lock.
- `scripts/abilities/` - `member_ability.gd` (shared stamina `pay()`, punch,
  crates, Four + Slap) and the five per-member abilities.
- `resources/profiles/*.tres` (5) and `resources/config/stamina_config.tres`.
- The frequency gun: `ItemData.gun` (`resources/items/freq_gun.tres`),
  `GunHand`, `FreqShot`.
- Vehicles: `resources/config/vehicle_config.tres`, `scripts/world/vehicle.gd`.
- Building interactions: `scripts/levels/door.gd` (keycard, hack, charm,
  flag-gated doors) and the interactable prompts.

## What was found

- The controller is in good shape: the forgiveness kit is all there and the
  gravity integration is frame-rate exact. The weakest numbers were the
  forgiveness margins themselves, not the code.
- **Coyote/buffer and corner correction were only script defaults.** No
  profile set them, although `docs/gdd-review.md` §4 says they are
  "implemented in `resources/profiles/*.tres`". They now are (each profile
  carries every tuned value explicitly, so the Inspector shows them).
- **Corner correction was the smallest margin in the kit**: 3 px ledger /
  4 px ceiling, against a 12 px-wide body and 24 px tiles.
- **Turnaround latency was 2 x accel_time = 0.16 s** (9.6 frames) - the one
  place where the acceleration number is felt twice.
- Apex hang is short by construction (the |vy| < 60 px/s window is 0.06-0.11 s
  depending on the member, and only while jump is held). Left alone: it is a
  subtle garnish, and lengthening it risks floatiness.
- Stamina costs are **not** in `stamina_config.tres` (see follow-ups).

## The three changes (before -> after)

| # | Change | Before | After | Expected feel effect |
|---|---|---|---|---|
| 1 | Corner correction (`ceiling_correction_px`, `ledge_correction_px`) | ceiling 4 px, ledge 3 px | 6 px, 6 px | A near-miss jump or a ceiling-corner clip is binary - the whole arc is lost. 6 px is a quarter tile: it forgives a 5 px miss and still refuses a 10 px one. |
| 2 | Jump forgiveness (`coyote_time`, `jump_buffer`) | 0.10 s / 0.12 s (6 / 7.2 frames) | 0.12 s / 0.15 s (7.2 / 9 frames) | Covers one dropped frame or a Bluetooth pad's latency. Bounded: a jump 9 frames after the ledge or 12 frames before landing still does not fire. |
| 3 | Acceleration (`accel_time`) | 0.08 s (top speed in 4.8 frames; turnaround 0.16 s) | 0.06 s (3.6 frames; turnaround 0.12 s) | Quicker direction changes and standing starts on narrow ledges; deceleration stays 0.06 s, so stopping is unchanged. |

Test evidence per change is in its commit message; the suites touched are
`tests/test_movement_feel.gd` (28 checks now) and
`tests/test_baseline_movement.gd` (14 checks).

## Considered and not changed

- **Apex hang** (`apex_hang_mult` 0.5, `apex_threshold` 60 px/s): the window is
  3.5-6.4 frames at 60 fps. Raising it buys 1-3 frames of hang at the risk of a
  floaty top. Needs hands-on play, not a guess.
- **Fall gravity** (1.8x) and **jump cut** (0.45): both already at the snappy
  end; changing them moves the measured jump distances that level gating
  relies on.
- **Stamina costs** (persuade 10, poke 8, bridge 30, slap 15, stomp 25, boost
  30, hack 0, each x the member's weight): no clear outlier against pools of
  100 (Geoff 60) and regen of 25-35/s. A blind change here would be a guess.
- **Frequency gun** (1 dmg, 0.8 s stun, 420 px/s, 12 tiles, 0.22 s cooldown):
  the 0.22 s auto-fire is on the slow side, but the gun is a convenience
  weapon and its DPS is a balance decision, not a control bug.
- **Vehicles** (`vehicle_config.tres` is empty: bikes 150 px/s, van 295, city
  limit 190, pull 420/240, brake 520): the numbers are coherent for the map's
  scale; no feel bug found.
- **Doors / building interactions**: behaviour and locks, no feel numbers in
  them. No change.

## Follow-ups (noticed, not fixed here)

1. `stamina_config.tres` holds only the per-member pools; the skill costs are
   script defaults in `stamina_config.gd`, though its doc comment calls the
   file "the one place for all stamina numbers". Move the costs into the .tres
   before any stamina balancing.
2. Jay's jump is 2.15 tiles: a 2-tile ledge leaves 0.15 tiles of margin, half
   the 0.3-tile rule of thumb from `gdd-review.md` §3.1. Consider 2.3 - but it
   moves the gating matrix, so it needs a level pass.
3. `MovementProfile.weight` (the enum) is only read by `is_heavy()`;
   wind/shove/stamina actually use `stamina_mult`. Two names for one idea.
4. Exhausted (`try_spend` fails until stamina is back over 20) locks every
   skill for about a second after a full drain. Deliberate, but worth a
   playtest look.
5. The gun's aim uses the same 8-way input as movement; with a stick the
   0.35 deadzone makes diagonals easy to miss. A wider diagonal snap would
   help pad players.
