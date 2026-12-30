# crafting_hotbar_toolkit

Caller-applies panels that feed hotbar consumable slots.
The caller owns panel open/close state, inventory
mutation, collection ownership, and healing; this owns
the bag display lines and the craft (backpack) and bag
panel bodies. Data in, render out.

- `bag_lines(bag)` returns display lines in table order:
  proper item names, collected only; zero counts never
  list, a null bag reads as empty.
- `build_craft_panel(box, lines, class_title,
  relic_titles)` appends the tally label (or the empty
  text) and the collection titles label only when any
  are owned.
- `build_bag_panel(lines, panel_button)` appends the
  lines as disabled rows, empty text when nothing found.
  `panel_button(text, enabled, action)` is the caller's
  button factory.
- Item table (`bag_item_names`), `empty_text`,
  `collection_label`, and `font_size` are caller vars.

Install: copy the folder, one preload line.
Tested by `tests/test_crafting_hotbar_toolkit.gd`.

Junk is inert, never a dump: junk bag counts
(dict/NAN/string) list nothing, huge counts cap,
junk table ids/names and junk lines/titles are
skipped (numbers still stringify), blank empty text
reads shipped, blank collection label adds no
prefix, font size clamps, and wrong-arity
bag/factory seams are inert.

Round 146: crafting/hotbar junk values are inert
(Variant entry points and caller vars,
bool/string is not font/text, padded/StringName
rows, lines and titles land, wrong-arity bag
count seam inert).

Round 185: crafting/hotbar junk second pass
is inert (string/container counts and font
land, wrapped rows/table/bag/box/factory
land, bool is not a number, junk shipped).
