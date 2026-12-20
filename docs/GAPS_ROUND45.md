# Gaps Round Forty-Five

Micheal 2026-12-20 08:26-08:36 EST.

## Gold earnings halved

"except for ads and gold nodes, reduce all gold
earnings by half, rounded down, if that sets
something below one, round up to one. only
integers, no change to calculate."

One seam: `Meta.halved_gold` floor, min 1 positive,
0 stays 0. `earn_gold(amount, exempt)` returns paid;
displays and class stats read paid. Halved: chest
gold, mithril/heartwood premium, act-win material
sell, victory gold home, rival farm share/trade/raid
gold, mini quest and final gift gold, legendary
gold fallback 250 to 125. Exempt: ad gold full 50
through claim gate, gold node yields full 80-120.

## Plot ember tally

"ah, so, I guess I got an ember because I got a
plot, but no razzle dazzle, and wasn't tallied in
my bag."

Mechanism: plot buy deducts quad cost correctly
(1 ember first plot, never gains), bag header showed
no ember count, purchase line said nothing about
payment. Bag header now tallies embers and gold.
Plot purchase plays pickup plus gem sounds and says
paid amounts and embers left. Eyes: bag header
7 embers shot. Plot row below shop scroll in shot,
named.

## Relic cap by progression

"figured relic thing. capped at one (can swap and
upgrade as normal) until you beat normal. 2 at
hard, 3 and 4 respectively. fifth slot can be
unlocked somehow when we get to endless."

Cap 1 pre-Normal-win, 2 beat Normal, 3 beat Hard,
4 beat Hell and Nightmare, 5 with endless_relic_slot
flag (source not wired, named). Earned relics keep
all, swap and upgrade normal, draft swaps at cap.
Skills line shows active/cap and locked count.
Rival cap unchanged five.

## Meal icon and Skills buffs

"consumable meal icon like bandages and cooked
meat for matches." Brought meal had no icon file,
blank slot. Painted dinner plate icon landed with
import pair, eyes inspected.

"Skill button shows active elixers and meal buffs."
Skills panel Buffs section: meal, battle elixir,
recipe meal/elixir names, minutes left, elixir
effects. Shot overlayed by farm panel, named;
behavior in code, phone verdict owed.

## Proof

Pin tests/test_overnight_round45_1219.gd 24/24,
red first (halved_gold missing). Suite 561 PASS
exact floor 561 boot clean after scaffold swap
handling moved with cap law. String-pin ratchet
caught source-string checks, converted to behavior.
