# Round one hundred twenty-five: Lilith vanish DoTs

Micheal 2026-12-22, relayed terse: "Lilith dash vanish
DoTs stealth."

## Landed

- Dash vanish (veil entry) clears every DoT stack:
  bleed, poison, fire. A tick can no longer instantly
  break the stealth she just entered. Player Lilith
  and rival Nyx parity.
- New `Cleanse.clear_dots(body)` seam in the cleanse
  addon: DoTs only. Interpretation named: CC was not
  named and stays; a trap slow still rides through
  the vanish. Sword-bleed slow unpublishes with its
  bleed, since the stack itself is gone.
- Class text: "Dash vanish clears DoTs". Cleanse
  README moved.

## Named, untouched

Rival shadow step also enters stealth and does not
clear DoTs; that is jump tech, not the dash vanish,
and player shadow step never enters stealth. If
Micheal wants the same there, one line.

## Pins

`tests/test_overnight_round125_1219.gd` 8/8, red-first
3 FAIL (DoTs both sides, class text). Manifest row
added. Neighbor round 124 pin 10/10.

## Phone verdict owed

Dash vanish while bleeding/poisoned/burning and stay
invisible; Nyx same on the rival side.
