# Gaps round one hundred eighteen

Baseline `9b81786` plus rounds 114 to 117
already in the VM tree. Micheal 2026-12-22
14:07 EST: "need a lock icon button with a
decorations icon on the farm so we don't
accidentally move our premium decorations unless
we want to, probably top left just a pop-up that
you can click on (not intrusive), when you walk
in your house."

## Landed

- Decorations are locked by default
  (`meta.premium_decor_locked`, shaping
  interpretation named: protection is on the
  moment he pulls, no trip to the house needed
  to arm it). State persists save/load and
  survives New Game wipe with the decorations
  it guards.
- The button pops up only inside the house
  (same inside check the camera uses), top
  left under the status panel, 84x64 fat
  target: painted gold lock icon plus the
  lantern decorations icon, gold border while
  locked, sage and dimmed while unlocked.
  Hidden outside the house, hidden with no
  decorations owned, hidden while a panel or
  the PC is open. Not intrusive.
- Tap toggles and saves at once, with a plain
  message either way. Relocking drops any live
  selection and place bar.
- While locked, a tap on a decoration claims
  the finger, picks nothing up, and says it is
  locked and to unlock in the house. Drag and
  turn refuse while locked too, so no path
  moves a decoration by accident.
- Shop buy line reads the lock: locked says
  unlock in your house to move it, unlocked
  says touch it to move and turn it.
- Round 107 pin moved to current law: it
  unlocks before its touch-place checks, same
  count.

## Proof

- Pin `tests/test_overnight_round118_1219.gd`
  13/13 through the truth gate, red-first
  9 FAIL (no lock state, no button, tap picked
  the lantern straight up). Manifest rows
  added for pin and shot tool.
- Neighbor round 107 decorations 13/13.
- Eyes viewed enlarged:
  `docs/shots/round118_decor_lock.png`, button
  under the status panel inside the house,
  gold lock and lantern read clean.

Phone verdict owed: button pop-up feel walking
in and out of the house, tap target reach, and
whether locked-by-default is the right call or
he wants it to start unlocked.
