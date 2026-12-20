# Gaps round forty-eight (2026-12-20)

LANDED-HEADLESS, not pushed. Parent pipes.
Nothing phone-verified yet.

## Micheal rulings landed

- 09:10 "owned ingredients don't need to be shown in
  oven, elixer, or grill menus, not up top, nor in
  the button itself. the coloring and selecting
  options should speak for themselves. instead, a
  description of what your making, succinct, eyes on."
- 09:10 "soul shard shop, lock icons removed when
  difficulty gate is achieved, then the green
  highlight you have if it can be purchased."

## Cooking menus

Every oven/cauldron/grill row is now a succinct
description of what you are making: name, blurb or
effect, duration, synergy tag. No owned-ingredient
counts in any button, and the stock dump up top is
bag-only now (eyes caught "Grasses x9, Gold Wheat
x9..." sitting over the grill; that line was the
"not up top" half of the ruling). Header is station
name plus affix odds only. Grey when short, lit
green when craftable, unchanged; greyed rows stay
tappable and the tap still names the missing
ingredients. Bag header and stock tally untouched
(positive control in the pin).

Rows: Fish Dinner, Basic Meal, Rare Feast, Fishing
Meal, Ember Stew, Pepper Skewer on the grill; Glow
Grub, Battle Elixir, Fire Elixir, Frost Ward in the
cauldron; Bread Bait, Legendary Banquet, Golden
Loaf, Herb Meal, Storm Tea, Shadow Broth in the
oven. Descriptions single-sourced:
FarmRecipes.menu_text and Foods.menu_text. Rows wrap
whole at phone width, fat 64px minimum.

## Shard shop locks

Mechanism: lock icon was added to every disabled
row, including rows whose difficulty gate was
beaten but shards were short. Now locks show only
while the difficulty/feat gate is unmet, class rows
and unlock rows both. Gate beaten and shards short:
plain row, no lock. Purchasable: green highlight,
no lock, as before. Owned gold unchanged.

Eyes (docs/shots/round48_shard_shop.png, beat
Normal, 600 shards): Zephyr and Vulcan green no
lock, Merlin plain no lock (gate beaten, 910
short), Vesta/Lilith/Wukong/Hyperion locked.

## Proof

Pin tests/test_overnight_round48_1219.gd 14/14, red
first (owned counts on all three menus). Neighbors
green: cooking stations 21/21, matches layout
24/24, round44 36/36 on rerun (first run flake,
named). Scaffold stock-dump string pin moved with
the bag-only law, named. Eyes: round48_grill/
cauldron/oven/shard_shop.png inspected. Suite
561 PASS exact, floor 561, boot clean (one bow-aim
flake run at 560, rerun green, named). INDEX
triplicated md5-identical, 1403 files. Manifest
651 test files each once.

Phone verdicts owed: cooking rows readable at
phone size, grey/lit reads without counts, shard
shop locks and green.
