extends Node
## Craft from a bag. Atomic: nothing is spent when the craft cannot
## finish, including when the output has nowhere to go in a full bag;
## a partial output is rolled back before the inputs are refunded.
## Two data shapes to avoid: a recipe with both outputs crafts the
## weapon and ignores the item, and a requires entry that overlaps
## inputs is still consumed with the inputs.

const InventoryScript := preload("res://addons/inventory/inventory.gd")

signal crafted(recipe: Resource)

func can_craft(recipe: Resource, bag: Node, body: Node = null) -> bool:
	if recipe == null:
		return false
	if recipe.output == null and recipe.output_weapon == null:
		return false
	for id in recipe.inputs:
		if bag.count(id) < int(recipe.inputs[id]):
			return false
	# A required tool must be carried and is not spent by this check:
	# a torch cooks the meat and stays in the bag for the next piece.
	# (If the same id is also in inputs, craft() spends it as an input.)
	var requires: Dictionary = recipe.get("requires") if recipe.get("requires") != null else {}
	for id in requires:
		if bag.count(id) < int(requires[id]):
			return false
	# Skill gate: the recipe names a skill, the body abilities flag
	# of the same name proves the unlock. Applies to hero manual
	# craft, hero Auto, peers, and factory foes alike, since every
	# craft path passes the body. No body cannot prove it.
	var gate: String = str(recipe.get("requires_skill"))
	if gate != "":
		var gab: Resource = body.get("abilities") if body != null else null
		if gab == null or not bool(gab.get(gate)):
			return false
	# A weapon is crafted once: a body that already has it cannot make
	# another, or it would keep spending sticks and stones on daggers.
	# A secondary weapon is owned in the secondary slot, not the list.
	if recipe.output_weapon != null and body != null:
		var abilities: Resource = body.get("abilities")
		if abilities and recipe.output_weapon in abilities.weapons:
			return false
		if bool(recipe.output_weapon.get("secondary")):
			var attacker: Node = body.get_node_or_null("Attacker")
			if attacker != null and attacker.secondary_weapon == recipe.output_weapon:
				return false
	# Higher tier weapon: lower tier required, consumed on craft.
	var need_weapon: Array = recipe.get("requires_weapon_any") if recipe.get("requires_weapon_any") != null else []
	if not need_weapon.is_empty():
		if body == null:
			return false
		var wab: Resource = body.get("abilities")
		if wab == null or not wab.weapons.any(func(w):
				return _weapon_id(str(w.title)) in need_weapon):
			return false
	if recipe.output != null:
		return _fits(recipe, bag)
	return true

static func _weapon_id(title: String) -> String:
	var id := title.to_lower().replace(" ", "_")
	return {"hunting_bow": "bow", "iron_bomb": "bomb",
		"mithril_rocket": "cluster_bomb"}.get(id, id)

## True when the output was made. False spends nothing.
func craft(recipe: Resource, bag: Node, body: Node = null) -> bool:
	if not can_craft(recipe, bag, body):
		return false
	var spent := {}
	for id in recipe.inputs:
		spent[id] = bag.items.get(id)
		bag.remove(id, int(recipe.inputs[id]))
	if recipe.output_weapon != null:
		# A secondary weapon goes in the secondary slot, not the primary
		# list. The sling is the secondary: crafting it fills the slot.
		if bool(recipe.output_weapon.get("secondary")):
			var attacker: Node = body.get_node_or_null("Attacker") if body != null else null
			if attacker == null:
				for id in spent:
					bag.add(spent[id], int(recipe.inputs[id]))
				return false
			if attacker.secondary_weapon != null and str(attacker.secondary_weapon.get("title")).to_lower().contains("sling"):
				var rope_item: Resource = load("res://data/items/rope.tres")
				if rope_item:
					bag.add(rope_item, 2)
			attacker.secondary_weapon = recipe.output_weapon
			crafted.emit(recipe)
			return true
		var abilities: Resource = body.get("abilities") if body != null else null
		if abilities == null:
			for id in spent:
				bag.add(spent[id], int(recipe.inputs[id]))
			return false
		# Consume the lower tier this upgrade required.
		var need_weapon: Array = recipe.get("requires_weapon_any") if recipe.get("requires_weapon_any") != null else []
		if not need_weapon.is_empty():
			abilities.weapons = abilities.weapons.filter(func(w):
				return _weapon_id(str(w.title)) not in need_weapon)
		abilities.weapons.append(recipe.output_weapon)
		var attacker2: Node = body.get_node_or_null("Attacker") if body != null else null
		if attacker2 != null and attacker2.weapon != null and _weapon_id(str(attacker2.weapon.title)) in need_weapon:
			attacker2.weapon = recipe.output_weapon
		crafted.emit(recipe)
		return true
	var left: int = bag.add(recipe.output, recipe.output_amount)
	if left > 0:
		# Should not happen after can_craft, but never eat the inputs
		# for it, and never keep the partial output either: refund
		# plus partial output duplicates items (audit A-04).
		var made: int = recipe.output_amount - left
		if made > 0:
			bag.remove(recipe.output.id, made)
		for id in spent:
			bag.add(spent[id], int(recipe.inputs[id]))
		return false
	crafted.emit(recipe)
	return true

## Every recipe in the list the bag can afford right now.
func craftable(recipes: Array, bag: Node, body: Node = null) -> Array:
	var out := []
	for recipe in recipes:
		if can_craft(recipe, bag, body):
			out.append(recipe)
	return out

## The output fits if a dry run on a copy of the bag takes it all.
func _fits(recipe: Resource, bag: Node) -> bool:
	var copy: Node = InventoryScript.new()
	copy.max_slots = bag.max_slots
	copy.counts = bag.counts.duplicate()
	copy.items = bag.items.duplicate()
	var left: int = copy.add(recipe.output, recipe.output_amount)
	copy.free()
	return left == 0
