# Gaps round 174: alignment slice fourteen

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline 107d9de. Slices one to thirteen landed
at debt 17. This slice is duplicate invented
tools cleanse, fishing_pose, blink_toolkit.
All three synced byte-identical from clean
b1d69a3 (mirrors verified identical), plugin
shells gained. Shipped API, numbers, and feel
preserved through named adapters outside the
synced files; no diverged-approved needed.

## Synced, shipped law exact

- cleanse: Atlas heroic leap clears CC only,
  DoTs keep ticking and the sword-bleed slow
  unpublishes; Vesta Ascension and Merlin/Koda
  blink clear CC and all DoTs; Lilith/Nyx dash
  vanish sheds DoTs only, CC stays. Living
  brain wakes, dead brain stays off. Adapter:
  main and rival_class_abilities pass
  CLEANSE_CC_TIMERS (monk_kick_slow_left,
  monk_melee_slow_left) and CLEANSE_CC_ARRAYS
  (chakram_slow_stacks) to clear_cc; those keys
  were hardcoded in the consumer copy and are
  this game's CC, named at the call sites.
  Catalog junk guards land: junk body reads
  false, dots counts only as explicit bool,
  wrong-arity clear_all/clear_slow seams are
  inert without aborting the brain wake,
  padded and StringName keys land.
- fishing_pose: catalog defaults are the
  shipped numbers exact, grips 0.38 right end
  and -0.05 left at the reel, reel -0.05, spin
  speed 9, crank radius 0.055 close to the
  reel. Left hand cranks, right hand holds the
  butt tucked, clear() hands arms back to
  locomotion. Farm call site unchanged, no
  adapter tuning. Catalog junk guards land:
  junk player/pole/state returns empty, NaN
  spin and delta stay finite.
- blink_toolkit: footprint radius 4.0 shipped
  exact. Merlin/Koda phase through structures
  and never land inside one (resolve extends
  to clear ground); Hyperion/Sol cannot cross
  a footprint, destination inside or segment
  crossing cancels, landing beside lands,
  starting inside escapes. Solid resolve stops
  at the footprint face. Adapter: callers pass
  an explicit can_phase bool to dest (main
  passes class is not starfall, rival Sol
  passes false) where the consumer copy took
  the class id. Resolve signature unchanged.
  Press-through-CC and the blink ghost live
  game-side and did not move. Catalog junk
  guards land: junk distance stays finite,
  junk anchors skipped while a real anchor
  still blocks, phase counts only as explicit
  bool.
- Neighbor pins moved to catalog shapes with
  the same assertions: batch61 and round13
  dest bools, round158 cleanse adapter keys,
  round40/41 fishing instance defaults.

## Eyes

Fishing pose before and after at 1280x720,
synthetic angler reeling, enlarged crop read:
right hand on the butt, left hand at the reel,
pole tucked right. Before and after are
md5-identical (0ba9d058), zero differing
pixels, grip and spin values identical to the
digit. docs/shots/round174_fishing_before.png
and docs/shots/round174_fishing_after.png.

## Proof

Red first: pin 17 PASS / 13 FAIL (settled
cleanse law, fishing grips and crank, blink
phase/block/escape/resolve green; catalog
defaults, junk guards, plugin shells, manifest
red). After: test_overnight_round174_1219
30/30 truth gate, manifest row exact 30 plus
shot row, .uid and .import pairs present.
Neighbors green: batch61 blink 6/6, round13
15/15, round158 26/26, round52 41/41,
round123 15/15, round150 27/27. Named stale
reds in untouched paths: round40 recipe and
center checks 4 FAIL with fishing pose checks
passing inside, round41 watering pour tilt
1 FAIL with left-hand-reels passing inside.
Full suite 561 PASS exact / floor 561 / boot
clean, truth-gate controls 1 green + 6 red.
INDEX 1,855 files rebuilt triplicated, three
copies md5-identical (8385eec6).
Compliance checker measured debt 17 to 14,
identical 27, diverged-approved 24,
game-only-approved 11, unapproved 0, missing
44. Ratchet lowered to 14, may only fall.
No tracked files deleted this slice.

Phone verdict owed: cleanse escapes (Atlas
leap sheds CC, Ascension and Merlin blink shed
everything, Lilith vanish keeps CC), fishing
pose and left-hand crank in hand, blink feel
and ghost (Merlin through structures, Hyperion
blocked, beside a hut lands). Nothing closes
on tree alone.
