# Round 141: shop toggle confirmed on

Micheal 2026-12-22: shop button missing, look confirmed,
toggle it. The round 131 staging toggle was still off, so
button, path, building, panel, and rod gate were all dark.

- `meta.shop_unlocked` open by default.
- Staging saves carrying `shop_unlocked: false` migrate
  open on load; his current save gets the button back on
  pull, no new game needed.
- New game wipe keeps the shop open.
- Toggle seam (`farm.set_shop_unlocked`) stays for a
  future shop-upgrade gate; nothing else reads changed.
- Round 131 pin moved to current law, same 10 count.

Proof: pin `test_overnight_round141_1219.gd` 5/5,
red-first 5 FAIL. Eyes:
`docs/shots/round141_farm_shop.png` (Shop button top
right, stone branch to the shop building, full color).

Phone verdict owed: Shop button back on his save, panel
and sell interface open from it.
