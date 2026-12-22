# Gaps round one hundred thirteen

Baseline `1e511ba` plus round 112 (seed copy, listing
line, INDEX 1,621 files triplicated).

## Attack follow-through (LimbAnim)

- `follow_through(p)`: zero through windup and strike,
  peaks past the hit at p=0.75, settled by p=1. Cosmetic
  only; hit timing stays with the Attacker.
- Past the strike the body keeps travelling: head dips
  in, off arm throws back as counterweight, legs brace,
  knees load, rig twists -0.16 rad at peak. Pose flags
  (trap, disengage, slam, float) keep their own shapes.
- `follow_amount` exposed; `reset_pose` clears it.

## Lilith wings and horns

- Horns added to the wings signature: three curved lathe
  segments a side sweeping back from the hairline, dark
  with red tips, named HornL/HornR.
- Wings named BatWingL/BatWingR and animated: flare
  outward and back with follow-through, breathe at idle.

## Atlas rings and cape flare

- Three armillary rings spin slowly at different rates
  around the globe crown, always alive.
- Cape flares past the strike and streams with speed
  (any caped mantle rides the same seam).

Signature parts cached per rig, base rotations in meta,
so mantle swaps re-cache cleanly.

## Proof

- Pin `tests/test_overnight_round113_1219.gd` 9/9,
  red-first (no follow curve, no horns, static wings).
- Eyes: `docs/shots/round113_followthrough.png` at
  follow-through peak. Horns read black with red tips,
  wings flare horizontal, rings orbit Atlas's head,
  cape hangs behind. Wing claws read as small specks
  at this distance; phone verdict owns the feel.

Phone verdicts owed: follow-through weight per weapon,
wing flare in a real fight, ring spin speed, cape
stream at sprint.
