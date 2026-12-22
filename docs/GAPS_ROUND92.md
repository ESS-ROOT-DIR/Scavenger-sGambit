# Round ninety-two: jump only up, fall

Baseline round ninety-one, parent pushing.
Micheal 2026-12-21 21:17 EST: "I wasn't even
kiting dude. I was just standing straight it's
just jumping backwards."

## Mechanism

Three rounds layered horizontal logic onto the
regular jump and each premise missed his report:
round seventy-five facing capture for dash/leap/
blink, round eighty-nine jump arc captured
character facing scaled by stick magnitude, round
ninety-one a kiting facing law holding facing on
backpedal/strafe. Standing straight with stick
held, the arc still travelled metres horizontally
(pin red: standing forward drift about 5.6m over
the window, airborne drift metres), so any
camera/body read mismatch showed as backward
travel. His law cuts the whole stack: jump only
up, fall, no horizontal logic.

Artemis comparison: the one intentional backward
travel is her disengage dash, dash_reverse gated
to archer class dash in main. It is a dash, never
the jump, and stays exactly as ruled.

## Landed

- press_jump kills horizontal velocity; the jump
  arc holds velocity.x/z at zero until landing,
  every stick, camera, and facing state. Air jump
  same. Ledge falls (no jump press) still steer
  by wish. Dash, leap, rocket boost, blink, and
  Artemis disengage travel unchanged.
- Round ninety-one kiting facing law reverted:
  character facing turns to the wish any
  direction again, since its premise was wrong.
  Rocket boost icon from round ninety-one stays.
- Named feel change: a running jump now stops
  horizontal dead and goes straight up; travel
  is dash/leap/grapple work, never the jump.
  Zephyr double jump likewise vertical only;
  landing slam unchanged.
- Stale pins moved to current law, same counts:
  round eighty-nine arc check, round ninety-one
  facing/jump/rocket checks, scaffold comment.

## Proof

- Pin tests/test_overnight_round92_1219.gd 7/7,
  red-first 4 FAIL (standing forward, standing
  back, camera opposite, running all travelled
  horizontally; Artemis disengage and rocket
  boost controls green before and after).
  Airborne drift is the measure; post-landing
  wish movement is legitimate running.
- Neighbors green: round ninety-one 9/9, round
  eighty-nine 7/7, round seventy-five 10/10,
  input buffer 23/23, dash trap 9/9, action jump
  3/3, lag jump bounds 17/17.
- Suite 561/561 exact, boot clean, truth-gate
  controls 1 green + 6 red.
- INDEX 1,563 files, triplicated md5-identical
  across INDEX.json, index.json, docs/INDEX.json.

Phone verdict owed: standing straight jump goes
up and falls in place; running jump vertical
stop feel; Artemis disengage still leaps back.
