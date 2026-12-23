# Round 149: Hoe Body Mechanics

Baseline `e932a76` (round 148). Micheal screenshot
2026-12-23 12:19 EST: "see how the hoe is in his body
during part of the stroke? I think his arms need to be
stretched out a bit, maybe a knee and torso bend so he's
not literally tilting off the ground during the loop as
well, maybe?"

## Mechanism

The old cycle rotated the whole Character root about the
feet with torso lean and hip drop, and wrote leg joints
by fixed angles. Feet lifted, sank, and drifted through
the stroke. The hoe shaft plane sat 0.10 in front of the
body axis, inside the chest and thigh silhouette, so the
shaft read as passing through his body. Beside the bed
the root tilt carried the shoulders to the grips and the
low arm folded to 43 percent stretch. Standing on the
bed, the low grip sat too low and far for the tilted
body and IK clamped, hands missing grips by 0.25.

Red pin first, real farm body, 51 phases, beside bed and
on bed: 11 PASS / 10 FAIL. Foot drift 0.228, ankle height
range -0.122 to 0.189 relative player origin, shaft to
torso axis 0.023 beside bed and 0.058 on bed, shaft to
thigh 0.022 and 0.008, on-bed grip error 0.247, beside
bed low arm stretch 0.425 at bite.

## Fix

`addons/hoe_tend_anim/hoe_tend_anim.gd`:

- Torso hinges about the hip pivot. Root basis carries
  yaw plus hinge, root origin solved so hips stay over
  the stance with a small counterbalance shift. No
  whole-body tilt off the ground, no root roll.
- Knees bend over planted staggered feet. Legs use the
  same two-bone IK as arms, generalized to `_ik_limb`,
  solved to fixed ankle targets, soles flat. Stance is
  wide (front foot 0.48 toward the plot, back foot 0.48
  away) because creator leg segments total 0.914 against
  0.851 hip height.
- Shaft plane moved from 0.10 to 0.30 in front of the
  chest. Arms stretch to the grips, hands stay solved
  onto the handle.
- Soil level with the feet deepens hinge and hip drop
  (soil factor from plot surface height over feet), so
  the low grip stays in reach on the bed. Head pitch
  compensates part of the extra hinge so he watches the
  soil.
- Pose keys retimed in place, same 1.6s period, bite
  phase 0.46, drag end 0.78: blade bites at soil level,
  lift clears 0.386, drag pulls the blade back 0.32.
  Dirt burst, drag clods, grip points, tool tier
  visuals, tend timing and work, fertilizer and prepare
  and growing tend paths, movement cancel and arm
  restore all preserved.
- Bed edge feet: `apply` takes an optional
  `foot_ground(x, z)` sampler. Farm passes
  `_foot_ground_y`, bed top inside a plot footprint,
  terrain elsewhere, so the front foot steps onto the
  bed and the back foot stays on grass instead of
  sinking through the bed or floating over it.

Round 29 neighbor fake rig updated to real proportions
(visual offset, hip joints, leg segments) so its elbow
check measures the hip hinge; same check count.

## Proof

Pin `tests/test_overnight_round149_1219.gd`, 23 PASS
exact through the truth gate. Measured over 51 phases:

- Beside bed: foot drift 0.000, ankles 0.090 flat,
  shaft to torso 0.285, shaft to thigh 0.412, grip error
  0.000, low arm stretch 0.895 at bite, knee bend 0.807
  rad, torso lean 0.460 rad.
- On bed: foot drift 0.000, ankles 0.090 flat, shaft to
  torso 0.293, shaft to thigh 0.302, grip error 0.000,
  low arm stretch 0.941, knee bend 1.018 rad, torso lean
  0.848 rad.
- Bed edge: front ankle on bed top, back ankle on grass.
- Clear restores the rig upright.

Eyes enlarged, `tests/round149_hoe_shot.gd`, eight
frames in `docs/shots/round149_hoe_*.png` with import
pairs: side windup, mid-down, impact, drag, recovery
beside the bed, and game camera mid-down, impact, drag
at the bed edge. Shaft runs clear in front of the chest
through the stroke, arms stretched, hands on grips,
blade in the soil at impact with clods on the drag,
front foot on the bed, back foot planted on grass,
knees bent, torso hinged. Named limit: in the side
frames the sprinkler box occludes the feet; foot
grounding there is pin geometry, and the game camera
frames show both feet.

Neighbors: hoe tend anim 14/14, animation batch 17 6/6,
tend fertilizer 11/11, round 52 41/41, round 146 plot
order 18/18. Round 29 hoe checks all pass; its 11
remaining failures are shop row and home button checks
in code this round did not touch, stale red named here,
not hidden.

Full suite 561 PASS exact, floor 561, boot clean,
truth gate controls 1 green plus 6 red. One earlier
suite run showed a single failure with no FAIL line
captured; the rerun was green exact. INDEX rebuilt,
three copies identical.

## Phone verdict owed

LANDED-HEADLESS until parent pipes. On phone: hoe shaft
and head clear the body through the full stroke beside
the bed and at the bed edge, arms stretched with hands
on grips, feet planted with no whole-body tilt, knee
and torso bend reads natural, blade still bites soil
and dirt timing feels right, prepare tend, growing
tend, fertilizer tend, and movement cancel with arm
restore unchanged.
