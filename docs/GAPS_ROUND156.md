# Round 156: adoption slice three, free safe syncs

Baseline bcbf67b. Micheal 2026-12-24 authorized
continuing Godot Spike adoption at Rook discretion
until complete. Guards and deltas only, never whole
Spike files where settled behavior differs: defaults,
visuals, countdown law, hotbar consumable sweep
read, beam stack law, and procgen scatter/no_ground
stay Scavenger's.

## Holes closed, measured red first

Pin red before fixes: 12 PASS / 17 FAIL.

- game_clock: NaN deadline read ready instantly
  with zero remaining, and a huge finite tick could
  overflow now() to inf. Now NaN duration fails
  closed as an infinite deadline, NaN remaining is
  inf agreeing with ready(NAN) false, inf deadline
  never ready, negative still clamps to now, and
  tick refuses overflow. Pause law untouched.
- draft: null rng crashed, junk pool entries voided
  the roll, junk weight or rarity multiplier rigged
  or banned entries, inf weight made picks
  deterministic, junk affix rows crashed and a
  reversed range rolled outside itself. Now junk
  entries and rows skip, junk weight/multiplier
  reads 1.0, zero or negative still bans, effective
  weight caps finite at 1e12, null rng rolls
  nothing, affix ranges must be finite and reversed
  ranges swap. Seeded distinct picks unchanged.
- countdown_ring: the redraw threshold ate the
  final drain to empty and the refill to full, and
  a NaN/inf total snapped the arc. Now endpoints
  always land exact, junk feeds hold the last
  honest arc, total changes redraw, and whole
  second ticks cap at 120 so a junk huge total
  cannot loop the draw. Palette and arc look
  unchanged; transition countdown law untouched.
- hotbar: negative, NaN, or inf safe insets fed
  layout math raw. Now they clamp to 0, valid
  insets preserve exact, zero insets reproduce
  authored geometry, and safe_insets() reads them
  back. Consumable-only cooldown sweep read
  untouched; no all-slot sweep adopted.
- beam_stack_pips: a NaN position poisoned the
  transform and junk process deltas moved or froze
  the hold. Now non-finite positions refuse and
  junk deltas move nothing. Shipped pip color,
  five cap, 0.3s hold, and stack law unchanged;
  Spike color change not adopted.
- procgen: a late build_step after finishing
  re-ran trees and appended scatter again. Now a
  done latch makes late calls done, not a second
  build, on both the final trees path and the
  no_ground path. defer_ground not adopted;
  scatter and no_ground behavior unchanged.

## Proof

- tests/test_overnight_round156_1219.gd pin
  29/29 through the truth gate, manifest row at
  exact 29. Junk refusals pinned beside settled
  neighbors in the same pin.
- Neighbors: game clock pause 11/11, game clock
  truth 8/8, countdown build 8/8, countdown gate
  5/5, round13 15/15, round23 26/26, transition
  chunking 22/22.
- Named reds in untouched paths: hotbar slot4
  minimum1 poke, relic draft toolkit swap panel
  rows, laser beam side-foe damage. None reads
  the guard deltas in this slice.
- Full suite 561 PASS exact, floor 561, boot
  clean, truth-gate controls 1 green + 6 red.
- Compliance: draft synced byte-identical,
  measured debt fell 61 to 60, ratchet lowered to
  60, manifest draft row now identical. Catalog
  check still names the UiScale duplicate class
  red from round154; atomic leaf plus shim is
  its own later slice.
- INDEX rebuilt 1,747 files, three copies
  md5-identical 1df17fb8.

## Remaining adoption queue

4. Fat leaves, then ui_kit honesty, then pause
   and panel fat bars. Creator and pause eyes.
5. Heightmap pre-size, projectile swept
   predicate, cleanse and contact guards, when
   touching those systems.
6. UiScale atomic leaf plus shim pair, only if
   decoupling is wanted.

Phone verdict owed: none player-facing by
design; junk inputs have no legit phone path and
defaults/visuals are unchanged. Settled feel rides
the next normal playtest.
