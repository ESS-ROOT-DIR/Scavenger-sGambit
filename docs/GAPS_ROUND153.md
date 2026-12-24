# Round 153: Pip instead of swords

Baseline 535b5cc. Micheal 2026-12-24, Atlas Act 1:
"pip instead of swords" and "pip shield stopped
showing, probably due to that bug".

## Mechanism

- A rival Pip owned the sibling node name Pip.
  The player Pip uniquified to Pip2, Pip3, and so
  on. Familiar identity rode the node name, so
  slot zero never matched Pip. Every autos tick
  inserted another Pip and popped one sword from
  the shared orbitals array. Three ticks later
  four Pips orbited Atlas and no swords remained.
- Shield pool, HUD total, and overlay draw were
  intact. With a bubble pool granted beside Pip
  and swords, overlay width, gloss, and +N read
  exact at full and damaged HP. The live shield
  read empty because the pool itself was empty
  in the churn state, not because Pip hid it.

## Fix

- Orbital identity rides metadata, never names:
  player_familiar plus companion_kind on the
  familiar, orbital_blade on each sword. Body
  markers adopt pre-fix nodes in place.
- Player autos reconcile by identity every tick:
  exactly one familiar of the picked kind plus
  exactly the Blade Storm sword count. Wrong
  kind, duplicate, and downed familiars free.
  Swords never pop to make room for a familiar,
  and a downed familiar never stays orbiting as
  a blade.
- Companion and blade factories stamp identity.
  Rival companions stamp kind and owner. Player
  talk/mend lookup reads player_familiar, not a
  name a rival companion can own first.
- Wisp spawn/mend and Nemesis bystander cleanup
  preserved.

## Proof

- Red first: rival Pip name collision produced
  Pip9, Pip8, Pip7, Pip6 in the player orbitals
  registry. Pin 12 PASS / 4 FAIL.
- After: test_overnight_round153_1219.gd 16/16.
  Atlas Pip plus swords, Orby/Pip/Wisp beside
  swords, blades-first, familiar-first, repeated
  ticks, rival name collision, shield overlay
  full and damaged, act transition, Endless
  down/revive, sword shred and herb instant
  farm, rival parity, bystander cleanup.
- Eyes enlarged: docs/shots/round153_pip_swords_shield.png
  shows Atlas, one Pip, three purple swords,
  shield overlay and +35.
- Neighbors: orbiting blades 19/19, round150
  27/27, round148 16/16, round76 8/8. Stale
  reds named: player autos nova/volley/bigshot/
  vortex and rival proc snare/vortex, both
  gravity-vortex tween timing checks untouched
  by this round.

## Phone verdict owed

Atlas with Pip and Blade Storm on Nightmare:
one Pip, three swords through the act, shield
overlay and +N whenever a bubble pool holds.
