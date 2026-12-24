# Round 159: adoption slice six, queue closed

Baseline 1410b4d. Micheal 2026-12-24 authorized
continuing Godot Spike adoption at Rook discretion
until complete. UiScale atomic leaf plus shim
pair, the final queued slice. No leaf-alone copy.

## Landed

- Leaf addon addons/ui_scale/ synced
  byte-identical from catalog 8368daf:
  ui_scale.gd, its .uid, README. The leaf owns
  the only class_name UiScale in the consumer.
- addons/ui/ui_scale.gd replaced with the
  catalog compatibility shim extending the leaf,
  no class_name of its own. Consumer shim .uid
  kept, so existing references stand.
- Consumer-vs-catalog UiScale duplicate
  resolved. Exactly one class_name UiScale,
  owned by the leaf, pinned by tree scan.
- Settled law preserved: factor portrait 1x,
  landscape 2x, square 1x; layout_factor 720
  short side clamped 0.55 to 1.6. Catalog
  caller params base/lo/hi ride at shipped
  defaults, junk base guarded. Every call site
  unchanged: main menu, pause, death screen,
  settings, bindings, touch layout, safe-area
  cluster, touch controls. Geometry values
  pinned identical through safe-area and touch
  scale_for.
- First open after pull reimports: the global
  script class cache must move UiScale from
  addons/ui to addons/ui_scale. Headless proof
  regenerated the cache and the pin went green;
  a stale cache reads as class hides a global
  script class until reimport.

## Proof

- Pin red first: 11 PASS / 7 FAIL, leaf
  missing, class owned by ui shim path, params
  and manifest absent. After:
  tests/test_overnight_round159_1219.gd 18/18
  through the truth gate, manifest row exact 18.
- Neighbors: round94 9/9, round157 26/26,
  touch layout 49/49. Safe-area cluster pin
  runs 38 PASS / 0 FAIL against a stale
  manifest expectation of 62, named stale red
  in untouched counting; geometry checks all
  pass and scale values are pinned in round159.
- Full suite 561 PASS exact, floor 561, boot
  clean, truth-gate controls 1 green + 6 red.
  First run showed one unnamed failure; rerun
  green exact, same flake shape as rounds
  148 and 158.
- Compliance measured against the real catalog:
  identical 5, diverged-approved 1 (ui_kit),
  diverged-debt 58, game-only-approved 11,
  game-only-unapproved 0,
  missing-from-consumer 45, no duplicate class.
  Debt holds at the 58 ratchet; ui_scale synced
  identical without touching the ui addon debt.
- INDEX rebuilt, three copies md5-identical.

## Adoption queue closed, honest remainder

Slices one through six landed: compliance
re-audit and ratchet, status/stun/slow guards,
safe syncs, fat leaves and ui_kit honesty,
heightmap/projectile/cleanse/contact guards,
UiScale leaf plus shim. The queued adoption
list is complete.

Diverged-debt is 58, not zero. Those addons
still diverge from catalog and each needs a
future sync or a diverged-approved reason with
exact wording when its system is touched.
Catalog-only addons sit at 45, info only.
Nothing here claims the debt away.

Phone verdict owed: first open reimport clean,
then creator, pause, and HUD look unchanged.
Any geometry move is a regression report.
