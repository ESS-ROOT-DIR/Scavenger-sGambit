# Gaps round thirty-nine (2026-12-20)

Micheal 06:12-06:14 EST: "What the fuck did you do to
my shield bash? I'm flying in the air almost like I'm
leaping" / "Crimson Aegis is still OP did we fix that?"
Then mechanism, his words: "well I was teleporting
behind bats and that's why I look like I was flying in
the air." Blink Strike relic, dash teleport behind
nearest foe. Ruling: Blink Strike only targets rivals.

## Shield bash: not the culprit, untouched
- Flat-ground bash simulated headless: stays grounded,
  no rise, travels 2m+. Round thirty-seven leap/bash
  geometry kept (leap lands inside 8m bash radius).
- No bash movement change this round. The flying was
  Blink Strike teleporting him behind roosting bats.

## Blink Strike: rivals only
- Player: dash blink scans _rivals only (alive, not
  stealthed, player-side foe), nearest inside 16m.
  Was _foe_candidates, which carries creatures, so a
  roosting bat was a legal blink target and he landed
  airborne behind it. Animals and nodes never targets.
- Rival parity: blink scans foe candidates but skips
  any body carrying a creature kind; persons only
  (player/rivals carry no kind).
- Description updated: "teleports behind nearest
  rival", relic card and RELICS.md.

## Crimson Aegis rework (shaping, his feel to judge)
- Was: every kill (animals included) granted 6 shield,
  base +15 shield +10 HP, no decay, 50% cap only.
- Now: rival/person kills only, animal kills pay
  nothing, both sides. Grant 3 shield, decaying at
  0.5/s (new Health grant_decaying_bubble: same 50%
  cap, soaks first, never raises regen ceiling).
- Base trimmed: +8 shield, +5 max health.
- Bloodrush heal on animal kills unchanged; only
  Crimson was ruled OP.

## Proof
- Pin tests/test_overnight_round39_1219.gd 13/13.
  Red first: crimson numbers, animal-kill pay, blink
  target list, decaying bubble missing.
- Neighbors green: class dash 3/3, rival proc
  dispatch 17/17, rival procs dormant 19/19, atlas
  bubble 9/9, round37 23/23, round38 49/49.
  Neighbor pins moved with law, named: mithril pool
  shield 15 to 8 and rival-kill flag; dispatch fake
  body kind person-empty and animal-kill shield 0.
- Stale neighbor named: test_mithril_relic_pool
  "mithril spawns" fails building Act 1, mithril is
  Act 3 gated since round thirty-one. Pre-existing,
  untouched by this round.
- No eyes shot: no visual surface changed; blink
  destination and shield numbers are behavior only.

Phone verdicts owed: dash with Blink Strike near bats
stays on the ground, blink still finds rivals, Crimson
shield feel at 3 decaying.
