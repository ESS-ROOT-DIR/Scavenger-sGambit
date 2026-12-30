# Gaps round 170: alignment slice ten

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline 7101aba. Slices one to nine landed at
debt 23. This slice is hero_controller alone.

## Synced byte-identical

hero_feel.gd and jump_logic.gd copied from the
clean catalog (GodotSpike b1d69a3, threedassests
769568c, mirrors verified identical except .uid;
consumer .uid kept). abilities.gd and the plugin
shell were already byte-identical. Diffs audited
firsthand with call sites; junk guards land,
shipped feel stays at the callers:

- Feel junk cannot poison the derived jump: NAN
  height or run speed reads the shipped default,
  height clamps 0..20, junk time_to_apex reads
  0.38, junk fall scale reads 1.6 in max_gap.
  jump_air_speed_scale generalizes the old
  JUMP_TIME_SCALE constant; pixel_units widens
  the bands for the 2D motor.
- Shipped jump law preserved at the caller:
  rival and creature setup set time_to_apex
  0.38/1.5 and jump_air_speed_scale 1.5 (1.5x
  faster arc, same height, same distance,
  Micheal), data/feel_3d.tres carries the same,
  data/feel_2d.tres sets pixel_units so the 2D
  jump bands read pixel scale. test_lag_jump_
  bounds now tunes the caller feel explicitly,
  same assertions.
- JumpLogic junk guards: guarded feel reads,
  NAN delta inert, delta clamps 0..1, null or
  impostor feel jumps on shipped defaults.

## Motor: catalog guards in, shipped law kept

hero_motor_3d.gd is tweaked for the game and the
catalog generic regresses ruled law with no
config to restore it, so the addon lands
diverged-approved with the exact manifest reason.
Catalog junk guards ported in: guarded feel
reads (run, acceleration, slope, climb, mantle),
null/impostor feel drives on shipped defaults,
dash/crouch/speed/slow tuning sanitizes,
move_input/view_yaw/delta/flight-meta junk reads
inert, junk abilities never unlock, stack query
cached, reset emits climb_changed.

Kept shipped, catalog would regress each:
slow_mult fold with instant cap (Micheal
2026-12-20), slope traversal speed and grounded
stick (bounce law), floor snap 1.2 with constant
speed and safe margin, bat flight_height as
height above ground with the cached ground ray
(catalog reads it as absolute Y, the daylight
bat bug), 0.4 m wall-like step-up on staggered
rays (catalog steps 1.1 m on any lip), climb
progress watchdog, roof-lip mantle with brain
regrab, fan probe and lip refusal in auto-climb
(catalog gate is dead for rivals: name hero
only), wall ray only for climbers and the
no-stack static count (lag gates), dash cooldown
kept across reset_motor_state (catalog clears
it; spawn dash timing is shipped feel, not
changed quietly). Catalog map clamp at 58 m not
taken: match rim is 60.5.

One guard hardened past catalog, flagged for
Spike: catalog `abilities.get(what) == true`
script-errors on an int junk value (GDScript
int == bool is invalid operands). The motor
reads true through a typeof check instead, same
for Brain enabled and can_stack.

## Catalog-only decisions, explicit

- camera_framing.gd, hero_input.gd and
  orbit_camera.gd omitted with exact manifest
  diverged-approved reason: shipped camera is
  game-side (match Camera3D, farm and hub
  cameras), shipped input is game-side (touch
  controls, ESDF primary with WASD fallback
  bindings, gamepad). No dead camera or input
  surface for count.
- README written for the shipped surface:
  motor, feel, jump and abilities, junk guards,
  shipped tuning at the callers, catalog camera
  and input named as not vendored.

## Movement check, known route

Pin stages the motor on flat ground with the
shipped caller feel, before and after numbers
identical to the digit: run 60 frames ends
x -14.400, running jump airtime 26 frames, peak
1.945 m, distance 3.800 m, dash from standstill
7.667 m over 30 frames, slow fold caps flat
speed at 3.0 at once. No feel change flagged;
any difference on the phone is a regression
report. Player body is game-side and untouched:
ESDF/WASD, dash and jump counts, stick-steered
jump, rocket boost, press-through-CC per skill
all live outside this addon and did not move.

## Proof

Red first: pin 13 PASS / 14 FAIL (NAN feel
poisoned gravity and max_gap, junk apex inf,
null feel dead, NAN input poisoned velocity and
position, junk ability unlocked, no README).
After: test_overnight_round170_1219 27/27 truth
gate, manifest row exact 27, .uid pair present.
Neighbors: lag jump bounds 17/17, creature cost
7/7, lag motor gates 6/6, round64 24/24,
round56 18/18 on rerun. Named stale red:
round47 nemesis wolves pack expects 3..5, plan
reads 9 under the later wolves 9-12 law,
untouched by this slice. Full suite 561 PASS
exact / floor 561 / boot clean, truth-gate
controls 1 green + 6 red. INDEX 1,830 files,
three copies md5-identical. Compliance checker measured debt 23 to
22, ratchet lowered to 22, may only fall.

Phone verdict owed: rival and creature jump
feel unchanged (1.5x arc), bats still hover
above ground, climbers still grab and mantle,
dash timing after respawn unchanged.
