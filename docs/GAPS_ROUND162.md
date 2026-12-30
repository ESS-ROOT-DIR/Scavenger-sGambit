# Gaps round 162: alignment slice two

Micheal 2026-12-29: ensure Scavenger stays up to date
and aligned while staying its own game; watchdog
redirected to Scavenger alignment. Baseline d11cba9.
Slice one landed countdown_ring, fat_scrollbar,
game_clock at debt 46.

## Synced byte-identical

skyhook_toolkit, talk_bubble, title_border: .gd and
README copied from the clean catalog
(GodotSpike b1d69a3, threedassests 769568c, mirrors
verified identical for all three). These were
identical at round160; catalog junk passes moved
since. Diffs audited firsthand with call sites:

- skyhook_toolkit: entry points take Variant, bool
  is not yaw/range/cone/standoff/height, string and
  container shapes land, junk friend returns still
  never spare. Defaults MIN_RANGE 2.5, MAX_RANGE
  18, CONE_DOT 0.5, PULL_TIME 0.6 unchanged.
  Callers: main Zephyr Skyhook pick_target with
  player position, facing yaw, foe candidates, and
  friend callable; anchor_for standoff 1.2 height
  0.5; player PULL_TIME. Pulls Zephyr TO the foe,
  foe unmoved, pinned exact.
- talk_bubble: entry points take Variant, null rng
  reads a shipped runic line, null host builds
  null, junk height shipped/clamped, junk or empty
  text never shows, junk clock hides. LIFE_SEC 2.2,
  POP_SEC 0.18, FADE_SEC 0.45, weights, emoji pools,
  bubble shape and label unchanged. Caller: main
  rival talk bubbles build/show_content/roll_content/
  tick. Companion Orby talk rides the companions
  toolkit, untouched by this sync.
- title_border: vars are Variant so sanitize sees
  junk before engine conversion, string/container
  inset and array/dict palette colors land, bool is
  not a number, junk inset/palette read shipped.
  Inset 28 and all nine palette colors unchanged.
  Callers: title, hub, matches, and loading cover
  add it full-rect with no palette overrides.

No catalog default changed shipped behavior, so no
caller or adapter was needed. Approved tweaks,
game-only addons, and unused catalog tools stayed
out.

## Title eyes, pinned screen

docs/shots/round162_title.png at 2400x1080 before
and after the sync, enlarged and read: vine and gem
border, gold frame, corner gems, menu, footer, and
build number all in place. Before and after files
are byte-identical, zero differing pixels of
2,592,000. No visual drift shipped, quiet or
otherwise.

## Manifest and ratchet truth

Manifest: skyhook_toolkit, talk_bubble, and
title_border identical with exact reasons,
vendored_from b1d69a3, audited round162. Checker
against the real catalog measures identical 7,
diverged-approved 15, diverged-debt 43,
game-only-approved 11, unapproved 0, missing 44.
Ratchet lowered 46 to the measured 43 in
tests/compliance_debt.txt, may only fall.

## Proof

Red first: pin 16 PASS / 3 FAIL, settled neighbors
green, the three junk entry-point gates red (typed
params script-error on junk and abort the caller).
After: tests/test_overnight_round162_1219.gd 33/33
truth gate, manifest row exact 33 plus shot row,
.uid pairs present.

Neighbors green: round9 skyhook 18/18, round27
27/27, round129 title 9/9, round161 42/42. Named
stale red: round41 59 PASS / 1 FAIL, watering pour
tilt deeper than lift, untouched by this slice;
every talk bubble check in it passes.

Full suite 561 PASS exact / floor 561 / boot clean
on rerun, controls 1 green + 6 red, compliance
gate green. First run showed failures: 1 with no
named FAIL line, the same flake shape as rounds
148/158/159; rerun green exact. INDEX rebuilt
triplicated, count in the round report.

Phone verdict owed: title screen border unchanged
in hand, Zephyr Skyhook pull to foe, rival talk
bubbles pop/hold/fade, all unchanged in hand.
