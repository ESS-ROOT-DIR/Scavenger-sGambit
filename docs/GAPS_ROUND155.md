# Round 155: adoption slice two, junk-input guards

Baseline cfe3054. Micheal 2026-12-24 authorized
continuing Godot Spike adoption at Rook discretion
until complete. Guards only, never whole Spike
files: settled Scavenger behavior stays Scavenger's.

## Holes closed, measured red first

Pin red before fixes: 12 PASS / 18 FAIL.

- status_effects: negative dps healed (50 to 55,
  no max clamp), NaN and inf dps zeroed health
  and granted kill credit, blank kind ticked,
  inf duration stacked forever. Now the valid
  gate refuses blank kind, negative/NaN/inf dps,
  non-positive/NaN/inf duration, cap under 1,
  before any mutation, so a junk reapply changes
  nothing, credit included. Zero dps slow-only
  entries stay legal and credit nobody. Credit
  and fan-bats reads skip junk dps, tick delta
  junk moves nothing, pre-poisoned entries drop
  in compaction instead of healing.
- stun_gate: NaN duration returned true and
  poisoned the ICD clock, inf duration wrote
  inf/inf permanent lock, inf ICD meta refused
  forever, junk tick delta poisoned or extended
  the window, null tick crashed. Now finite
  duration only, junk meta clocks read zero and
  self-heal on next apply, bad deltas move
  nothing. Ascension immunity, one stun plus 2s
  freedom ICD, and the player shadow-step direct
  path are untouched.
- slow_toolkit: NaN/inf seconds stamped permanent
  or stale slows, NaN amount reached the slot,
  zero amount stamped an empty slot and a longer
  zero slow erased a live freeze, junk stacking
  restamp erased live trap/fire slots, NaN tick
  delta made stacking slows permanent. Now
  finite positive seconds and amount only, junk
  metadata reads zero, bad delta advances nothing
  but still reads, junk vines_time falls back to
  settled 5s, beam amount caps at settled 25%.
  Ascension immunity, beam decay, vines grade,
  and trap/disengage/fire stacking math are
  untouched. Kind whitelist stays Scavenger's;
  the catalog registry was not ported.

## Proof

- tests/test_overnight_round155_1219.gd pin
  30/30 through the truth gate, manifest row at
  exact 30. Junk refusals pinned beside settled
  neighbors in the same pin.
- Neighbors: round150 27/27, round123 15/15,
  round124 10/10, round125 8/8, atlas sword slow
  stacks 8/8, bleed kill scoreboard 18/18.
- Named stale red: test_atlas_stun_1219 fails
  3 checks (rival archetype reads shield, bash
  checks stage against a non-Atlas rival). Count
  varied between runs, unrelated to guard files,
  not fixed in this slice.
- Full suite 561 PASS exact, floor 561, boot
  clean, truth-gate controls 1 green + 6 red.
- Compliance: debt unchanged at measured 61,
  ratchet holds, manifest untouched. Catalog
  check still names the UiScale duplicate class
  red from round154; atomic leaf plus shim is
  its own later slice.
- INDEX rebuilt, three copies md5-identical.

## Remaining adoption queue

3. Free safe syncs: game_clock NaN deadline
   (note: game_clock tick already junk-guards;
   deadline inf is the open edge), draft junk
   guards, countdown_ring endpoints, hotbar
   inset clamp, beam pips guards, procgen done
   latch.
4. Fat leaves, then ui_kit honesty, then pause
   and panel fat bars. Creator and pause eyes.
5. Heightmap pre-size, projectile swept
   predicate, cleanse and contact guards, when
   touching those systems.
6. UiScale atomic leaf plus shim pair, only if
   decoupling is wanted.

Phone verdict owed: none player-facing by
design; junk inputs have no legit phone path.
Settled feel rides the next normal playtest.
