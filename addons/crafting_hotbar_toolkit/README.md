# Crafting/hotbar panels toolkit

Modular crafting/hotbar panels for Scavenger's Gambit
(chunk 3). Caller-applies: the game owns panel open/close
state, inventory mutation, relic ownership, and healing;
this addon owns the bag display lines and the Backpack
(craft) and Bag panel bodies that feed the hotbar
consumable slots. Hotbar construction itself lives in
the HUD toolkit (chunk 2). Data in, render out,
consumable use out as hook calls.

Install in one line:

```gdscript
const CraftingHotbarToolkit := preload("res://addons/crafting_hotbar_toolkit/crafting_hotbar_toolkit.gd")
```

Use:

- `CraftingHotbarToolkit.bag_lines(bag, seed_stock,
  bait_stock, fertilizer)` returns display lines in order:
  proper item names, seed stock, bait, fertilizer. Zero
  counts never list; a null bag reads as empty; unknown
  seed kinds fall back to a capitalized name.
- `CraftingHotbarToolkit.build_craft_panel(box, lines,
  class_title, relic_titles)` appends the Backpack tally
  label (or `Empty`) and the class relic titles label
  only when any are owned.
- `CraftingHotbarToolkit.build_bag_panel(lines,
  class_title, relic_lines, bandage_count,
  cooked_meat_count, panel_button, on_bandage,
  on_cooked_meat)` appends relic rows, `Empty` only when
  bag and relics are both empty, bag lines, and the
  bandage/cooked meat use rows when stocked.
  `panel_button(text, enabled, action)` is the caller's
  button factory; missing hooks render inert rows.

Pin: `tests/test_crafting_hotbar_toolkit.gd`.
