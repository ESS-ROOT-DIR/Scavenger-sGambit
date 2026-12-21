# Gaps round seventy-eight (2026-12-21)

Baseline 7c067cc. No push; parent pipes.

## Iron / mithril dice audit Acts 2-4

Paper dice: iron kind 2/4/6% of 110 scatter
placements Acts 2/3/4; tier-3 (mithril/heartwood)
0/2/6% per eligible node, mithril floor at least
one Acts 3/4, ironwood guaranteed from Act 2.

Measured placed counts, 12 seeds per act, Hell:
Act 2 iron avg 2.0 range 0-5, mithril 0.
Act 3 iron avg 2.67 range 0-5, mithril avg 1.08
range 1-2. Act 4 iron avg 6.25 range 2-11,
mithril avg 2.17 range 1-3.

Asymmetry: mithril and ironwood had guarantees,
iron had none, and centre-weighted placement
rejection (structure footprints, slope placeable)
biases rare kinds down, so Act 2/3 maps could
spawn zero iron while mithril was guaranteed.
Opposite of progression need.

Fix shaping: iron floor at least two nodes
Acts 2-4 (`MatchLoops.IRON_FLOOR`), scatter
converts plain rocks closest to centre after the
tier-3 pass, never mithril/heartwood, rusty
visual and iron health/item. Dice bands unchanged.

## Lilith only stuck Acts 2/3

Act 1 clean in live tracking; Act 2 Hell level 3
and level 5 tracking glued, no vy flips. Lilith
specific mechanisms found:

- Shadow step landed behind the foe at foe Y+0.5,
  player and rival. Uphill terrain or structure
  behind the foe Acts 2/3 buried the capsule;
  floor clamp threshold is 0.5 sink, so exactly
  the buried band got no lift. Landing now reads
  terrain height at destination, Y is max of foe
  Y+0.1 and ground+0.1, both sides.
- Brain auto-climb gate probed one centre ray for
  wall top. Diagonal corner approaches missed tall
  walls, half-speed Lilith grabbed, gained little,
  fell, regrabbed at the base. Gate now fans three
  rays, any tall reading refuses.
- No climb progress watchdog: two seconds
  climbing with under 0.5 m gained now ejects
  with 2 s regrab, brain routes around.
- Brain unstick skipped climbable walls even when
  the motor gate refused them tall/lipped, pushing
  the base for seconds. Skip now aligns with the
  motor gate; refused wall unsticks immediately.

Player wall-top climb probe: Lilith stealth and
plain mantle a 3 m wall clean, no change there.

## Proof

Pin tests/test_overnight_round78_1219.gd 11/11:
dice bands, iron floor table, live Act 2/3/4 iron
floor and Act 3/4 mithril floor, tall corner
diagonal refused, plain wall ok, watchdog eject.
Probes round78 spawn/wall/shadow/player-climb/
act2 tracking in manifest. Neighbors round77
11/11, resource pass 9/9. Round31 one pre-existing
stale red, gold ladder halved round42, untouched.
Suite 561/561 exact, boot clean, controls
1 green + 6 red.

Phone verdicts owed: iron presence Act 2/3,
mithril feel, Lilith shadow step uphill, Nyx
around tall structure corners Acts 2/3.
