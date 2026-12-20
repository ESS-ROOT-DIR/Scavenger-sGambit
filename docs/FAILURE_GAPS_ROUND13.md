# Failure OPEN Gaps, Round Thirteen

Overnight round thirteen, 2026-12-19. Method: three
read-only audits verified every FAILURE_LOG OPEN
entry (SG1-SG8) plus diagnostic-1218 P2s against
live callers, after rounds 10-12. Most OPEN claims
are stale-fixed, superseded, phone-verdict-pending,
or Micheal-call; genuine headless gaps fixed here.
Nothing closes on tree alone; phone verdicts owed.

## Fixed this round

- SG8-24 residual: rival class anim flavor was dead.
  limb_anim reads body.class_id; rivals only stamped
  archetype meta, so Pantheon lean/swing/bounce was
  always empty for rivals. class_id now stamped in
  rival setup, mirror, and brain wiring.
- SG1-128: monk crafted fist tiers were a forced
  downgrade. Bare fists 3 dmg x3 scale = 9/swing,
  gloves 5, knuckles 8 at scale 1. Bonus now tapers
  by tier in class_weapons (monk_fist_bonus):
  9 < 10 < 12 < 15 per swing. Tier values shaping
  for Micheal's hands. Rival Jin gets no fist bonus
  today; parity there is a balance call, not guessed.
- SG3-10: plot beds buried feet. Bed was mesh-only;
  now BedCollision static top at soil top (0.33),
  and player.gd gained step-up: ankle ray finds the
  lip, downward ray measures the top, only a top
  within 0.45 steps. Cover and walls stay walls.
  Physics pin drives the real player on and off.
- SG8-15 residual: New Game confirm claimed
  purchases wipe; entitlements survive by design.
  Text now says purchases kept, everything else
  day 1. Wipe behavior pinned both ways.
- SG1-145 residual: Hyperion blink cancelled any
  sample within 8m of a structure anchor, refusing
  landings beside a hut. Extracted blink_toolkit:
  4m footprint (monk-kick obstacle radius), dest
  inside or segment crossing cancels, beside lands,
  blink-out escapes, Merlin phases through.
  Batch61 pin rewritten to real toolkit behavior.
- SG1-137 residual: Merlin beam stacks paid +10%
  each cap 5 invisibly. beam_stack_pips addon: five
  pooled ice orbs over the beamed foe, no words,
  self-hide 0.3s after last tick so decay reads.
- Latent: player.gd read Input "jump" unconditionally
  (error off-tree / before InputMap build). Guarded
  with has_action, same behavior in game.
- SG5-04 residual: INDEX.md toolkit list now names
  armor_toolkit, game_clock, nav, skyhook_toolkit,
  status_effects, blink_toolkit, beam_stack_pips.

## Stale / superseded, evidence in audits

SG1-04/55/57/74/94/99/100/102/123/126/127/139/143/146,
SG2-42/49/54/78/85, SG3-14/37/41/50, SG4-02/03/19/27,
SG5-36, SG6-05/10/31/33, SG7 process entries,
SG8-12/13/14/17/18/21/25/26/27. Phone verdicts
still close several; tree alone does not.

## Genuine, left for Micheal's call, not guessed

- Pierce SG1-131, tier-4 fish SG3-54, store
  guard/bundle SG6-04, act_biomes wiring: unchanged.
- SG1-93 ironwood bow herb vs rope recipe.
- SG1-103 secondary drop tables unwired; contents
  are an economy call.
- SG1-124 Vesta friendly beam heal, air jump ruling.
- SG3-21/23 visit gifts, fish sell/trophies/log.
- SG6-06/07/11/13 friendship penalties, rival farm
  growth/visits, ascension pace, meal affix pool.
- SG5-28 asset-repo gambit.gd floor-plus-remainder
  sync lives in Hero3D mirrors, not this repo.
- Dead _show_farm panel and duplicate crop art in
  farm_visuals: cleanup slices named, not done here.
- String pins 121/584 files: convert on touch.

Pin: tests/test_overnight_round13_1219.gd, 15 checks
with positive controls (non-fist bonus zero, crossing
cancels, merlin phases, zero pips hide, walk off bed,
wipe keeps entitlement). Eyes:
docs/shots/round13_gaps.png, feet on soil, pips lit
over center rival, rival flavor poses, phone aspect.
