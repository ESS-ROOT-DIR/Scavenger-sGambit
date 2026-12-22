# Round one hundred twenty-four: leap CC, ascension DoTs

Micheal 2026-12-22 15:56 EST: "Atlas heroic leap also
clears cc. Ascension clears All DoTs as well."

## Landed

- Atlas Heroic Leap sheds CC on launch, player and
  rival Iris parity, through the round 123 cleanse
  seam. Interpretation named: he said CC, so bleed,
  poison, and fire DoTs keep ticking through the leap.
  Vulcan rocket boost rides the same leap trajectory
  but is not Heroic Leap; no cleanse there.
- Vesta ascension upgraded from CC-only to the full
  cleanse: CC plus every DoT stack (bleed, poison,
  fire), player and rival Sable parity. Same form as
  Merlin blink.
- Class text: Atlas "Heroic Leap clears CC", Vesta
  "ascension removes CC and all DoTs". Cleanse addon
  header and README moved. Round 123 pin's
  keeps-bleed check moved to current law, same count.

## Named, untouched

The jump button is gated while stunned
(`_player_stunned()` in `_on_jump`), so neither leap
nor ascension can be pressed to break a stun; both
shed stun only if already airborne/ascending when it
lands. Whether either should be a true stun-break is
Micheal's call, not changed here.

## Pins

`tests/test_overnight_round124_1219.gd` 10/10, red-first
5 FAIL (ascension DoTs both sides, leap CC both sides,
class text). Neighbor round 123 pin 15/15. Manifest
row added.

## Phone verdict owed

Leap out of a slow/root clean with DoTs still ticking;
ascend with bleed/poison/fire on and watch all three
stop; Iris and Sable same on the rival side.
