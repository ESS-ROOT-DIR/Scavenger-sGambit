# Round eighty-nine: Vulcan jump and dash icon

Baseline `1790ab8`. Micheal 2026-12-21 20:48 EST:
"Vulcan still jumping backwards with regular jump
and his dash icon changed to a bomb. can we fix
those."

## Regular jump backwards

Round seventy-five made dash, heroic leap, rocket
jump, and blink read character facing. Regular
jump was missed: `press_jump` set only `vy`, so
the arc's horizontal travel read the wish every
frame, and a kiting Vulcan pulling the stick back
hopped backward from his facing. Reproduced in
the pin: facing -x, stick straight back, travelled
(0, +0.94, +2.95), all backward, none facing.

Fix in `game/player.gd`: the press captures arc
travel as character facing scaled by stick
magnitude (`_capture_jump_arc`), physics rides
that capture for the whole arc, takeoff frame
included, at the same air multiplier so jump
distance is unchanged. Stick says how hard, never
which way. No stick is a standing jump with no
lurch; full backpedal is a full hop along facing.
Air jump recaptures. Falling off a ledge without
a jump press still steers by wish, unchanged.
Rival motor already faces its wish; player only.

Named feel change: mid-arc stick no longer steers
a jump, same commitment as leap and dash. Phone
verdict owed.

## Dash icon bomb

Vulcan dash read `skill_bomber`, a bomb medallion,
while jump already reads `big_bomb`: two bombs,
and dash is the rocket boost, not a bomb. New
painted `assets/icons/dash_bomber.png` (+ import
pair): brown rocket boots blasting on orange
flames, gold rim, purple ground, matching the
set. Eyes caught white square corners on the
first install (no alpha); cropped to the
medallion and circle-masked like the rest.
`icon_for("dash")` returns it for bomber before
the skill medallion fallback, same seam as
Wukong's dash art. Jump stays big bomb, attack
stays dynamite: three distinct reads.

Eyes enlarged:
`docs/shots/round89_vulcan_buttons_big.png`,
cluster shot `round89_vulcan_buttons.png`.

## Proof

- Pin `tests/test_overnight_round89_1219.gd` 7/7
  red-first (3 FAIL before: facing travel,
  backward travel, dash icon path), manifest rows
  pin + shot.
- Neighbors green: round75 10/10, input buffer
  4/4, dash trap 9/9. `test_class_kit_buttons`
  one pre-existing stale red (fuse label 5,
  pre-round-seventy 3s fuse), untouched.
- Suite 561/561 exact, boot clean, controls
  1 green + 6 red.

Phone verdicts owed: backpedal regular jump hops
along facing, standing jump no lurch, dash
rocket boots read in match.
