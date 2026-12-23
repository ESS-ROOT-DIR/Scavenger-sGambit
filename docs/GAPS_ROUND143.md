# Round 143: Wisp is not shooting across the map

Micheal 2026-12-22 19:51 EST: "wisp is Orby
shooting, but across the map (mine)."

- Wisp never shoots; that law held. The beam
  render anchored every tracer at orbitals[0],
  the player's own companion, whatever kind it
  was. A rival Orby (Nightmare roster, nemesis)
  firing at a target near itself drew its beam
  from Micheal's Wisp across the map to that
  target. Damage was never wrong; the beam
  origin was.
- A tracer belongs to its shooter. Both creators
  now name it in the pending entry: player Orby
  in player_autos_toolkit, rival Orby in main.
  Entry carries from_node plus from_pos, the
  last source position.
- The render in _tick_orbitals reads the entry
  source and refreshes from_pos while the
  shooter lives. Shooter freed mid-beam: the
  beam holds its last source position, never
  jumps to the Wisp or the player. No tracer
  anchors at orbitals[0] by default anymore.
- Shot numbers untouched: Orby 9 pierce every
  0.8s in 8m, either side. Wisp mends only,
  Pip stuns only, blades contact only.

Pin tests/test_overnight_round143_1219.gd 7/7,
red-first 5 FAIL (beam length 45.0 across the
map against 5.1 shooter to target, midpoint at
the Wisp) with both positive controls green:
Wisp never shoots, Orby still shoots 9 pierce.
Manifest row added. Neighbors: round 76 8/8,
round 130 7/7. Named stale red untouched:
test_player_autos_toolkit "nova volley bigshot
vortex exact" still expects the pre-round-128
instant vortex snap; the 0.35s tween leaves
positions unmoved at check time. Not this
round's break, count not lowered.

Phone verdict owed: Nightmare or nemesis run
with Wisp out, rival Orby beams start at the
rival Orby, nothing leaves the Wisp.

Proof: suite 561/561 exact, boot clean,
truth-gate controls 1 green + 6 red. INDEX
1,709 files, triplicated md5-identical.
