# Gaps round one hundred seventeen

Baseline `9b81786` plus rounds 114 to 116 already
in the VM tree. Micheal 2026-12-22 13:58 EST:
"double check nightmare player XP level scaling,
and probably rivals as well. seems I level fast.
could just be me, though. but, double check for
me? I know what we decided, just want to ensure
it's wired in well."

## Audit: decided law is wired exact

- Player curve 35/45/55/65 and rival curve
  45/35/25/15 by difficulty, start levels
  1/2/3/5, cost to next level is rate times
  current level, cap 10. Difficulty index reads
  Normal/Hard/Hell/Nightmare in that order in
  the matches buttons, meta, and both XP tables.
- Nightmare live start: player level 5, XP 0,
  rate 65; every rival level 5, XP 0, rate 15.
  The start-run difficulty clamp cannot silently
  drop Nightmare once Hell is beaten.
- Thresholds exact both sides: player 324 XP
  stays level 5, the 325th XP levels to 6.
  Rival 74.9 XP stays level 5, 75 levels to 6,
  through the real rival tick.
- Player XP sources, all of them: farm yield 1
  (gold 25), craft 6, animal kill 12, rival kill
  25. No player trickle. Nightmare level costs
  from 5: 325/390/455/520/585, total 2275 to
  level 10. Nothing in the source list pays
  faster than the decided curve reads.
- Rival XP sources: passive trickle 2 XP/s
  alive, farm yield 1 (gold 25), rival kill 25,
  animal kill 12. Nightmare rival costs from 5:
  75/90/105/120/135, total 525 to level 10.
  Named consequence, no number changed: the
  trickle alone pays 540 XP across one 4:30 act,
  so a rival alive the whole first Nightmare act
  maxes on trickle before the act ends, farm and
  kill XP on top. That is the decided 15x curve
  meeting start level 5 and the inherited 2/s
  trickle. Whether rivals should max that fast
  on Nightmare is Micheal's feel call.

## Landed: same-scene restart level carryover

- `_start_run` kept the player's old level when
  run time was above zero, while rivals reset to
  start level and player XP zeroed. A same-scene
  restart after a high-level run started at the
  old level: fast leveling by carryover. The
  normal hub path loads a fresh scene, so this
  was latent, but the start seam now guarantees
  the law on every path.
- Every start lands on the difficulty start
  level with XP 0 and a fresh run clock. The
  duplicate-start guard still protects a live
  run from double taps.

## Proof

- Pin `tests/test_overnight_round117_1219.gd`
  12/12 through the truth gate, red-first on the
  carryover: restart kept level 9 and the old
  clock. Manifest row added.
- Neighbors: rulings 1219 30/30, level cap 10
  95/95. Suite 561/561 exact, boot clean,
  controls 1 green + 6 red; first suite run had
  one flaky failure, rerun green exact. INDEX
  1,637 files triplicated md5-identical.
  Named stale red untouched:
  `test_iris_center_invisible_1219` revived-body
  check fails on brain enabled, twice, unrelated
  to XP or start level.

Phone verdict owed: Nightmare start reads level
5, first level-up lands after real work, and
whether rival maxing inside Act 1 feels right.
