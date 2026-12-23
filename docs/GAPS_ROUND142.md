# Round 142: shop dirt path, second fenced area toggle

Micheal 2026-12-22 19:18 EST: "no stone path to
shop, just dirt, rest is perfect. ensure we can
toggle and trigger it. next is the second fenced
area. when that is triggered in, it will also have
a dirt path to it and then also to the other.
ensure the shop and second plot can be triggered,
and then ensure they are removed from new saves /
games." Screenshot: second field tucked close,
not too close.

- Shop path is dirt only: dirt route and ribbon
  with darker core, zero stones. Tiki stone path
  over its dirt bed unchanged.
- Second fenced area triggered brings a dirt path
  off the center stone line to its gate, then on
  east to the other fenced area's gate. Absent
  while the gift field is locked.
- Both trigger live and persist:
  farm.set_shop_unlocked(on) flips building, dirt
  path, button, and panel together;
  farm.set_gift_field_unlocked(on) flips fence,
  center gadget, dirt path, and plot sync
  together. Each field's fence hangs off a named
  root (GiftFieldFence / FirstFieldFence) so
  toggling off removes it whole, live.
- Removed from new saves and new games: fresh
  meta and wipe both carry shop_unlocked false
  and gift_field_unlocked false. Triggered state
  persists save/load exact. Pre-toggle saves
  (no shop_v) migrate shop open once, so Micheal's
  current save keeps its shop; shop_v 2 saves
  carry their state as triggered.

Eyes: docs/shots/round142_second_field.png
(second field tucked close, not too close; both
fields and the dirt path between their gates in
frame) and round142_shop_dirt.png (shop dirt
branch, no stones), both with .import pairs.
First pass yaw put the fields at the frame edge;
angle fixed and re-shot.

Pin tests/test_overnight_round142_1219.gd 10/10,
red-first 6 FAIL plus missing trigger seam.
Neighbors: round 131 10/10 and round 141 5/5
moved to current law, same counts; farm paths
20/20. Manifest rows added for pin and shot.

Phone verdict owed: shop dirt path feel, second
field trigger look when the gift lands, fresh
save starts with neither.

Proof: suite 561/561 exact, boot clean,
truth-gate controls 1 green + 6 red. INDEX
1,707 files, triplicated md5-identical
fb744d54.
