# Gaps round 178: alignment slice eighteen

Micheal 2026-12-29: ensure Scavenger stays up to
date and aligned while staying its own game.
Baseline f9b12c6. Slices one to seventeen landed
at debt 5. This slice is duplicate invented
tools cooking_stations, held_weapon, inventory.
Cooking and held weapon synced byte-identical
from clean b1d69a3, plugin shells gained,
consumer script uids kept. Inventory shared
files were already byte-identical; its four
catalog-only modules are omitted below with
exact reasons. Catalog and mirror verified
identical except uids. Shipped API, numbers,
and feel preserved through named adapters
outside the synced files.

## Synced, shipped law exact

- cooking_stations: adapter
  game/cooking_stations_adapter.gd holds one
  live catalog kit at shipped order, titles,
  icons, range 2.8, spread 3.4, bow 0.8, kind
  routing, and flame colors. It keeps the
  shipped static API, wires material_fn to
  skins textures so brick, thatch, bark, plank,
  cloth, metal, stone, and scale patterns stay
  shipped instead of catalog plain albedo, and
  restores the GrillingChub node name. Farm
  changed only its preload line; every
  CookingStations call site is unchanged.
  Recipes and stations exact: grill recipes,
  elixirs in the cauldron, loaf, herb meal,
  and meal tiers in the oven. Eyes at
  2400x1080, enlarged read: yard geometry and
  textures same, grill left, oven right,
  torches, logs, and cauldron prompt same;
  grill, cauldron, and oven cards identical
  content and layout. Farm clock and mail
  state differed between runs, so no
  pixel-identity claim for cooking.
- held_weapon: adapter
  game/held_weapon_adapter.gd registers the
  shipped DETAILED, STYLES, and BOXES tables
  verbatim over the catalog example. The bare
  Staff example row is emptied (shipped law:
  punch, empty hand) and Dagger is the detailed
  mesh, never the example box. Detailed seam
  is WeaponVisual set_quality then build, in
  shipped order; material seam is Textures
  metal or plank exact. LimbAnim preloads the
  adapter and makes one configured instance
  per body; attack timing and cooldown math
  untouched. Frame-check before and after at
  2400x1080, ten signature weapons on
  identical rigs, enlarged read: md5-identical,
  zero differing pixels, style, hand, detailed
  id, parent, and mesh counts identical.
  Zero visual, timing, fade, hand, or style
  delta.
- inventory: diverged-approved exact. Shipped
  subset item, inventory, and plugin files
  byte-identical to catalog and mirror,
  consumer uids kept. Catalog-only bag_ui,
  drops, loot_table, and pickup deliberately
  omitted, no dead code: the bag screen is
  crafting_hotbar_toolkit in a run and
  bag_state plus backpack_grid on the farm;
  bag_ui per-cell Sell would sell from the run
  bag against manual farm-shop selling law;
  nothing shipped drops items on the ground,
  harvest, kills, caches, and rival loot credit
  the bag directly, the gem drop is a custom
  non-item node, no item sets heal_on_pickup,
  and pickup_finder is unwired. README
  documents the shipped subset and omission
  instead of catalog text describing absent
  modules. Bag 40 stacks player and rival,
  stack 99 with no item overrides, no
  auto-selling, material bank and manual shop
  sell exact, oversell refused moving nothing.

## Proof

- Red first pins: cooking shipped checks green
  with catalog guards, shell, and adapter red;
  held weapon 14 shipped PASS, 5 catalog FAIL;
  inventory law pins written against shipped
  behavior before the decision landed.
- After: test_round178_cooking_stations_1219
  30/30, test_round178_held_weapon 19/19, and
  test_inventory_round178 19/19 truth gates,
  manifest rows exact plus two shot rows.
  Uid and import pairs present.
- Neighbors green: cooking stations 21/21,
  farm paths 20/20, round131 10/10, round142
  10/10, round167 30/30, fish cooking 29/29,
  meal affix 21/21, held weapon 18/18,
  round171 anim 33/33, atlas pass 20/20,
  run economy 9/9, round138 11/11, bag state
  30/30, bag shop split 8/8, crafting hotbar
  9/9.
- Named stale reds untouched: round40 recipe
  and center rows, round41 watering pour tilt,
  round63 timeout companion_choice nil (named
  since round100), bag tap routing armor guard
  rows, zephyr dagger and artemis rabbit
  crafting rows, atlas landing combat row,
  open batch held origin row. None is caused
  by the synced surfaces; held and cooking
  checks inside them pass where reached.
- Compliance vs real catalog: identical 38,
  diverged-approved 25, debt 5 to 2,
  game-only-approved 11, unapproved 0,
  missing 44. Ratchet lowered to measured 2.
- Full suite 561 PASS exact, floor 561, boot
  clean, controls 1 green plus 6 red.
- INDEX 1899 files rebuilt triplicated,
  three copies md5-identical ad2c11fb.

## Phone verdict owed

Cooking at a station in hand (tiki yard,
grill, cauldron, and oven cards, prompt range
feel, flame and bubble motion), held weapons
in a real fight (detailed dagger, axe,
crossbow, and bomb, bow in the left hand,
staff, chakram, and greatsword boxes, attack
style feel, stealth fade on swap), and Bag
behavior unchanged (40 stacks, manual farm
shop selling, no auto-selling). Nothing
closes on tree alone.
