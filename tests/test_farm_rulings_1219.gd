extends SceneTree
## Micheal farm rulings 2026-12-19: bobber skin, plot
## fence vegetation clear, crop clock exactly 24h,
## recipes elixirs foods bread synergy class relic
## one each, crafting, buff icons top right with no
## premium or Soul Shards on farm, store layout gold.
const Recipes := preload("res://game/farm_recipes.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")
const Layout := preload("res://game/farm_layout.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Recipes: bread, foods, elixirs, one per synergy tag.
	var tags := {}
	var kinds := {}
	for id in Recipes.ORDER:
		tags[str(Recipes.recipe(id)["tag"])] = true
		kinds[str(Recipes.recipe(id)["kind"])] = true
	check("recipes cover bread food elixir",
		kinds.has("bread") and kinds.has("food")
		and kinds.has("elixir"), kinds)
	check("one recipe each synergy tag",
		tags.size() == 5 and tags.has("storm")
		and tags.has("auto") and tags.has("dash")
		and tags.has("blood") and tags.has("crit"), tags)
	# Crafting spends crop stock, refusal spends nothing.
	var stock := {"gold_wheat": 2, "ember_pepper": 2}
	check("loaf craftable from wheat",
		Recipes.can_craft("golden_loaf", stock, 0))
	var herbs := Recipes.spend("golden_loaf", stock, 3)
	check("craft spends exact ingredients",
		int(stock["gold_wheat"]) == 0 and herbs == 3, stock)
	check("refusal spends nothing",
		not Recipes.can_craft("golden_loaf", stock, 3)
		and Recipes.spend("golden_loaf", stock, 3) == 3
		and int(stock["ember_pepper"]) == 2)
	# Synergy class or kept relic, effect and duration up.
	check("synergy fires class tag",
		Recipes.synergy_fires("fire_elixir", "crit", ""))
	check("synergy fires kept relic tag",
		Recipes.synergy_fires("fire_elixir", "dash", "crit"))
	check("synergy misses other tags",
		not Recipes.synergy_fires("fire_elixir", "dash", "storm"))
	check("synergy effect and duration up",
		Recipes.effect("fire_elixir", true)["damage"]
			> Recipes.effect("fire_elixir", false)["damage"]
		and Recipes.duration_sec(true) == 1800
		and Recipes.duration_sec(false) == 1200
		and Recipes.duration_sec(false, "fire_elixir") == 3600)
	# Crop clock exactly 24h, every crop and season.
	check("crop timer exactly twenty four hours",
		PlotStages.HALF_GROW_SECONDS == 86400
		and PlotStages.normalized_grow_span(
			{"state": "half", "seed_kind": "herb",
				"grow_span": 57600}) == 86400)
	check("crop timers same by crop",
		PlotStages.normalized_grow_span(
			{"state": "half", "seed_kind": "gold_wheat",
				"grow_span": 276480}) == 86400
		and PlotStages.normalized_grow_span(
			{"state": "half", "seed_kind": "shadow_cap",
				"grow_span": 518400}) == 86400)
	check("sprinkler timer twelve hour exception",
		PlotStages.normalized_grow_span(
			{"state": "half", "grow_span": 43200,
				"sprinkler_clock": true}) == 43200)
	# Live farm: bobber skin, vegetation clear, cluster,
	# store layout, recipe eat synergy.
	var farm: Node = load("res://game/farm.tscn").instantiate()
	get_root().add_child(farm)
	await process_frame
	await process_frame
	var bob_names: Array = []
	for child in farm.bobber.get_children():
		bob_names.append(str(child.name))
	check("bobber skin red white stem tip",
		"BobberBody" in bob_names and "BobberCap" in bob_names
		and "BobberRing" in bob_names
		and "BobberStem" in bob_names
		and "BobberTip" in bob_names, bob_names)
	var rects := [
		Rect2(Layout.FIELD_AT - Vector2(3.4, 3.4), Vector2(6.8, 6.8)),
		Rect2(Layout.FIELD2_AT - Vector2(3.4, 3.4), Vector2(6.8, 6.8))]
	var inside := 0
	var stack: Array = [farm]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D and node != farm.bobber:
			var at := Vector2(node.global_position.x,
				node.global_position.z)
			# Dressing cones/balls sit at ground height;
			# plot beds and fence parts are named/built
			# elsewhere, count only unnamed dressing.
			if node.get_parent() == farm \
					and at.distance_to(Layout.FIELD_AT) > 0.6 \
					and at.distance_to(Layout.FIELD2_AT) > 0.6 \
					and node.global_position.y > -0.2 \
					and node.global_position.y < 1.0 \
					and (str(node.name).begins_with("@MeshInstance")
					or str(node.name) == "MeshInstance3D"):
				for rect in rects:
					if rect.has_point(at):
						inside += 1
		for child in node.get_children():
			stack.append(child)
	check("vegetation clear inside fences", inside == 0, inside)
	farm.meta.gems = 987
	farm.meta.shards = 654
	var farm_panel = farm.find_child("FarmStatusPanel",
		true, false)
	check("buff cluster no premium shards farm",
		farm_panel != null
		and "987" not in farm.buff_cluster_text()
		and "654" not in farm.buff_cluster_text()
		and "premium" not in farm.buff_cluster_text()
		and "shard" not in farm.buff_cluster_text()
		and farm_panel.anchor_left == 0.0
		and farm_panel.anchor_top == 0.0,
		farm.buff_cluster_text())
	farm.meta.gold = 777
	farm._show_bag("shop")
	var texts: Array = []
	var stack2: Array = [farm.bag_panel]
	while not stack2.is_empty():
		var node2: Node = stack2.pop_back()
		if node2 is Label or node2 is Button:
			texts.append(str(node2.text))
		for child2 in node2.get_children():
			stack2.append(child2)
	var joined := "\n".join(texts)
	check("farm store layout gold sections",
		"Farm Store" in joined and "777" in joined
		and "Seeds" in joined and "Bait" in joined
		and "Tools and plots" in joined
		and "Supplies" in joined)
	# Crafting mode deleted round forty-one; recipes
	# list at their stations (oven + cauldron here).
	farm._show_bag("oven")
	texts.clear()
	stack2 = [farm.bag_panel]
	while not stack2.is_empty():
		var node3: Node = stack2.pop_back()
		if node3 is Label or node3 is Button:
			texts.append(str(node3.text))
		for child3 in node3.get_children():
			stack2.append(child3)
	joined = "\n".join(texts)
	farm._show_bag("cauldron")
	texts.clear()
	stack2 = [farm.bag_panel]
	while not stack2.is_empty():
		var node4: Node = stack2.pop_back()
		if node4 is Label or node4 is Button:
			texts.append(str(node4.text))
		for child4 in node4.get_children():
			stack2.append(child4)
	joined += "\n" + "\n".join(texts)
	check("crafting lists recipes",
		"Golden Loaf" in joined and "Fire Elixir" in joined
		and "Storm Tea" in joined and "[blood]" in joined)
	farm.meta.last_class = "archer" # crit archetype
	check("recipe synergy by class live",
		farm.recipe_synergy("fire_elixir")
		and not farm.recipe_synergy("storm_tea"))
	print("failures: ", failures)
	quit(1 if failures else 0)
