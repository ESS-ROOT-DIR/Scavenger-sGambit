# Armor Toolkit and Failure Gaps, Round Twelve

Overnight round twelve, 2026-12-19. Modular
extraction plus the genuine gaps round eleven named.
Nothing closes on tree alone; phone verdict owed.

## Extracted: addons/armor_toolkit

One owner for the armor line walk, out of main:
fresh_state, next_armor, costs, can_afford,
try_craft (spends exact, refuses spending nothing),
worn_value, effective_armor (worn replaces base
only when higher, passive rides both sides),
blast_frac. Data tables stay in class_weapons.
Player auto-craft and rival armor crafting share
the walk, so parity is structural.

## Fixed

- Armor survived reset (reproduced before patch):
  _reset_run cleared bag and weapons but never
  armor_id/armor_step, so last run's mithril walked
  into the next run free, slot 4 kept it, and the
  maxed step blocked all armor crafting. Fresh run
  now starts unworn in reset and start, Wukong born
  leather the one exception, hotbar slot 4 clears
  (set_slot now accepts ""), weapon tiers clear.
- Worn-tier rival armor (round eleven named slice):
  rivals never crafted armor at all. Once a second
  each living rival walks its armor line out of its
  own bag through the toolkit, materials spent
  exact, worn value and blast follow the tier,
  passive armor stored so reapply never wipes it.
  Rivals stay Armory-ungated, standing
  interpretation. Dead rivals craft nothing.
- Creature endless scaling (round eleven named):
  hostile creatures scaled on difficulty only and
  stayed loop-zero while rivals looped harder. They
  now take the rival endless table too (loop 2 is
  HP x1.30, damage x1.20). Prey never scales.

## Left for Micheal's call, not guessed

- act_biomes seeded variation wiring: behavior
  slice changing which biome an act wears, needs
  his word and eyes, not a cleanup.
- Pierce, tier-4 fish numbers, store guard/bundle:
  unchanged from round eleven, his calls.

Pin: tests/test_overnight_round12_1219.gd, 16 checks
with positive controls (monk born leather, living
rival crafts mithril after dead refusal, prey flat
while hostiles scale). Eyes:
docs/shots/round12_armor.png, fresh Atlas fists,
slot 4 empty, rivals in frame, no armor skin.
