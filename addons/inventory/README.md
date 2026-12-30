# Inventory

Vendored from the Hero3D toolbox, shipped subset only:
`item.gd`, `inventory.gd`, and the empty editor plugin shell
(`plugin.gd`/`plugin.cfg`) are byte-identical to the catalog
(GodotSpike) and its mirror (threedassests), consumer script
uids kept. See `VENDORED.md`.

- `item.gd` (Resource): one `.tres` per item type under
  `data/items/`. Exports `id`, `title`, `max_stack` (99; no
  shipped item overrides it, so every stack is 99), `color`,
  `heal`, `heal_percent`, `heal_on_pickup` (no shipped item
  sets it), `damage_mult`/`damage_seconds`, and `value`.
- `inventory.gd` (Node): add as a child named `Inventory`.
  Counts by item id; a slot is one stack of up to `max_stack`.
  `max_slots` caps the bag in stacks. The game sets it to
  `BAG_MAX_SLOTS = 40` for the player and for rivals
  (`game/main.gd`): 40 stacks, 99 per stack. `add(item,
  amount)` takes only what fits and returns the leftover, so
  a full bag never silently eats an item. Also `remove`,
  `count`, `slots_used`, `space_left`, `can_fit`,
  `can_fit_all`, `sell`, and `to_dict`/`from_dict` for saves.
  Signals: `changed`, `sold(id, amount, value)`.

Selling law (Micheal 2026-12-22): no auto-selling, ever, and
the run bag never sells. `inventory.sell()` has no shipped
call site. Act wins and home runs bank materials into
`meta.material_bank` (`game/meta.gd` `bank_materials`, known
materials only, cap 9999 per id); selling is manual at the
farm shop through `shop_assist`, sell-only, exact total paid
whole (`RunEconomy.sell_catalog`, `meta.sell_material`,
oversell refused). Death banks nothing.

Catalog-only modules deliberately not vendored (round 178):
`bag_ui.gd`, `drops.gd`, `loot_table.gd`, `pickup.gd`. The
shipped bag screen is `crafting_hotbar_toolkit` in a run and
`game/bag_state.gd`/`game/backpack_grid.gd` on the farm;
`bag_ui` would duplicate both and its per-cell Sell button
would sell straight out of the run bag, against the law
above. Nothing shipped drops items on the ground: harvest,
kills, caches, and rival loot credit the bag directly, the
gem drop is a custom non-item node, and no item heals on
pickup, so `drops`/`loot_table`/`pickup` would be dead code
whose magnet, hero grace, and despawn would change loot feel
unasked. Bring them only with a shipped surface that uses
them.

```gdscript
const Inventory := preload("res://addons/inventory/inventory.gd")

var bag := Inventory.new()
bag.name = "Inventory"
bag.max_slots = 40
body.add_child(bag)
var leftover: int = bag.add(load("res://data/items/wood.tres"), 5)
```

Junk cannot forge or eat items: a null or blank-id add
returns the full amount as leftover, junk counts read 0, a
junk `max_stack` reads 99, `sell` refuses zero/negative and
orphan rows and never pays negative, and saves store only
clean positive rows.
