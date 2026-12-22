# Round 131: mailbox corner, dirt under stone, shop toggle

Micheal 2026-12-22 17:28 EST: "put mail on at the edge
of driveway/road. put the dirt pathing under the stone
texture as well. make a path over to the shop, same
orientation. it will be our shop, not a furnace. we can
decorate later. grab all shop things, eyes on, and
package them as a toggle for the unlock. once I confirm
the look, we can toggle it." Follow-up: shop path
toggled off too.

- Mailbox moved from beside spawn (3, 12) to the
  driveway/road corner (2.3, 20.7): beside the dirt
  driveway, just south of the paved road edge. Its own
  flat pad. Driveway/stone junction no longer derives
  from the mailbox; it sits behind spawn as before.
- Dirt pathing under the stone texture: worn dirt bed
  wider than the stones plus darker core, stones on
  top, on the tiki stone path and the shop path alike.
- Shop path: same construction branched east off the
  center line to the shop door. Stone builder now
  follows route direction, not just north-south.
- The front-right building is our shop, not a furnace.
  Structure grammar kind stays "forge" internally;
  root is FarmShop, rod gate reads "needs shop", and
  meta.furnace is a legacy save field only. It was
  never set true anywhere, so the old furnace gate
  was unreachable; the shop toggle replaces it.
- One toggle, meta.shop_unlocked, off by default,
  persists, new game relocks. Every shop thing hangs
  off it: building (muted construction site locked,
  full color unlocked), shop path, Shop button, shop
  panel, shop-door SHOP action, ironwood rod gate.
  farm.set_shop_unlocked(on) flips all of it live and
  persists. Toggled off until Micheal confirms the
  look, then we toggle it.
- Interpretation named: "same orientation" read as
  same construction (two stones wide over dirt), path
  running east to the door. Decorating the shop
  building is later, his word.

Eyes: docs/shots/round131_mailbox_corner.png,
round131_shop_path.png, round131_stone_dirt.png, shot
with the toggle forced on. Mailbox reads at the road
corner, dirt beds read under both paths, shop branch
lands at the door. Rain in frame, weather set after
ready; cosmetic only.

Pin tests/test_overnight_round131_1219.gd 10/10,
red-first 8 FAIL. Neighbors: farm paths 20/20 (stone
count excludes dirt bed nodes, same count), bag/shop
split 8/8 (unlocks before reading panel, same count),
action label 18/18. Named stale red untouched:
test_mailbox_panel_truth input-live check fails with
the mail panel open hiding the touch cluster by
design; unrelated to the mailbox move.

Phone verdict owed: mailbox corner feel, dirt bed
width, and the shop look with toggle on in shots;
his confirm flips shop_unlocked live.

Proof: suite 561/561 exact, boot clean, truth-gate
controls 1 green + 6 red (first suite run one flake
failure, green exact on rerun). INDEX 1,675 files,
triplicated md5-identical 892599c6. Manifest rows
added for pin and shot tool.
