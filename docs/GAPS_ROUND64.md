# Gaps round sixty-four

Micheal 2026-12-21 07:21 EST: "really need to
figure out why everyone just bounces around after
act one." 07:22 EST: "could be the terrain a bit,
but I'd rather it untouched, if we must, that's
fine, maybe tweak it as well as your fix when you
find it. NO bandaids." 07:29 EST: "filling can
still upside down, can't personally check watering
yet, though"

## Bounce root

Reproduced first. Straight-line physics walks on
real Act 1-4 terrain (rival motor and player,
360 frames, two seeds, four directions): bodies
stay glued, air frames near zero, no brain hops,
no floor-clamp lifts, no vy sign flips at the
body level. The motors were innocent. The ground
was not.

Slope census: Act 1 ground over 45 degrees is
0.0%, Act 2 7.9%, Act 3 40.1%, Act 4 13.7%.
Kinematic walk lines at 6 m/s following terrain
height, vertical velocity sign flips over
8 lines: Act 1 10, Act 2 57, Act 3 129, Act 4 82.
Act 3 vy RMS 6.39 m/s. Everyone bounces because
everyone faithfully rides crest lines that flip
their vertical velocity several times a second.

Mechanism: ridged noise was 1-|n|, squared. The
absolute value kinks the gradient at every crest
where the field crosses zero, so slope direction
reverses instantly at each crest line instead of
rolling over it. Valley carving had the same kink
at the channel centre and rim. Act 1 ridge weight
0.45 hid it; Act 2+ weights 0.65-0.85 exposed it.
Downhill also ran full speed: a 60-degree descent
at run speed is over 10 m/s vertical, slammed
flat at the valley floor.

## Fix, no bandaids

- Heightmap ridge term is now the smooth parabola
  1-2n^2: same crest lines, gradient rolls over
  the crest instead of kinking. Valley channel is
  smoothstepped for the same reason. Terrain
  identity, seeds, hills, and channels stay; only
  the derivative discontinuity is gone.
- Ridge weights in the act profiles cut, the
  allowed terrain tweak: 0.45/0.65/0.85/0.75/0.65
  to 0.35/0.45/0.55/0.50/0.45. Act 3 stays the
  steepest country.
- Downhill speed discipline in terrain traversal,
  signed grade both motors: downhill 0.45 grade
  about 85% speed, 0.90 about 65%, 1.4 about 45%,
  floor 40%. Uphill law unchanged. Descents stay
  fast, never a launch.

Measured after, same walk lines: vy flips
0/0/2/0, vy RMS 0.71/1.31/2.59/1.53, ground over
45 degrees 0.0/0.8/8.0/1.3%. Escalation kept,
bounce gone.

## Fill can

Eyes first, enlarged: spout pointed down-forward
at rest, handle lay flat like a lid, so the can
read inverted in hand while filling. Geometry
rebuilt right side up: spout rises from the lower
body angled up-forward to a rose head, handle is
a vertical arch over the top, right hand grips
the arch, stream origin at the rose. Fill shot
reads a proper watering can in hand; pour shot
tilts spout down to the plot. Watering itself
still owes Micheal's personal check, his words.

## Proof

- Pin tests/test_overnight_round64_1219.gd 24/24
  through the runner pin gate: analytic flips,
  vy RMS, steep share per act; downhill law;
  Act 3 physics walks motor and player glued, no
  flips, max dy under 0.30; can geometry and
  silent fill stream. Red evidence is the
  reproduced before-metrics above; every analytic
  cap fails on the old terrain.
- Neighbors green: boundary traversal, rounds
  47, 56, 62, 63, watering audit.
- Suite 560/561: the one red is the string-pin
  ratchet at 774 against budget 772, from two
  contains checks in the concurrent round 65 pin
  that landed in the tree during this round. Not
  round 64 code; parent integration owns it.
  Floor stays 561.
- Eyes: docs/shots/round64_fill_can_big.png,
  round64_pour_can_big.png, round64_slope_0..2.png
  (Act 3 walk sequence, feet planted).
- Phone verdicts owed: Act 2-4 bounce feel in
  real matches, fill can in hand at the pond,
  watering pour personally.
