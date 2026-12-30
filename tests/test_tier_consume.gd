extends SceneTree
## Higher tier weapons require and consume lower tier, all classes.
const CW := preload("res://game/class_weapons.gd")
const Crafting := preload("res://addons/crafting/crafting.gd")
const Inventory := preload("res://addons/inventory/inventory.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _weapon_id(title: String) -> String:
	var id := title.to_lower().replace(" ", "_")
	return {"hunting_bow": "bow", "iron_bomb": "bomb",
		"mithril_rocket": "cluster_bomb"}.get(id, id)

func _init() -> void:
	var crafting: Node = Crafting.new()
	root.add_child(crafting)
	for class_id in CW.LINES:
		var line: Array = CW.LINES[class_id]
		# Full chain: starting weapon (Artemis) or tier1 craft,
		# then each next tier requires and consumes the previous.
		var body: Node = load("res://game/rival.gd").new()
		body.setup("Pin", Color.WHITE, class_id, 0)
		root.add_child(body)
		var abilities: Resource = body.abilities
		abilities.weapons.clear()
		var bag: Node = body.bag
		bag.max_slots = 0
		for id in ["wood", "stone", "iron_ore", "mithril", "herb", "hide",
				"heartwood", "ironwood", "rope"]:
			bag.add(load("res://data/items/%s.tres" % id), 99)
		var prev: String = str(CW.STARTING.get(class_id, ""))
		if prev != "":
			abilities.weapons.append(load("res://data/weapons/%s.tres" % prev))
		for tier_id in line:
			# In-line starter (Hyperion iron chakram): tiers at
			# or below the start are inherent, never crafted.
			if prev in line and line.find(tier_id) <= line.find(prev):
				continue
			var recipe: Resource = load("res://data/recipes/%s.tres" % tier_id)
			if prev == "":
				check(class_id + " " + tier_id + " first craft no prerequisite",
					crafting.can_craft(recipe, bag, body))
			else:
				check(class_id + " " + tier_id + " requires " + prev,
					{"bomb": "iron_bomb"}.get(prev, prev) in recipe.requires_weapon_any, recipe.requires_weapon_any)
			check(class_id + " craft " + tier_id, crafting.craft(recipe, bag, body))
			var owned: Array = abilities.weapons.map(func(w): return _weapon_id(str(w.title)))
			check(class_id + " owns " + tier_id, tier_id in owned, owned)
			if prev != "":
				check(class_id + " " + tier_id + " consumed " + prev,
					prev not in owned, owned)
			prev = tier_id
		# Skipping is refused: fresh body, top tier recipe, no lower.
		var skip_body: Node = load("res://game/rival.gd").new()
		skip_body.setup("Skip", Color.WHITE, class_id, 0)
		root.add_child(skip_body)
		skip_body.abilities.weapons.clear()
		var top_recipe: Resource = load("res://data/recipes/%s.tres" % line[line.size() - 1])
		check(class_id + " cannot skip to top tier",
			not crafting.can_craft(top_recipe, bag, skip_body))
		body.queue_free()
		skip_body.queue_free()
	print("FAILURES ", failures)
	quit(1 if failures else 0)
