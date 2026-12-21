# Gaps round eighty (2026-12-21)

Baseline 7980da8. No push; parent pipes.
Micheal 12:52 EST: Merlin hopping now, walking
right down the list. Order: check all characters
hopping/stuck systematic matrix Acts 1-4 abilities.

## Matrix: walking is clean, landings were not

Probe tests/round80_matrix_probe.gd: Nightmare
roster, all nine archetypes, level 5 kits, Acts
1-4, 900 physics frames each. Every act, every
class: vy flips 0-1, penetration under 0.3 m,
air frames are the round-77 spawn drop landing.
Terrain, motors, spawn drop, climb gates are
done. The list-walking pattern is displacement
abilities: each class has one, each landed raw,
so each class took its turn hopping when its
ability fired near a wall or uphill.

## Displacement audit, every character

- Merlin blink (player + rival): phases through
  structures, could land INSIDE one. Physics
  depenetration plus brain push-back = hop loop.
  This is Merlin's turn on the list.
- Blink Strike (player): foe Y + 0.5, no terrain
  read. The exact twin round 78 fixed for shadow
  step, missed here.
- Backstab peel (synergy): same foe Y + 0.5 twin.
- Vesta dash knockback, Vesta laser knockback:
  foe += 5 m horizontal, Y unchanged. Uphill or
  into a wall buried the foe.
- Merlin melee knockback: attacker += 8 m,
  terrain Y read but no footprint: tunneled
  into/through structures.
- Shadow step (player + rival): terrain fixed
  round 78, structure behind foe still open.
- Gravity vortex (player + rival relic): raw
  move_toward dragged foes through walls/slopes.
- Frost/light peel: ground Y read, footprint open.
- Clean already: Hyperion blink (footprint
  blocked), rival Blink Strike (ground read),
  grapple/leap/rocket/dash/ascension (velocity,
  physics collides), weapon/hearth knockback
  (velocity), spawn drop (round 77).

## Fix: one landing seam for all of them

BlinkToolkit.resolve(from, dest, anchors,
phase_through): phase passes through but never
lands inside a footprint, extends to clear
ground beyond; non-phase stops at the footprint
face and never tunnels; starting inside escapes.
Main `_landing(from, dest, phase, base_y)` adds
map clamp and terrain-clear Y. Wired: Merlin
blink both sides, Blink Strike, shadow step both
sides, Vesta dash/laser knockback, Merlin
knockback, vortex both sides, backstab/frost/
light peel. Structure-anchor hooks added to
rival proc, synergy, and player autos hooks.

## Proof

Pin tests/test_overnight_round80_1219.gd 9/9
red-first: phase landing clear beyond, phase
through unchanged, knockback stops at face,
never tunnels, inside escape, clear unchanged,
live landing footprint + terrain, uphill never
buried. Neighbors: blink batch61 6/6, rival
class dispatch 18/18, rival proc dispatch 17/17,
player autos 11/11, team synergy toolkit 21/21,
round77 11/11, round78 11/11. Two pin
expectations aligned to terrain-clear Y (shadow
step stale since round 78, backstab peel this
round). Suite 561/561 exact, boot clean,
controls 1 green + 6 red.

Phone verdicts owed: Merlin blink near/through
huts Acts 2-4, knockback victims at walls and
uphill, Blink Strike uphill, vortex pulls.
