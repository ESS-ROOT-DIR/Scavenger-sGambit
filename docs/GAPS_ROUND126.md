# Round one hundred twenty-six: seed display removed

Micheal 2026-12-22, relayed terse: "Remove top seed
display keep copy paste eyes."

## Landed

- Classes screen corner stack is now Copy seed,
  Paste seed, Back. The top "Seed: N (code)" button
  is gone, stack height refitted to three buttons.
- Copy still puts the 6-char code on the clipboard
  and confirms "Seed copied: CODE" on the button.
  Paste still reads decimal or code and refreshes.
- Named consequence: tapping the old display also
  rerolled the seed. That reroll is gone with the
  button; a fresh seed still rolls per run setup,
  and Paste remains the way to set one. If Micheal
  wants a reroll back without the display, say so.

## Eyes

`docs/shots/round126_seed_corner.png` (+ `.import`),
viewed enlarged: Copy/Paste/Back clean in the corner,
no seed display above them.

## Pins

`tests/test_overnight_round126_1219.gd` 5/5, red-first
1 FAIL (seed display present). Manifest rows for pin
and shot tool.

## Phone verdict owed

Corner reads Copy/Paste/Back only; copy a code and
paste it back for the same map.
