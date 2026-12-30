# Gaps round 161: alignment slice one

Micheal 2026-12-29: ensure Scavenger stays up to date
and aligned while staying its own game; watchdog
redirected to Scavenger alignment. Baseline ae269cb.
Spike audit 2026-12-29: identical 1 (draft),
diverged-approved 15, diverged-debt 49, game-only 11,
unapproved 0, missing-from-consumer 44.

## Synced byte-identical

countdown_ring, fat_scrollbar, game_clock: .gd and
README copied from the clean catalog
(GodotSpike b1d69a3, threedassests 769568c, mirrors
verified identical for all three). These were
identical at round157/160; catalog junk passes moved
since. Diffs audited firsthand with call sites:

- game_clock: entry points take Variant, bool is not
  seconds, string/container seconds land, junk
  deadlines fail closed. Callers pass floats
  (main tick/deadline/ready, hotbar remaining);
  pause law untouched, no tick means frozen.
- countdown_ring: Variant set_left, junk palette
  reads shipped, huge totals cap with fraction kept.
  Palette defaults are the shipped look unchanged.
  Sole caller feeds left over the 5s transition
  total; arc endpoints and holds pinned exact.
- fat_scrollbar: Variant apply/wrap, junk width
  reads shipped 48 and clamps, junk opts read
  shipped, wrap refuses parented content unmoved.
  WIDTH 48, GUTTER 56, colors, corner 12, margin 6
  all unchanged. Callers: main panel, settings,
  bindings, gamepad, touch, hub, farm, matches,
  ui_kit themed apply at token width 48.

No catalog default changed shipped behavior, so no
caller or adapter was needed. Approved tweaks,
game-only addons, and unused catalog tools stayed
out. One wording change rides the sync: the
fat_scrollbar README now describes the clean screens
instead of listing Scavenger wiring; identical means
identical, flagged here plainly.

## Manifest and ratchet truth

Manifest identical claims for shop_assist,
skyhook_toolkit, talk_bubble, title_border, and
atomic_json were stale: catalog moved, checker
measures them diverged. Reclassified diverged-debt
with exact reasons, re-sync queued in later slices.
catalog_commit 769568c, catalog_mirror_commit
b1d69a3, audited round161.

Measured debt: audit 49, slice lands 3, checker now
identical 4, diverged-approved 15, diverged-debt 46,
game-only-approved 11, unapproved 0, missing 44.
Ratchet set at measured 46 in
tests/compliance_debt.txt with the catalog-move note
written in the file: the rise from the stale 41 is
catalog movement re-measured, never new consumer
drift, and the ratchet may only fall from 46.

## Proof

Red first: pin 17 PASS / 3 FAIL, settled neighbors
green, the three junk entry-point gates red (typed
params script-error on junk and abort the caller,
proven live before gating the junk blocks). After:
tests/test_overnight_round161_1219.gd 42/42 truth
gate, manifest row exact 42, .uid pair present.

Neighbors green: fat_scrollbar 14/14, round157
26/26, game_clock_pause 11/11, countdown_build
8/8, countdown_gate 5/5, round156 29/29. Named
stale red: test_countdown_input 10 PASS / 1 FAIL,
string pin for brain disable text in
transition_toolkit, untouched by this slice.

Full suite and INDEX in the round report. No surface
moved by design, defaults pinned identical, so no
new shot; eyes ride the next phone playtest.

Phone verdict owed: transition countdown arc, fat
bars on panels and settings, cooldowns frozen in
pause, all unchanged in hand.
