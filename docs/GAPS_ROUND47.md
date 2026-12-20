# Gaps round forty-seven (2026-12-20)

LANDED-HEADLESS, not pushed. Parent pipes.
Nothing phone-verified yet.

## Micheal rulings landed

- 08:57 "still hopping out all spastically on acts 3
  and 4, including new classes, on hard mode."
- 08:59 gold spawns order of magnitude down, no
  minimum, Act 2 about 0.5%, Act 4 about two, gold
  one-and-done no respawn like chests.
- 09:03 "I didn't notice any wolves and there should
  only be one nemesis not multiple nemesis. But I
  fucking beat hard bitch."

## Hopping mechanism, root

Act 3 terrain is 28% steeper than 45 degrees, 5.6%
steeper than 60 (seeded sample). A grounded rival on
a steep face has its origin below the heightmap
centre height, so both floor failsafes read it sunk:
rival tick still carried the old teleport floor+3m
with brain off, fall, land, walk, teleport, spastic
hop. Main floor clamp settled +0.05 repeatedly.
Brain hop also fired at every 60-degree face though
rival motors walk 75. Step-up lifted on 70-degree
faces. Hard adds Vulcan and Merlin bodies, more
hoppers. Terrain untouched.

Fix: grounded bodies never lift in FloorClamp
(on_floor gate, both callers). Rival tick uses
FloorClamp, no +3 teleport; only deep airborne
rescue reads respawn settling. Brain blocked gate
normal.y 0.5 to 0.25 (75-degree faces walkable,
walls still block). Motor step lip 0.35 to 0.15
(wall-like only). Pin walks real Act 3 and Act 4
steepest country: zero jumps, zero vy spikes,
airborne under 30 of 600 frames.

## Gold rarity

Bands 0 / 0.5% / 0.75% / 1% per scatter roll
(110 rolls: expected 0 / 0.55 / 0.83 / 1.1), cap
two gold per map, no floor guarantee (zero-gold
maps fine), no difficulty inflation (Hard was
multiplying bands), gold nodes never respawn
(one-and-done like chests, 45s respawn removed
for gold only). Total availability drops an order
of magnitude: six centre nodes respawning all act
becomes at most two, once. Chests keep their own
decoupled band, round 42 expectation unchanged.

## Nemesis stage

Multiple nemesis mechanism: arena bystanders were
hidden, then rival tick visibility invariant
(alive and not stealthed means visible) unhid
every one next tick, minimap drew them red too.
Bystanders now stay out in rival tick visibility,
respawn, reveal, and minimap; placement clears the
mark next act. Exactly one nemesis body, ally
excepted as designed. Wolves pack 3-5 only in
arena plan, anchor moved in sight of player spawn
14m toward center instead of random centre ring.

## Proof

Pin tests/test_overnight_round47_1219.gd 18/18.
Neighbors green: round42 29/29 (gold/step pins
moved with law, named), resource pass 9/9, rival
tick 13/13, lag motor 6/6, apex mirror 23/23.
Suite and INDEX in parent report.

Phone verdicts owed: Acts 3/4 Hard rivals grounded,
gold scarcity and cap, nemesis single plus wolves
visible.

## Owned relics cap five (09:05)

"only five can be owned at a time, so only five can
ever show or be active on class cards." Owned
collection was unlimited, swapped-out relics stayed
forever, card grew past five. Now OWNED_RELIC_CAP
five per class: record refuses a sixth, legacy
collections trim to five, card list slices five,
draft earn over five offers swap/delete over the
owned five and the old relic leaves the collection.
Active cap progression (1/2/3/4/5) rides inside
the owned five; earning while active slots are
full still owns, inactive until a slot opens.
Pin now 21/21.
