# Round one hundred: standing jump backwards, latch, Wisp, Vulcan AoE

Baseline dda7f5d. Micheal 2026-12-22 07:53 EST:
walking forward jump normal, standing still
jumping backwards. Follow-ups: once bouncing
backwards, jump control lost (state latch);
Wisp shield stacks to 20 percent; Vulcan bomb
and firecracker upgrade: aim at terrain, explode
on any terrain, AoE unscaled, radius +1, fire
DoT 3s.

## Mechanism

Plain standing jump was clean in the matrix
(all classes, no stick, zero drift; walking
forward normal). The latch: leap state cleared
only on a floor frame with velocity.y < 0. A
slope-bounce landing could leave leap_active
armed with its stale velocity, which then owned
every later jump arc (physics leap branch beats
the stick wish) and held facing stale through
the travel lock, so standing travel repeated
backwards while walking forward read the wish
and looked normal. Reproduced red: forced
latched backwards leap drifted +2.97 backwards
on a standing jump and ignored forward stick.

## Landed

- Leap clears on any touchdown after being
  airborne, any vy sign, same frame after
  move_and_slide; hard 1.4s expiry; plain jump
  press always clears leap and lunge and takes
  control back. Main clear sites use the seam.
- Wisp shield stacks to 20% max HP (cap
  0.10 -> 0.20), card, README, rival parity
  through the same constant. Heal 5%, CD 10.
- Vulcan weapons: firecracker joins bomb and
  rocket ground-target aim; explode on any
  terrain/structure hit and on life expiry;
  AoE radius +1 (firecracker 1.0, Iron Bomb
  4.5, Mithril Rocket 5.5); AoE damage unscaled
  (weapon damage, splash_frac 1.0, no
  damage_scale); primary and splash hits are
  fire/blast and leave a 3s fire DoT (total
  equal to the hit, shaping), fire slow rides.

## Proof

Pin test_overnight_round100_1219.gd 10/10,
red-first latch 3 FAIL plus Wisp 2 FAIL.
Stale pins moved to current law: round11,
round63, round73 splash radii; round65 Wisp
cap. Probe round100_probe kept, manifest rows.
Suite 561/561 exact, boot clean, controls 1 green + 6 red. Neighbors round98 8/8, round95 10/10, round65 45/45, round73 18/18. Named untouched stale reds: round11 shield/spice, round63 timeout companion_choice nil.

Phone verdict owed: standing jump in place,
bounce then jump control, Wisp shield to 20%,
firecracker terrain explosion AoE and burn.
