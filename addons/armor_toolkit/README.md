# armor_toolkit

Armor progression walk, table-passing. The caller owns
all game data; this is the walk both sides share.

- Set `lines`, `recipes`, `tier_order`, `values`,
  `base_armor`, and `born` tables on an instance.
- `fresh_state` / `next_armor` / `can_afford` /
  `try_craft(bag, class_id, step)` walk the line;
  bags are duck-typed `count(id)` / `remove(id, n)`.
  Unknown armor and empty recipes never craft free.
- `worn_value`, `effective_armor` (worn replaces base
  only when higher, passive rides both sides),
  `tier_of`, `blast_frac` (caller callable, clamped),
  `roll_affix` (caller roller at high tiers, plain
  below), `title_of`, `cost_text`.

Install: copy the folder, one preload line.
Tested by `tests/test_armor_toolkit.gd`.

Junk is inert, never a script error: ids trim and
junk ids read absent, costs are the clean positive
subset (never a free craft), values/base/passive
clamp finite, and junk bag counts or wrong-arity
bag/blast/affix seams refuse or read shipped.

Round 144: armor junk values are inert
(Variant entry points and caller vars,
bool/string is not step/passive, padded/
StringName table keys hit, junk min-tier/
plain affix/blast read shipped).

Round 183: armor junk second pass is inert
(string/container step, passive, costs, and
values land, wrapped ids/tables/bag/hooks
land, bool is not a number, junk refused).
