# Crafting

Recipes turn bag items into a new item or a weapon. Wood and stone
finally have a use. Nothing here is an autoload or a `class_name`:
preload the scripts and instantiate them, the way `demo/gym.gd`
does.

- Add a crafting node (`addons/crafting/crafting.gd`, named
  `Crafting` on the body in the gym) and call
  `craft(recipe, bag, body)` with a recipe `.tres`, the body's
  Inventory node, and the body itself. The body argument matters
  for weapon recipes; item recipes work without it. Signal:
  `crafted(recipe)`.
- One `.tres` per recipe in `data/recipes/`: `inputs` is item id ->
  amount spent, `requires` is item id -> amount that must be
  carried but is not spent (a torch to cook with), and the output
  is either `output` (an item `.tres`, `output_amount` of them into
  the bag) or `output_weapon` (a weapon `.tres` onto the body's
  weapons list, or into the secondary slot when the weapon is
  flagged secondary). A weapon is crafted once: a body that
  already has it cannot craft another. A new recipe is just a new
  file; the gym loads every `.tres` in `data/recipes/`.
- `requires_weapon_any` on a recipe names lower-tier
  weapon title slugs (`"stone_dagger"`): any one must be
  carried and exactly one is consumed by the upgrade
  craft, and an equipped consumed weapon swaps to the
  output. Primary weapon output only; item and
  secondary recipes naming a tier refuse to craft.
- `can_craft(recipe, bag, body)` checks materials, required tools,
  weapon ownership and bag space first. `craft()` is atomic: on
  failure nothing is spent, including when the output has nowhere
  to go and when a weapon recipe has no body or attacker to receive
  it. A partial output is removed before the inputs are refunded,
  so a failed craft cannot duplicate items.
- `craftable(recipes, bag, body)` lists every recipe that can be
  crafted right now, which is what a crafting menu wants.
- The crafting UI exists: `crafting_ui.gd` is a `Control`;
  `bind(recipes, bag, crafting_node)`, then `open()` / `close()`,
  signal `closed`. The gym binds it to the hero's bag and crafting
  node and opens it from the pause menu. Foes get their own
  crafting node from the actor factory and craft through the same
  `craft()` call.

## Stations
`station.gd` (`Station`): timed queue for recipes with `station` and `craft_time` set; instant
`craft()` refuses those. `enqueue / advance / collect / cancel`, `progress()`, `to_dict/from_dict`.

## See also

`recipe_panel` is the generic recipe list/detail panel
(dictionaries in, `craft_requested` out, zero dependencies).
Crafting owns the recipe data and the atomic craft; the panel
only displays have/need counts the host feeds it. The
`crafting_ui.gd` above is the Hero-shaped reference screen.
