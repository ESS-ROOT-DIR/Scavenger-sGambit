# Gaps round seventy-six (2026-12-21)

Baseline round seventy-five (pushing). No push from
this round; parent pipes and reports hash.

## Spectral blades shooting (Micheal 11:34 EST)

"why is the spinning spectral blades shooting things?"

Mechanism: the shot was never the blades'. Orbiting
Blade Storm promises three spectral blades circle and
shred nearby foes. The 9 pierce shot belongs to Orby,
but companion and blades share one orbitals array in
the player autos toolkit, and the shot block fired
whenever blades existed, companion or not: 9 pierce
every 1s at the first foe in 8m, tracer drawn from
blade zero, shoot sound. Pip and Wisp inherited it
too, breaking only-Orby-deals-damage. Rival blades
carried the same shot in rival relic procs. The blade
relic's proc_mult also sped Orby's shot timer.

Fix: shot fires only for Orby (companion_damage),
0.8s period, tracer from the familiar. Blades alone,
Pip plus blades, Wisp plus blades, and rival blades
never shoot. Contact shred 6 melee unchanged both
sides. Orby alone and Orby plus blades keep the shot.

## Facing reads on rival bodies (audit find)

Neighbor pin rival proc dispatch was red from round
seventy-five: rival Blink Strike read facing_yaw,
which rival bodies do not carry (motor facing is a
vector), float(null) script error live on a rival
dash. Same read in limb_anim held_origin, rival
Merlin/Vesta staff tip. Both now read the facing
vector, player facing_yaw unchanged.

## Proof

Pin tests/test_overnight_round76_1219.gd 8/8,
red-first: blades alone, Pip plus blades, Wisp plus
blades, and rival blades each dealt 9 pierce before
the fix; Orby shot and contact shred positive
controls green throughout. Manifest row added.
Neighbors: player autos 11/11, rival proc dispatch
17/17 (was red, facing read), orbiting blades 19/19,
round65 45/45, round70 24/24. Suite 561/561 exact,
boot clean, controls 1 green + 6 red.

Phone verdict owed: blades circle and shred only,
no tracer or shoot sound without Orby; Orby shot
unchanged; rival Blink Strike and rival Merlin beam
no error.
