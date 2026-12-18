extends Resource
## One .tres per recipe. inputs is item id -> amount. Set one output:
## an item (output, into the bag) or a weapon (output_weapon, onto
## the body's weapons list, or the secondary slot). If both are set,
## the weapon wins and the item is ignored, and output_amount is
## shown by the UI but ignored for a weapon. A weapon is crafted
## once: a body that already has it cannot craft another, but
## can_craft with no body cannot check that and returns true.

@export var id := "recipe"
@export var title := "Recipe"
@export var inputs := {}
## A tool the body must carry to use this recipe, but is not consumed:
## a torch to cook with, a workbench to build at. Item id -> amount.
@export var requires := {}
## Skill id the body must have unlocked to craft this, or "" for
## no gate. Read against the body abilities flag of the same name,
## set when the skill applies (crossbow). No body, no craft.
@export var requires_skill := ""
## Lower-tier weapon ids, any one of which must be carried to
## craft this and is consumed by the craft (higher tier weapons
## consume the lower tier, Micheal, all classes).
@export var requires_weapon_any: Array = []
@export var output: Resource
@export var output_weapon: Resource
@export var output_amount := 1
