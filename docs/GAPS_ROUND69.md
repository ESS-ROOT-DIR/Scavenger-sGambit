# Gaps Round Sixty-Nine

Micheal 2026-12-21 09:17 EST: "Vex, at minimum,
still getting stuck in ground and bouncing.
cooked meat should be eaten if no bandages and
<50% HP. Seems sometimes it doesn't, but could
be my eyes. act 2 lag final boss has returned."

Baseline 0c8aad0. LANDED-HEADLESS, not pushed.
Parent pipes and reports hash.

## Vex stuck and bouncing

Reproduced first, live Act 2 and Act 3 tracking:
body glued, vy flips 0-2 per minute, penetration
under 0.1 m, zero floor-clamp lifts, climb frames
zero. The body was innocent; the recovery loop
was not. Brain unstick skips climbable walls,
trusting the motor to climb, but the brain wall
ray (0.5 m below origin, 1 m reach) and the motor
wall ray (origin, 0.75 m) sample different lines,
and overhang and slope-above refusals are
motor-side only. A climber pushing a wall the
motor will not take skipped unstick forever:
step-up lifts 0.4 m, depenetration drops her,
repeat. Stuck in the ground, bouncing, exactly
as reported, and Vex is the only rival who can
climb, so she is the one who hits it.

Fix: climbable-skip times out. Past 2.5 s stuck
and not actually climbing, unstick fires whatever
the wall is. The climb chance stays open before
that. Floor-angle parity too: rival Vex walked
steep faces at 75 degrees while player Zephyr
walks them at 78 (climb rules); rivals now read
the same table, climber 78, phantom 76, rest 75.

Eyes: docs/shots/round69_vex_act2.png, Vex feet
planted in Act 2. Phone verdict owed: Vex at
walls and structures in real matches.

## Cooked meat

His eyes were right. Player auto-heal order was
correct on paper, bandage first, meat second,
under 50% with no bandages eats. The sometimes:
a ticking meat HoT blocked re-eating entirely,
so meat eaten at 65%, HoT running, health
dropping under 50% with no bandages, no second
meat until the HoT ended 12 s later. Now the HoT
blocks only moderate hurt; deep hurt under 50%
with no bandage refreshes the meat. Rivals also
carried cooked meat they never ate: heal policy
named bandage only. Policy is now bandage below
80%, cooked meat below 50%, same order law.
Named parity gap left alone: rival meat heals
flat 25 instant through the brain item path, not
the player 50% HoT, and the rival heal-mult
finder folds bandage multipliers into it.

## Act 2 lag

Profiled headless, Act 2 bisect 600 frames:
base avg 12.89 ms, p95 15.92; no creatures
8.32, no rivals 10.01, no brains 11.69. Physics
dominates. LOD already set far brains (past
38 m) to think_interval 0.5, but only target
acquisition and farm scans were gated; the full
fight-or-farm decision still ran every physics
frame for every far body. Far bodies now decide
on their think interval, staggered by home hash
so the room never decides on one frame. Heal,
idle watchdog, jump hold, and crouch stay
per-frame; move_input persists between decisions
so motors keep driving; accumulated delta keeps
progress and unstick timers honest. Near bodies
decide every frame exactly as before, swing
responsiveness untouched.

Measured after, same bisect, two runs: avg 12.08
and 10.77 ms, p95 15.76 and 13.34. VM CPU is
shared and noisy; direction is down, phone feel
is the verdict. GPU draw cost on the phone is
not measured headless and remains named.

## Proof

- Pin tests/test_overnight_round69_1219.gd
  11/11 through the runner pin gate: meat matrix
  including HoT deep-hurt, floor angles, unstick
  timeout staged against a climbable wall, far
  brain decision cadence.
- Neighbors green: auto-heal leap icon, creature
  cost, round 68. Two pre-existing stale reds
  named, not this round: endless gifts heal
  order expects the old mailbox gift panel
  strings (mailbox rework round sixty-one), nav
  lag expects the pre-round-sixty-four terrain
  line to read blocked.
- Suite 561/561 exact, boot clean, truth controls
  1 green + 6 red. INDEX 1,492 files, three
  copies md5-identical.
- Eyes: docs/shots/round69_vex_act2.png.

Phone verdicts owed: Vex at walls, meat refresh
under 50% with HoT ticking, Act 2 frame feel.
