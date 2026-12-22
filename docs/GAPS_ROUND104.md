# Round one hundred four: grill and oven cards

Baseline 971eeb6. Micheal 2026-12-22: cauldron UI
gorgeous, same love for grill and oven. Then: shop
dropdown cards click off close any all farm.

## Landed

- Grill recipe cards, six: Grilled Fish (common),
  Grilled Green Fish (uncommon), Grilled Blue Fish
  (rare), Fishing Meal (uncommon), Pepper Skewer
  (uncommon), Ember Skewer (rare). Tier ring, name,
  stats, needs only, Grill button ready-light.
- Oven recipe cards, six: Bread Bait x3, Basic Meal,
  Rare Feast, Legendary Banquet, Golden Loaf, Herb
  Meal. Same card, Bake button ready-light.
- Needs only everywhere: no owned counts on any card
  (Micheal 2026-12-20 law stands). Grey tap still pops
  the recipe. Cauldron unchanged, five Brew cards.
- Every farm panel click-off closes: shop and bag
  join cooking and mail on the dim overlay. A click
  off the panel closes menu and overlay together.
- Overlay name reuse fixed: clearing removes the old
  overlay from its parent at once, not just
  queue_free, so a same-frame panel switch (cauldron
  to shop) cannot auto-rename and hide the live
  overlay. That was the shop click-off red.

## Proof

Pin tests/test_overnight_round104_1219.gd 11/11,
red-first 4 FAIL cards, then shop overlay 2 FAIL.
Neighbors: round 103 9/9, round 62 19/19, round 67
stale bag control moved to click-off law same count.
Eyes: docs/shots/round104_grill_cards.png and
round104_oven_cards.png viewed, rings, stats, needs
and Grill/Bake read clean, same as cauldron.
Suite 561/561 exact, boot clean, controls 1 green + 6 red. INDEX 1,597 files triplicated md5-identical.
Phone verdicts owed: grill and oven cards scroll and
action feel, shop and bag click-off feel.
