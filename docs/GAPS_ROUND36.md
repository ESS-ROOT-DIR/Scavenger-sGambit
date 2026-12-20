# Gaps round thirty-six (2026-12-20)

Micheal: reed rod not visible to buy, pricing rework,
sweeping cast bar, all elixirs cost embers.

## Pricing law

Match-obtainable buys with gold, never embers.
Non-match buys with embers. Farm plots and tools may
be gold + embers dual.

- Reed rod visible in farm shop Rods section, 1000
  gold, his number. Rod rows existed in code but were
  never rendered; that is why he could not see it.
- Ironwood rod 3000 gold shaping, furnace gate kept.
- Fertilizer 150 gold shaping (was 15 embers; it drops
  from match rocks, so gold).
- Seeds gold, everyday bait gold, koi lure 25 embers
  (not from matches).
- Tools dual: watering can 600 gold + 10 embers,
  shop hoe 1000 gold + 15 embers, shaping ember part.
- Farm plot dual: gold ladder plus 5 embers per owned
  plot, shaping. Refuses short either currency.
- Legendary Banquet keeps 10 ember ingredient, named:
  farm craft, not a match item.

## Sweeping cast bar

Session already swept internally; only the bar was
missing. Tap cast starts sweep, tap stops, center is
perfect. Fat bar bottom center, gold perfect zone,
green good zone, white marker rides sweep_fraction.
Distance from center is timing error feeding existing
quality: perfect 50ms + rod bonus, good 150ms.
Pause safe: bar and session tick on farm process
delta only.

## All elixirs cost embers

Battle elixir brew: 3 herbs + 10 embers shaping.
Fire and Frost Ward recipe elixirs: ingredients +
10 embers. Grey when short. Meals unchanged.

## Proof

Pin tests/test_overnight_round36_1219.gd red first,
green after. Eyes docs/shots/round36_shop.png and
round36_castbar.png inspected.

Phone verdicts owed: reed rod buy feel, dual prices,
cast bar timing feel, elixir ember cost feel.
