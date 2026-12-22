# Round one hundred one: bag cap, invisible rivals, wolves

Baseline c282da4. Micheal 2026-12-22 08:31 EST,
beat Hell: ironwood and mithril not going in
bag, mithril weapon blocked; invisible rivals
everywhere during nemesis stage; more wolves,
like two spawn if lucky.

## Mechanisms

Bag cap was 12 stacks. The catalog hands the
player 26 distinct material/reagent types, each
stacking to 99, so by Act 3 the bag was full of
types and a first ironwood/mithril stack was
refused whole. Worse, the node popup and mini
quest read the offered amount, not what landed:
+N popup, nothing in bag. Pin red: 42 of 78
items refused filling every type.

Invisible rivals: arena bystanders were hidden
and brain-off, but the rival tick still ran on
them: passive XP, floor clamp, brain utilities,
kit ability dispatch. Relic procs and team
synergy ticked them too, and foe/ally lists
still carried them, so they hunted and were
hunted while invisible, and thinned the wolves.

Wolves: pack was 6-9 on paper, but the spawn
plan never passed an RNG, so it always rolled
the minimum, and the anchor was centre-random
16-22m while the player spawns on a 36m ring:
pin measured the pack 45.5m from spawn, past
the 44m creature cull. Seen two, if lucky.

## Landed

- BAG_MAX_SLOTS 40, player and rival parity.
  Whole catalog fits with headroom. Node popup
  and mini quest read what landed; a refused
  yield says Bag full, never a fake +N.
- Bystanders inert everywhere: rival tick,
  relic procs, team synergy skip them; foe and
  ally lists exclude them both directions.
  Exactly the nemesis, plus ally, is live.
- Wolf pack 9-12 shaping, spawn RNG passed so
  the range actually rolls, anchor 26.5-28.5m
  from player spawn toward centre (seen at
  spawn, outside 25m aggro), jitter +-2m,
  cull parity 72m with deer/boar. Endless
  wolves 7 to 10.

## Proof

Pin test_overnight_round101_1219.gd 7/7,
red-first 5 FAIL (bag refused, cap under
catalog, bystander XP ticking, foe leak, pack
45.5m out). Stale pins moved: scaffold rival
bag 40, round81 pack 9-12.

Phone verdict owed: ironwood/mithril land in
bag late run, nemesis stage only nemesis live,
wolf pack seen at arena spawn.
