# Gaps round eighty-one (2026-12-21)

Baseline 229513e. Micheal 13:08 EST: bubble rules
must not interfere, relics companions Atlas
Bulwark each to their own. 13:12 EST: nemesis
timer 4:30 reverse, timeout loses. 13:17 EST:
more wolves nemesis. Stuck verdict (Lilith
inactive, Vex nemesis ground) waits for his next
run by his word, parked not fixed here.

## Bubbles, each to their own

Audit: every bubble shared one shield number and
one shield_max. Top-ups counted other bubbles
against their own cap (Wisp counted Bulwark,
hearth counted relic shield), refills restored
whoever's pool damage ate, and Merlin's latent
want overwrote relic/gear shield entirely, player
and rival. Crimson decay rode the shared pool.
Bubble visual fraction read shield/shield_max, so
temporary-only bubbles could be invisible.

Fix: source-keyed pools in addons/combat/health.gd.
Latent (Merlin 20% max HP, steady refill), Bulwark
(50, 10s clean), static relic/gear shield (15s),
Wisp (own 10% cap), Vesta hearth (50), sanctuary
(30), Atlas ally, synergy, Hyperion flash, Dash
Aegis, Auto Mend, Crimson decaying: each own cap,
own refill delay, own decay. Soak order decaying,
temporary, inherent; proportional inside a tier.
One shared rule stays, round thirty-seven law:
shield plus overheal caps at half max HP total.
Act start clean clears temporary/decaying pools
and overheal, refills every inherent pool to its
own cap. Cap growth grants the delta at once;
recompute at same cap never refills free.

## Nemesis timer

Arena clock already ran 270s reverse. Timeout
called _end_run(true): slips-away victory
settlement. Now timeout is a loss: run over,
victories unchanged, death return set, results
title "Time. The Nemesis slips away."

## Wolves

Nemesis pack 3-5 to 6-9 (shaping, his feel call).
Arena spawn plan still wolves only, one nemesis.

## Proof

Pin tests/test_overnight_round81_1219.gd 14/14
red-first: Wisp beside Bulwark own cap and mend
never refills Bulwark, Bulwark refills own pool,
Merlin latent plus relic static coexist and refill
on own delays, hearth/sanctuary/synergy own caps,
Crimson decay own pool, grant sources own pools
under global cap, global cap half max control,
act-clean clear/refill, live Merlin plus Crimson,
nemesis timer reverse and timeout loses, wolf
pack 6-9 arena only.

Neighbors green: round37 23/23, round65 45/45,
bubble overlay 12/12, team synergy 21/21, player
autos 11/11, rival proc 17/17, rival class 18/18,
Hyperion 8/8, animation batch12 8/8, apex gating
23/23. Stale pins moved to current law, named:
round23 dash aegis cap half max (round37 law),
round73 Wisp percent (round75 law), round75
blink landing height (round80 seam) and Wisp
fixture own pool, atlas bubble regen positive
control own pools, atlas bulwark delay reads
Bulwark pool. All green after: 26/26, 18/18,
10/10, 9/9, 10/10.

Suite 561 PASS exact, floor 561, 0 FAIL, controls
1 green + 6 red, boot clean. String-pin ratchet
held at 772 by converting the new title check to
behavior. INDEX 1,529 files, three copies
md5-identical. Manifest rows once each.

Phone verdicts owed: bubble stacking feel (Wisp
beside Bulwark/relic, Merlin latent plus relic,
Vesta/sanctuary/synergy beside other pools),
nemesis timeout loss screen, wolf pack size feel,
and the parked stuck verdict next run (Lilith
inactive, Vex nemesis ground melee asymmetry).
