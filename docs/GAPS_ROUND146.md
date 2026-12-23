# Round one hundred forty-six: tend first, timer at watering

Micheal 2026-12-23 08:01 EST: change farming
order. Bare plot of dirt, Tend first (checking
for fertilizer still) before planting seed, then
plant, then water; actively raining when planted
auto/instant waters; timer starts then; same
work, loop more coherent; then tend with hoe as
normal. Follow-up: distinct ready-to-plant look
after the first tend, eyes on bare vs ready vs
planted dry vs watered.

## New order

empty (bare) -tend-> prepared (ready to plant)
-plant-> seeded (planted dry) -water-> watered
(clock running) -tend cuts-> half -tend cuts->
full -harvest-> bare.

- Bare tend is the prepare tend: fertilizer
  check rides it, one bag from stock on
  completion, interrupted tend spends nothing,
  stones show on the prepared plot. No bag,
  plain prepared, nothing invented. A later
  growing tend can still add fertilizer if the
  prepare tend had none to give.
- Planting keeps the seed in hand, spends one,
  fertilizer applied at prepare carries through
  planting (plant no longer resets it).
- Watering starts the timer: manual can,
  active rain at planting (instant, can
  untouched), rain beginning after planting
  (weather apply waters the dry seeded plot and
  stamps the clock then), sprinkler. One seam,
  _start_grow_clock, stamps every path. Dry
  seeded plots accrue nothing however long
  they wait; no timer label until watered.
- Growing tend as normal: cuts the clock by
  hoe tier, first growing tend flips watered
  to half and cuts. Same total work as the old
  order: prepare tend replaced the old
  watered-to-half tend, five growing cuts
  finish, four with fertilizer.
- Harvest clears fertilizer with the crop, so
  the next bare tend checks the bag fresh; no
  free carry into the next planting.
- Sprinkler legendary keeps just-plant: auto
  tender prepares and waters from bare or
  prepared, 12h clock, fertilizer checked at
  plant. Interpretation named: the legendary
  convenience survives the order change.
- Pests still roll on seeded/watered/half,
  never bare or prepared (nothing planted).
  Rain bonus accrues watered and half. Rival
  farms are abstract stock accrual, no plot
  states, parity untouched.

## Ready-to-plant look

Prepared bed: rich worked brown, dark furrow
trenches between pale ridges, no seed dots.
Bare stays pale flat, planted dry carries seed
dots on dark rows, watered goes darkest with
wet sheen, droplets, sprouts. Fertilizer
stones ride the prepared furrows as usual.
Eyes: docs/shots/round146_plot_order.png,
bare / ready / ready+fertilizer / planted dry /
watered enlarged in one frame, all five read
distinct at farm camera distance.

## Migration

Save/load: prepared, seeded, watered states
survive SaveClean cleaning exact. Legacy
"tilled" maps to prepared. Entry migration
(_migrate_plot_states): bare, prepared, and
dry seeded keep their place in line; a legacy
watered plot that waited for a tend to start
its clock under the old order gets its timer
started on entry, nothing lost. Rain that
fell offline waters at entry application and
the clock starts then, not backdated to the
shower (interpretation named).

## Proof

Pin tests/test_overnight_round146_1219.gd
18/18 through truth gate, red-first 14 FAIL:
ladder, prepared/tilled map, furrow look,
bare TEND label and tend-not-plant, prepare
fertilizer present and absent, prepared PLANT,
dry seeded no timer, manual water starts
timer, growing tend cut, rain at plant instant
water, rain after plant, save/load states,
legacy migration, harvest clears fertilizer,
sprinkler just-plant 12h. Manifest rows pin
and shot.

Neighbors moved to current law: tend
fertilizer 11/11 (first growing tend cuts,
forty percent with fertilizer), plot stage
visuals 28/28, action label 19/19 (prepared
stage added), crop stages 15/15, farm growth
weather 14/14, farm pests 11/11, fertilizer
truth 7/7, scaffold tilled check. Named stale
red untouched: plot_farm_verify still fails
checks unrelated to plot order in this
environment (hoe-away visibility, sprinkler
timer label format, shop/gold state), its
ladder checks pass under the new order.

Phone verdict owed: bare plot TEND then PLANT
then WATER labels in hand, ready furrows read
on his farm, rain planting instant waters with
clock running, timer label from watering.
