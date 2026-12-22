# Round ninety-five: jump control back

Baseline `44f1349`. Micheal 2026-12-22 06:22 EST:
"brother, not ONLY straight up on a jump... I
can't move while jumping now. It's just not
supposed to make me auto jump backwards. I need
to control where jump goes, still. That's on
Vulcan, hope rest are ok as well."

## Mechanism

Round ninety-two overcorrected. Facing-capture
arcs (rounds eighty-nine and ninety-one) travelled
backward standing straight, so round ninety-two
killed all horizontal jump travel: press zeroed
velocity.x/z and the arc held zero until landing.
That fixed auto-backwards by removing jump control
entirely, which is the phone report now.

## Landed

- Regular jump arc steers by the camera-relative
  stick wish, live mid-arc, same wish branch as
  ground movement and ledge falls in
  `game/player.gd`. Air speed multiplier during
  the arc is the existing jump time scale, so
  jump distance law is unchanged.
- No stick, no horizontal travel: standing jump
  rises and falls in place, nothing auto jumps
  backwards.
- Stick back travels back only because he asked.
  Facing never buys jump travel; forward stick
  travels camera-forward even with the body
  facing dead opposite.
- One player body serves all nine classes, so
  the arc law is identical for every class.
  Class jump abilities keep their own travel:
  Atlas leap and Vulcan rocket boost travel
  facing, Artemis disengage is still the one
  intentional backward dash.
- Air jump steers with the stick too.
- Stale pins moved to current law, same counts:
  round eighty-nine back-stick check, round
  ninety-one press check name and comment, round
  ninety-two four arc checks.

## Proof

- Pin `tests/test_overnight_round95_1219.gd`
  10/10, red-first 5 FAIL (forward stick, mid-arc
  steer, back stick, all classes, air jump all
  travelled zero; no-stick, disengage, and rocket
  controls green before and after). Manifest row
  added, expected 10.
- Sign chain end to end in the pin: Vulcan in
  the real main scene, stick pushed up-screen
  through `main._process` walking forward, jump,
  airborne drift forward. Walking forward jumps
  forward, never backwards.
- Neighbors green: round ninety-two 7/7, round
  ninety-one 9/9, round eighty-nine 7/7, round
  seventy-five 10/10, input buffer 23/23, dash
  trap 9/9, action jump 3/3, lag jump bounds
  17/17.
- Suite 561/561 exact, boot clean, truth-gate
  controls 1 green + 6 red.
- INDEX 1,570 files, triplicated md5-identical
  across INDEX.json, index.json, docs/INDEX.json.

Phone verdict owed: Vulcan walking forward jumps
forward and steers mid-arc; standing jump in
place; rest of the classes same feel.
