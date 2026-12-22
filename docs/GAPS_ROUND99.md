# Round ninety-nine: chest authority, fire slow

Micheal 2026-12-22, urgent: chest rerolled a relic
into Blink Strike already in the bag, same, cannot
use. Gut random rerolls; player kit, no chest
authority. Fire damage slows enemies 50% stacking.

## Chest

- `_chest_relic_event` gutted: at active cap the
  event pays +2 jewels, kit untouched. Under cap
  it grants only a relic neither active nor owned
  in the bag; duplicate draws pay jewels. No
  random reroll, removal, or replacement anywhere
  in the chest path. End-of-act draft swap stays
  player choice.
- Red-first: twelve chest events rerolled the kit
  twelve times; owned inactive relic granted again.

## Fire slow

- Fire damage slows enemies 50%, stacking: own
  "fire" slot in SlowToolkit STACK_KINDS, multiplies
  with trap/disengage/beam, total cap 95% shaping.
  Duration 2s refresh shaping.
- One seam in Health.take_hit: hostile fire-kind
  or blast hits apply it. Fire trail zone now
  deals kind "fire" (was blunt); Vulcan blast and
  Living Fuse reflect burn slow the attacker too.
  Friendly fire never slows. Player, rivals, and
  creatures all consume the stacking slot.

## Proof

- Pin `tests/test_overnight_round99_1219.gd` 7/7,
  red-first 5 FAIL, manifest row.
- Neighbors: round98 8/8, round97 7/7, round96
  13/13, round91 9/9. Atlas sword slow pin stale
  dagger-bleed expectation moved to dagger-no-bleed
  law, same count.
- Suite 561/561 exact, boot clean, controls
  1 green + 6 red. INDEX 1,584 files triplicated
  md5-identical `8548eff5...`.

Phone verdict owed: chest at cap pays jewels and
kit unchanged; burning enemies visibly half speed,
stacking with trap slow.
