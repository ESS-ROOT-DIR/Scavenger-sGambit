# Gaps round 172: alignment slice twelve

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline 7d6210b. Slices one to eleven landed at
debt 21. This slice is ai alone, the last generic
sync candidate. brain.gd two-way merged by value,
README written for the shipped surface,
brain_trace.gd and plugin shells already
byte-identical. No catalog-only or consumer-only
files.

## Catalog guards and caches merged

- Heal multiplier: junk, non-finite, or negative
  heal_mult_finder answers read neutral 1.0; zero
  is a real caller answer. Before, a nan answer
  healed to full through minf, inf the same, a
  negative answer drained health, and a null
  answer script-errored mid-heal.
- Aggression threshold is caller data:
  aggression_allows(cached, value, threshold)
  defaults to the shipped 1.0 predator override.
- deadline_weight lands as the generic ramp:
  piecewise linear through caller knots, junk or
  empty knots read no pull, default knots are the
  portal ramp values exact. The shipped
  portal_weight keeps its start_seconds form and
  values beside it.
- Pickup and heal-pickup scans cache on the think
  interval, staggered by home hash, the same trade
  foe acquisition and farm scans already make. A
  drop appearing, or a nearer heart, waits out at
  most the interval; a collected or freed cached
  drop reads as no drop until the next scan. This
  is the one timing change in the slice, named.
- Craft signature gate: _try_craft skips the recipe
  walk when bag counts, owned weapons, secondary
  weapon, recipe and priority lists, and the skill
  gates the recipes name are all unchanged. Loot
  landing or a gate flipping retries next frame.
  The shipped ordered-recipe cache stays under it.
- Guard distance precheck: _guarded_by_immobile
  checks squared distance before any child lookup.
  Exact here because no weapon in the data reaches
  past 20 m and the precheck radius is 24 m.
- Healed signal doc takes the catalog form: amount
  is health actually gained after the cap.

## Shipped law kept, catalog would regress each

Portal utility (u_portal, portal_pos,
portal_radius, utility competition, dash-close
steering) and the portal_weight start_seconds
form. Tag-team w_focus candidate score.
Projectile farm ban for every resource, herbs
included, in tool choice, secondary use, and the
execute swing gate, with farm swings through
attack_farm at effective cooldown times 0.8 so
rival attack-speed law governs farm cleave.
Crouch ray throttle at 0.15 s staggered.
Climbable-skip unstick timeouts and motor gate
alignment, so climbers pushing a wall the motor
refuses unstick instead of bouncing in place.
Dead corpse gate: a dead body thinks nothing and
drives nothing. Far decision cadence on think
interval with accumulated delta. Melee reach
horizontal with vertical tolerance, primary and
secondary. Barefist tool penalty 25, not a wall,
so the eco-race can start. Slope hop gate 0.25,
so walkable slope faces are not hop walls.

Catalog boot delay not taken: spawn timing is
shipped, rivals drop in and think, and far
cadence plus staggered scans already spread the
work. Dead _rel_hp helper not taken; candidate
scoring reads rel_hp from the finder. The addon
lands diverged-approved with the exact manifest
reason.

## Seeded behavior check

Same seed, same inputs, before and after: portal
ramp table across eleven times and three drives,
aggression table, candidate pick with focus,
animal, unseen, avoid, current, and prior in
play, seeded rng stream after reseed, shipped
weights. Output identical to the digit. The pin
carries the same values as checks.

## Proof

Red first: pin 12 PASS / 14 FAIL (no
deadline_weight, no threshold param, heal junk
poisoned or errored, no pickup cache, heal scan
uncached, craft re-walked unchanged bag, no
README, manifest debt; settled portal, focus,
barefist, guard, and seeded checks green).
After: test_overnight_round172_1219 32/32,
manifest row exact 32, .uid pair present.
Neighbors green: endgame swarm center 12/12,
rival aggression 4/4, rival focus 3/3, rival
cadence 15/15, climber fall 1/1, creature cost
7/7, rival tick toolkit 13/13. Named stale reds
in untouched paths: portal gold 1 FAIL (no gold
nodes spawn in the seeded act, gold spawn bands
moved after the pin), match clock center block
3 FAIL, projectile farm aim swing 4 FAIL (bow
snap picks stone dagger); none touches brain
decisions this slice changed.
Full suite 561 PASS exact / floor 561 / boot
clean, truth-gate controls 1 green + 6 red.
INDEX 1,837 files, three copies md5-identical.
Compliance checker measured debt 21 to 20,
ratchet lowered to 20, may only fall. Generic
bucket empty; duplicate invented tools begin
next, in small slices with named adapters.

Phone verdict owed: rival behavior in a real run
unchanged (portal convergence last minute,
tag-team focus, farm cadence, climbers unstick),
loot and heart pickup timing within the think
interval, craft timing on loot landing.
