# Gaps round forty-two (2026-12-20)

LANDED-HEADLESS, not pushed. Pipe down at round start;
parent pipes rounds forty-one and forty-two together
when the phone is back. Nothing phone-verified yet.

## Micheal rulings landed

- 07:43 "gold and chest spawns halved across board."
- 07:44 "all vegetation drop quantities, seeds, extra
  food stuffs, rarer crops, halved."
- 07:46 "all soul shard drops halves, rounded up to a
  minimum of one."
- 07:47 heightmap Act 3 rivals bounce, cannot act,
  player too. Terrain not adjusted.
- 07:52 mostly Zephyr grapple, 10s cooldown, fix
  targeting/raycast cause.
- 07:53 rivals generally bouncing, not Zephyr only.

## Before / after table

Gold (Normal; difficulty multiplier untouched, so
every difficulty halves with the band):

| Act | Band before | Band after | Floor roll |
|-----|-------------|------------|------------|
| 1   | 0%          | 0%         | none       |
| 2   | 1%          | 0.5%       | 50% -> 25% |
| 3   | 2%          | 1%         | 50% -> 25% |
| 4   | 4%          | 2%         | 50% -> 25% |

Chests mirror gold expectation (110 scatter rolls at
the band plus floor term). Floor term halved
0.5 -> 0.25 with the gold floor roll, so expectation
is exactly half: Act 2/3/4 Normal 1.6/2.7/4.9 ->
0.8/1.35/2.45 chests per act. Act 1 still none,
nemesis arena still clean.

Vegetation:

| Source | Before | After |
|--------|--------|-------|
| Tree/herb node yield | 12 dmg/yield | 24 dmg/yield |
| Herb last-hit worm | 15% | 7.5% |
| Tree last-hit grub | 10% | 5% |
| Farm harvest yield | 2 | 1 |
| Severe pest harvest | 1 | 1 half the time, else 0 |
| Harvest extra worm | always +1 | 50% chance |
| Farm seed drop | avg 0.40 | avg 0.20 |
| Berry pick | 2 berries, grub 20% | 1 berry, grub 10% |
| Crop base yields | 2/2/3/4/3/3 | 1/1/1.5/2/1.5/1.5 |
| Crop seed returns | 2/2/2/3/2/1 | 1/1/1/1.5/1/0.5 |
| Rarity climb odds | 22/16/11/7/0% | 11/8/5.5/3.5/0% |
| Patience bonus | +4%/day cap 40% | +2%/day cap 20% |
| Seed affix odds | per difficulty | halved |

Match seed chances stay per yield on purpose:
vegetation yield units halved, so seed drops halve
with them and never quarter. Ore/rock extras
(worm 20%, fertilizer 10%) untouched, not vegetation.

Soul shards: final paid amount halves at the Gambit
earn seam, ceil, minimum one, zero stays zero.
Every match source pays through it: node, creature,
rival kill, chest, act, victory, nemesis. Rival decay
5/2/1/0 base now pays 3/1/1/0 on Normal. Caps still
count base (node 40, craft 15 per act); a 1-shard
node drop still pays 1 by the minimum, so the node
cap can still pay 40 singles. Quest, season, ad,
bundle, and rival-farm trade shards are rewards and
purchases, not drops, untouched and named here.

Heightmap bounce: mechanism was the floor failsafe
teleporting sunk bodies 3m above the floor to fall
back into the slope, rivals not even covered, plus
motor step-up reading a steep slope as an ankle lip
and lifting +0.4 repeatedly. New addons/floor_clamp
toolkit: lift only below 0.5m sink, settle at floor
+0.05, vertical velocity damped to -0.5, 1s repeat
cooldown, deep under-map rescue immediate. Rivals
included, flying bodies exempt. Step-up now requires
a wall-like face (normal.y under 0.35); slope normals
never step. Terrain untouched. Zephyr grapple
cooldown 10s both sides (player class dash 0.5 -> 10,
rival plan 6 -> 10, rival dash reads same table).
Grapple raycast cause: slope faces accepted as
climbable and anchor sat past the hit inside terrain;
wall-like normals only now, anchor stands off before
the wall. General rival bounce: motor lacked player
floor_constant_speed and safe margin, snap short
downhill; both motors snap 1.2, constant speed,
safe margin 0.08.

## Proof

- Pin tests/test_overnight_round42_1219.gd 29/29,
  red first on every table.
- Neighbors moved with law: resource pass, no old
  actors, relic overhaul gold rows, rulings chest
  rows, round31 gold ladder, bait drops, match
  loops, seed drop, crop progression, act seeds,
  weather grub, scaffold gambit values, round17
  gambit rows, gambit portal, meta state.
- Suite and INDEX numbers in the parent report.

Stale neighbors named, pre-existing: relic overhaul
"act1 clean kept deferred" (superseded by relics
always, round thirty-seven); round17 rich plot/fert
rows lit (quad plot pricing, round thirty-eight);
round30 Zephyr stun and Act 1 relic rows (superseded
rounds thirty-four and thirty-seven); mobility cache
Act 2 mithril/heartwood spawns (Act 3 gated, round
thirty-one).

Phone verdicts owed: gold/chest scarcity feel,
vegetation pace, seed pace, shard pace, Act 3 slope
bounce gone and rivals acting.
