# Round eighty-six: Act 2 Lilith stuck in ground

Micheal 2026-12-21 14:46 EST: "act 2 Lilith
stuck in ground". Baseline 12ad8fa. Landed
headless in VM; parent pipes and reports hash.

## Hunt

Probe tests/round86_probe.gd: Hell, five seeds,
Lilith level 5 in Act 1 (climb, veil, shadow
step live), real Act 1 to transition to Act 2,
1200 frames tracked. Clean every seed:
penetration max 0.10 m, roams 58-85 m, settling
20 frames. Spawn, transition, shadow, and climb
walking paths are not the mechanism.

Probe tests/round86_probe2.gd: forced
end-of-Act-1 states carried through transition:
climbing three directions, crouching, dashing,
stealthed, dead, stunned, mantle, regrab, roof,
inside structure. First six clean. Dead case:
max penetration 2.99 m, 591 of 900 frames under
terrain, brain driving, distance normal. Every
later case inherited it because the cached body
never recovered.

## Mechanism

Death disables brain, motor physics, and the
collision shape (_disable_body). Same-act
respawn re-enables through the rival tick
enable_body hook. Act transition placement calls
Rival.respawn, which restored health, stealth,
settling, anim, visual, position, and velocity,
but never the collision shape or motor physics.
Reveal restored collision layer, mask, process
mode, physics process, and visibility, but never
the shape either. A rival dead at the act
boundary, inside the 12 s respawn wait, ported
into the next act shapeless: falls through
terrain, floor clamp lifts at deep sink, falls
again, yo-yo capped near 3 m under the map
while the brain drives her around underground.
Crouch also rode the transition; climb cleared
itself, crouch did not.

Lilith was simply the rival dead at the Act 1
boundary in Micheal's run. Any rival can take
this turn; the nemesis arena build_act placement
had the same hole for a nemesis dead late in
Act 4.

## Fix

- Rival.respawn restores a whole live body:
  collision shapes enabled, motor physics on,
  clean motor state. Brain stays off until
  landing, settling law unchanged.
- Hero motor reset_motor_state: move input,
  velocity, climbing, dashing, mantle, regrab,
  jump arc and buffered/coyote jump cleared;
  crouch capsule restored directly, no headroom
  refusal at a spawn pad; dash invulnerability
  cleared.
- Reveal go-live guarantee: rival and creature
  collision shapes enabled at reveal, creature
  physics process restored. A death-disabled
  shape never rides reveal into an act.

## Proof

Pin tests/test_overnight_round86_1219.gd 6/6,
red first: shape still disabled at Act 2 reveal,
crouch carried, penetration 2.99 m with 583 of
900 frames under terrain. After: shape restored,
motor clean, never under terrain, lands with
brain live and roams, alive-rival control green.

Neighbors green: round77 11/11, round78 11/11,
round80 9/9, round85 5/5, climb rules 8/8,
lag motor gates 6/6.

Phone verdict owed: Lilith Act 2 after dying
late in Act 1, and any rival dead at an act
boundary dropping in whole.
