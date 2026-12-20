# Diagnostic OPEN Gaps, Round Eleven

Overnight round eleven, 2026-12-19. Method: three
read-only audits verified FAILURE_LOG OPEN claims
against current code (repo index first, live callers,
not pure modules). Stale claims named stale, genuine
gaps fixed modular, Micheal calls left as calls.
Nothing closes on tree alone; phone verdicts owed.

## Stale-fixed or superseded, evidence in audits

- SG1-95 premium payout wired both sites, ranges exact.
- SG1-73 endless clamps are bounds now; loop, scaling,
  skins live. Residuals: creature per-loop scaling,
  act_biomes module uncalled (header fixed this round).
- SG2-54 farm safe-area wired live, notch verdict owed.
- SG3-37 crop cap superseded: exactly 24h, sprinkler 12h.
- SG3-53 heartwood pole junk fixed; seed/spice residual
  fixed below.
- SG6-30 ad ceiling superseded: 14 claims, extras
  ceiling 140 shards/day, now pinned as a total.
- Bat swarm red stale: wild bats floor five every act
  plus five nemesis (Micheal 2026-12-19), wolves are
  the nemesis-only pack. test_endgame_swarm_center
  reran green 12/12. Checklist line corrected.

## Fixed this round

- SG1-04 residual: Health.recap_shield() ceiling
  follows max health down (Glass Cannon), current
  no-regen bubble never eaten. Player and rival apply.
- SG1-132 residual: rival blast_frac parity, rival
  Atlas takes x0.30 blast like the player. Worn-tier
  rival armor tracking remains its own slice.
- SG1-130 bombs AoE: weapon splash_radius/splash_frac
  data, Iron Bomb 2.5m, Mithril Rocket 3.5m, half
  damage, blast type, falloff to half at rim, primary
  and same team excluded, ground/structure impact
  detonates. Firecracker radius 0 by ruling. Shared
  _splash with Second Opinion explosive bolt. Radius
  and fraction are shaping for Micheal's hands.
- Read-only metas closed: highest_tier stamped at both
  scatter sites (tool-less Brain skips tier-3 nodes),
  immobile stamped on turret kind in Creature.setup,
  swoop_y dead reader deleted (bat descend already
  ground-relative; absolute-Y override was a stale-meta
  trap). Enemy-turret design remains Micheal's call.
- SG6-26 farm all-epics loop removed: one friendly at
  ally 800 granted all five epics on farm load and
  undercut the Dec 18 weekly-friend legendary (one per
  week, next unowned). Meta weekly path is now sole
  epic grantor. If ally-all was intended instead, the
  weekly legendary is what must be retired: his call.
- Heartwood seed/spice routed to crop_stock (farm bag,
  save roundtrip) instead of bait_stock, where the
  bait filter evaporated them on farm entry.

## Genuine, left for Micheal's call, not guessed

- SG1-131 pierce: kind is a damage-type enum and Long
  Memory reads "pierce one extra foe", so base 0 may
  be design. Repeater/Arc Staff/rival archers never
  pierce today. Needs his ruling before any fix.
- SG3-54 tier-4 fish: price, meal values, catch share
  placeholders, no recipe rows. Numbers are his.
- SG6-04 store guard: no live caller, catalog stale vs
  hub offers, bundle breaks charter rules pending his
  final bundle call. Billing unwired, no money flows.
- SG1-132 worn-tier rival armor, creature endless
  scaling, act_biomes wiring: named slices, not done.

Pin: tests/test_overnight_round11_1219.gd, 18 checks,
behavior first (real physics splash query, shield
recap, exact blast fractions, save roundtrip) with
positive controls (firecracker single-target, bubble
not eaten, weekly legendary due once). Neighbors:
fishing_epic 29/29, endgame_swarm_center 12/12,
atlas_armor 17/17, bomber pins, apex_mirror 23/23.
Eyes: docs/shots/round11_bomb_splash.png, splash burst
over a three-rival cluster at phone aspect; first
staging failed eyes (cluster drifted, burst invisible)
and was restaged with rivals pinned per frame.
