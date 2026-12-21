# Round eighty-four: Artemis bounce, map relief, carryover

Parent task 2026-12-21 14:08 EST: Artemis bouncing
Act 2, map flatter boring, carryover matches audit.

## Artemis bouncing Act 2

Reproduced live in Act 2. Rival Artemis trap with foe
downhill: velocity (-8.32, +5.55, 0), launched up.
Scatter with foe uphill: (-8.57, -5.14, 0), slammed
down. Vesta hearth knockback twin: (9.98, -6.66, 0).

Mechanism: rival trap/scatter and healer knockback
added full 3D normalized velocity, so height
difference became vertical launch/slam every kit
fire. Fix: RivalClassAbilities._flat_away, horizontal
only, wired trap, scatter, healer knockback. Team
synergy trap peel zeroes Y. Charmed-creature chase
horizontal, vertical velocity preserved.

## Map flatter / boring

Relief probe tests/round84_relief_probe.gd measured
height spread, slope share, vy flips walking.
Amplitude up about 20% and ridge up 0.05-0.10 per
act on the round-64 smooth math; Act 3 milder, it
is already steepest. Structure flattening pads
radius 9 feather 11 to 7/8, landmark pads 7/9 to
6/7; spawn and center pads kept. Height spread up
every act, vy flips under round-64 caps, walkable
gate green, round-64 pin still 24/24.

Profiles [amp, wave, ridge, valley, warp, steep]:
Act1 4.3/34/0.45, Act2 5.5/30/0.55, Act3 6.2/28/0.60,
Act4 4.6/26/0.60, Act5 3.8/24/0.55.

## Carryover between matches

Same-scene retry (_reset_run) leaked: meat HoT clock,
auto nova/volley/bigshot timers near zero, Artemis
rabbit stacks, overheal. Reset now clears meat HoT,
restores auto timers 12/8/15, clears storm/star/
orbital/synergy timers, healer grace, rabbit stacks,
overheal. Bag, level, XP, weapon tiers, armor affix
already cleared. Meals/elixirs persist by design;
earned relics persist by design; endless mode kept
on retry by design.

Pin: tests/test_overnight_round84_1219.gd, 10 checks.
Red first 9 FAIL 1 PASS. After: 10/10 PASS.
Neighbors: round64 24/24, round65 45/45,
round80 9/9, round82 8/8, round83 8/8.

Phone verdicts owed: Artemis Act 2 no bounce, map
relief feel, retry carryover clean.
