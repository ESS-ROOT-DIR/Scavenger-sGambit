# Round ninety-one: still jumping backwards

Baseline round ninety, parent pushing.
Micheal 2026-12-21 21:06 EST:
"he's still jumping backwards" and the dash
"was a rocket boost, not boots lmao".

## Mechanism

Rounds seventy-five and eighty-nine were right
about the press and wrong about the input.
Dash, leap, rocket boost, and regular jump all
capture character facing at the press. But
main turned facing_yaw toward the stick wish
every frame, backpedal included, at 6/s. Half
a second of kiting stick-down rotated facing
3.02 rad, almost fully backward, so the press
faithfully travelled the turned facing straight
backward. Their pins set facing by hand and
never ran the stick, so both rounds proved the
capture and missed the turn.

Reproduced through actual input: real touch
stick down-screen through main._process for
30 frames, then jump travelled
(-0.59, 0, +4.76) and rocket boost dash
(-0.12, 0, +0.99), leap (-0.80, 0, +6.43):
all backward from the facing he started with.

## Landed

- Character facing turns only on a forward
  wish (input.y > 0.2). Backpedal and strafe
  are kiting: movement still goes where the
  stick says, camera still swings at its old
  rates, but the character keeps facing the
  enemy, so jump, dash, blink, and Vulcan
  rocket boost travel facing, never the stick.
  Forward stick still turns the character to
  run; standing still faces the camera;
  projectile attack snap still wins. All
  classes, one seam in main._process.
- Scaffold camera-decouple pin moved to a
  forward-right stick, same spin-ahead-of-
  camera intent; pure strafe now holds facing
  by law.
- Dash art is the rocket boost itself:
  painted twin-nozzle brass booster pack
  blasting on orange flames, gold rim, purple
  ground, `assets/icons/dash_rocket_boost.png`
  with import pair. No boots, no bomb. Jump
  stays big bomb, attack stays dynamite.
  Eyes enlarged:
  `docs/shots/round91_vulcan_buttons_big.png`,
  three distinct reads.
- Round eighty-nine pin icon check moved to
  the rocket boost path.

Named feel change: strafing and backpedaling
now read as kiting with the body facing
forward, twin-stick style, instead of the
body turning to run that way. Turning around
to travel is a forward stick or a look drag.
Phone verdict owed.

## Proof

- Pin `tests/test_overnight_round91_1219.gd`
  9/9, red-first 6 FAIL through actual stick
  input: backpedal facing, jump travel,
  rocket dash and leap travel, strafe facing,
  dash icon path. Controls green before and
  after: backpedal movement backward, forward
  stick turns character, dash/jump distinct.
  Manifest row added, expected 9.
- Neighbors green: round eighty-nine 7/7,
  round seventy-five 10/10, input buffer 4/4,
  dash trap 9/9. Round seventy-four one
  pre-existing stale red, wolves nemesis pack
  spawn, superseded by round eighty-one pack
  6-9 and Endless wolves; untouched.
- Suite 561/561 exact, boot clean, truth-gate
  controls 1 green + 6 red.
- INDEX rebuilt and triplicated md5-identical
  across INDEX.json, index.json, and
  docs/INDEX.json.

Phone verdicts owed: kiting stick-down jump
and rocket boost travel facing, strafe body
facing forward, forward run turn feel, rocket
boost icon read in match.
