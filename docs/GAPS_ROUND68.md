# Gaps Round Sixty-Eight

Micheal 2026-12-21 09:00 EST: shop hoe, water can, and fishing pole take premium; no embers for hoe or water can, gold and premium. Farm decorations and extra save/profile slots are good premium sinks.

## Landed

- Watering can 600 gold + 25 premium shaping. Shop hoe 1000 gold + 40 premium shaping. Embers removed from both gates, spend, ready-light, and refusal text.
- Reed Rod 1000 gold + 25 premium shaping. Ironwood Rod 3000 gold + 75 premium shaping, furnace gate kept. Rod verdict, shop, selection wallet, farm spend, and rows all carry premium; embers untouched.
- New modular `addons/premium_catalog/` with README: six farm decorations at 50/90/140/200/275/350 premium shaping, owned decorations persist in meta, survive New Game wipe, clean unknown ids, and stand as visible no-collision props on the farm.
- Extra save/profile slots at 150/250/400 premium shaping, max three extra for four profiles. Account registry `user://profiles.json`; Profile 1 keeps legacy `user://meta.json`, extras use `meta_profileN.json`. Title screen shows profile pickers when capacity exceeds one, active popped, Continue and New Game act on the active profile.
- Farm shop header shows premium balance. Premium section lists decorations and profile slot with ready-lights.

## Proof

- Pin `tests/test_overnight_round68_1219.gd` 23/23 through runner pin gate.
- Suite 561/561 exact, boot clean, truth controls 1 green + 6 red. First suite run had one rival-facing flake at 560, rerun green.
- Eyes: `docs/shots/round68_shop_premium.png`, premium section readable, decorations and profile slot lit.

Phone verdicts owed: premium prices feel, decoration props on farm, profile picker and switching, tool and rod purchase feel.
