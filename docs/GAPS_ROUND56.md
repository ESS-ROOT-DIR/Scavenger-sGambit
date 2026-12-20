# Gaps round fifty-six (2026-12-20)

LANDED-HEADLESS, not pushed. Parent pipes.
Nothing phone-verified yet.

## Micheal rulings landed

- 11:15 "still have characters bouncing around but
  now they're like half floating through the ground.
  Everything else is looking really great and plays
  really fun"
- 11:19 Zephyr landing from double-jump height does
  3x weapon damage, 5x from higher; bleed removed
  but damage needs to stay.
- 11:24 Test Unlocks toggle asked, 11:25 "nah"
  cancelled entirely. Not shipped, no code landed.

## Bouncing / half through ground, root

Probe on real Act 3 terrain (seed 99991, steepest
77.8 degrees): cross-slope penetration up to about
1m against the capsule disc, float up to 1.29m,
vertical direction flips 27 in one player walk.
Terrain untouched. Three mechanisms:

1. Grounded stick missing. Rival/creature motors
   held vy=0 grounded, player a flat -0.5, so steep
   downhill faces fell away faster than the body,
   floor snap never engaged, gravity built, slam,
   porpoise bounce. New addons/slope_plant toolkit:
   stick_vy tracks the surface drop rate along the
   actual flat velocity (v . grad), capped -14,
   flat/uphill keep the -0.5 snap press. Wired in
   hero motor and player.
2. Player step-up had no slope guard, unlike the
   rival motor since round forty-two. A heightmap
   slope read as a low lip and teleported the player
   up it frame after frame. Wall-like faces only
   now (abs normal.y under 0.15); beds and walls
   still step.
3. Visual plant. A vertical capsule rests on its
   uphill side: uphill terrain cuts through the
   shins, downhill foot floats. SlopePlant.plant
   tilts the visual 60% toward the floor normal
   (cap about 40 degrees) about the feet and lifts
   half the geometric penetration (60-degree face:
   about 0.26m penetration, 0.13 lift). Smoothed
   normal in player, rival, and creature visuals;
   flat and airborne read plain, bats never plant.

Eyes: docs/shots/round56_slope_0/1/2.png, Act 3
steepest country cross-slope sequence. Rival reads
leaning into the face with feet on the surface;
player is behind terrain in frames 1-2, named.

## Zephyr landing slam damage

Damage was present player-side but rode with bleed
flags, the trigger needed a measured drop over
1.2m that slope flicker could eat, and rival Vex
had no landing slam at all. Now:

- Player: double-jump landing slams 3x weapon
  damage even if the measured drop reads small,
  higher drop 5x, L8 bonus stacks as before.
  No bleed keys on the hit, no stun.
- Rival: tick tracks fall peak per rival; climber
  L5+ landing over 1.2m slams the same 3x/5x via
  hook, foes inside 2.5m sphere, no bleed.
- Grapple arrival slam both sides: damage only,
  bleed keys removed.
- Auto-level text rows no longer promise bleed or
  arrival stun.
- Neighbor test_zephyr_synergy moved with the law,
  same 17 checks, damage/no-bleed form.

## Proof

- Pin tests/test_overnight_round56_1219.gd 18/18.
- Neighbors green: zephyr synergy 17/17 (first run
  flake 15/17 with 2 FAIL, rerun green, named),
  lag motor 6/6, rival tick 13/13, round47 21/21.
- Suite and INDEX in parent report.

Phone verdicts owed: Acts 3/4 Hard characters
grounded and planted, downhill no porpoise,
Zephyr double-jump landing damage numbers, Vex
landing slam.
