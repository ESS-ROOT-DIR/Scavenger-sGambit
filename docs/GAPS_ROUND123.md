# Round one hundred twenty-three: Wheatley, cleanse, timer, bleed

Micheal 2026-12-22 15:36-15:42 EST, in sequence: "Wheatley
expressive sounds bubbles look facing shoot Vesta ascension
remove CC." "Merlin blink cleanses." "Ascension second
click CD over won't activate." "Eventually worked timer
display mismatch." "Lilith shadow step black square overlay
bleed eyes."

## Cleanse seam

New modular toolkit `addons/cleanse/` (README, one preload
line, no autoload). CC is every movement lock the game
stamps: stun, root/slow slot, stacking slows (trap,
disengage, beam, fire), monk slows, chakram slow stacks,
sword-bleed slow publish. Status effects gained
`clear_slow()`: entries keep damaging, none slow.

- Vesta ascension removes CC only. Bleed and poison damage
  keep ticking. Player and rival Sable parity.
- Merlin blink cleanses broader: CC plus bleed/poison
  stacks, shed on arrival. Player and rival Koda parity.
  Hyperion blink does not cleanse.
- Class text moved: Merlin dash "blinks 3x distance and
  cleanses", Vesta "ascension removes CC".

## Ascension timer display mismatch

Mechanism: healer was missing from the jump-cooldown
display branches, so the button always read ready while
the real 30s ascension cooldown refused the second click.
That is why it eventually worked. Healer branch now reads
`vesta_ascent_cd` over `_jump_cd(VESTA_ASCENT_CD)`, same
shape as mage, shield, phantom, starfall.

## Wheatley expressive

Pure expression table in `addons/companions/companions.gd`:
distinct lid, pupil, iris, and bubble-pop values per event.
Danger wide-eyed small pupil, shoot narrowed aim squint,
kill delighted big pupil, near-death panic squint. Shoot
and kill lines and chirps added to Orby script and chirp
tables. Player Orby: smooth slerp facing toward the action
(replacing instant look_at snap), iris and pupil dart
toward the look side, bubble pops scale on danger and
near-death, act-start greeting once per act, shoot
expression on recoil rising, kill expression when the foe
drops. Rival Orby parity gaps closed: smooth facing, lids
with expression, danger and near-death bubble plus chirp
on its own talk cooldown, tracer and shoot expression on
its shot.

Eyes: `docs/shots/round123_orby_expressions.png` (danger,
shoot, kill read distinct enlarged).

## Lilith shadow step black square

Eyes reproduced it: bleed splatter quads used plain
billboard mode, so they sat fixed-axis, rendered black
shards or culled edge-on, and at close range read as a
black square overlay. Splatter is now round unshaded red
droplets (small sphere draw pass), particle billboard
mode, cull disabled. Eyes:
`docs/shots/round123_lilith_bleed.png`, red droplets and
stacking number, no square.

## Pins

`tests/test_overnight_round123_1219.gd` 15/15. Red-first:
player and rival cleanse checks failed before the seam,
expression table absent. Manifest rows for pin and shot.

## Phone verdict owed

Ascension button timer counts true and second click fires
when it reads ready; CC shed on ascension with bleed still
ticking; Merlin blink sheds bleed and poison; Orby
expression, sound, bubble, facing, and shoot feel; bleed
droplets read red and round in a real shadow step.
