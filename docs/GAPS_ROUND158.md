# Round 158: adoption slice five

Baseline f030eb5. Micheal 2026-12-24 authorized
continuing Godot Spike adoption at Rook discretion
until complete. Heightmap, projectile predicate,
cleanse and contact guards. Guard and extraction
ports only, never whole files.

## Landed

- Heightmap build arrays pre-sized and
  index-assigned (verts, normals, colors, uvs,
  indices); values and order identical, mesh
  equality pinned per seed across chunked and
  one-call builds. build_body() returns the
  finished ground body or null while stepping.
  Walkable junk guard: non-finite or
  non-positive step reads done-true instead of
  sizing the grid to int-min and wedging the
  BFS. Explicitly not adopted: async sampling,
  pad bucketing. Pad-final timing and
  height_at_fast invalidation preserved and
  pinned.
- Projectile swept_within predicate extracted
  from the tolerance sweep; caller keeps
  first-hit order, resource and rabbit
  pass-through, structure blocking, Artemis
  arrows, settled 0.5 damage / 1.5 chakram
  tolerance. Nearest-only and opt-in tolerance
  not adopted.
- Cleanse identifier and brain guards: status
  node is a bare child name only, junk
  brain/alive values inert, dead brain stays
  off, living brain wakes. Hardcoded monk and
  chakram keys and the cleanse law untouched.
- Contact gate NaN guard: bad deltas move
  nothing (a NaN delta poisoned every gate to
  NaN and contact hit every frame), junk values
  erase, inf gate stands, NaN interval never
  blocks, inf interval blocks for good.
  ORBITAL_INTERVAL alias and interval law kept.

## Proof

- Pin red first: walkable junk, build_body, and
  swept_within missing. After:
  tests/test_overnight_round158_1219.gd 26/26
  through the truth gate, manifest row exact 26.
- Neighbors: round151 Artemis 13/13 direct
  (pin-runner timing flake, green on rerun),
  round123 cleanse 15/15, round124 10/10,
  bow damage 8/8. Round18 named stale red:
  turret ally, texture row, separation control
  checks fail in untouched systems.
- Full suite 561 PASS exact, floor 561, boot
  clean, truth-gate controls 1 green + 6 red.
- Compliance measured against the real catalog:
  identical 4, diverged-approved 1 (ui_kit),
  diverged-debt 58, game-only-approved 11,
  missing-from-consumer 46. Guard ports do not
  sync files, so debt holds at 58; ratchet
  unchanged, may only fall. Sole catalog red
  stays the UiScale duplicate class, slice six.
- INDEX rebuilt 1,757 files, three copies
  md5-identical. First suite run
  showed one unnamed failure; rerun green
  exact, controls 1 green + 6 red.

## Remaining adoption queue

6. UiScale atomic leaf plus shim pair, only if
   decoupling is wanted.

Phone verdict owed: none by design. Terrain,
arrows, cleanse, and contact intervals read
identical; any feel change is a regression
report, not a tuning call.
