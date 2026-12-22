# Round one hundred twenty-seven: 63 premium mailbox package

Micheal 2026-12-22 16:11 EST: "the mailbox route, I need
a package of 63 premium... I'll buy the 4 extra save
slots and start a new save. that way we can ensure that
functionality is wired in and then we can work on the
economy tuning until I git gud..."

## Landed

- Signed envelope
  `data/mail_grants/03-micheal-test-plus63-premium.json`:
  account `micheal-test`, one grant, `currency:gems:63`
  (premium is gems), 90-day expiry, signed with the
  existing test key outside the repo. Export-excluded
  with the other test envelopes, so it reaches his
  phone build and never a release build.
- Named correction: the catalog sells **3 extra**
  profile slots, 150 + 250 + 400 = 800 premium, for
  **4 profiles total**. There is no fourth extra slot
  to buy; capacity caps at four and the shop row reads
  max. The 63 tops a 737 balance to exactly 800.
- Round 61 shipped-inbox pin now expects the third
  envelope amount beside the shard pair.

## Pins

`tests/test_overnight_round127_1219.gd` 8/8: package
shape, signed import under the armed key, claim pays
exactly 63, all three extra slots buy at 150/250/400,
four profiles total, fourth refused. Manifest row added.

## Phone verdict owed

Pull, open the mailbox, claim the 63 premium, buy the
three extra slots in the farm shop, start the new save
from the title profile row, and confirm the fresh
character lands clean with the old save untouched.
