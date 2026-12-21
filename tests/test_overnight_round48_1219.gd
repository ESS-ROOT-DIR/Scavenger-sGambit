extends SceneTree
## Round forty-eight (Micheal 2026-12-20 09:10 EST):
## "owned ingredients don't need to be shown in oven,
## elixer, or grill menus, not up top, nor in the
## button itself. the coloring and selecting options
## should speak for themselves. instead, a description
## of what your making, succinct, eyes on."
var failures := 0
func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _cooking_buttons(farm: Node) -> Array:
	var out: Array = []
	var stack: Array = [farm.bag_panel]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and (n.name.begins_with("MealCraftButton_")
				or n.name.begins_with("RecipeCraftButton_")
				or n.name in ["BreadBaitButton",
					"GlowGrubButton", "BrewElixirButton",
					"GrillMealButton"]):
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out

func _set_stock(farm: Node, rich: bool) -> void:
	var n := 99 if rich else 0
	farm.meta.crop_stock = {"gold_wheat": n, "berry": n,
		"swift_mint": n, "ember_pepper": n,
		"shadow_cap": n, "frost_mint": n,
		"grilled_fish_grey": n, "grilled_fish_green": n,
		"grilled_fish_blue": n}
	farm.meta.farm_herbs = n
	farm.meta.embers = n
	farm.meta.fish_stock = {"chub": n, "eel": n, "catfish": n}
	farm.meta.recipe_stock = {}
	farm.meta.food_stock = {}
	farm.meta.potions = 0
	farm.meta.meals = 0

func _shop_button(matches: Node, prefix: String) -> Button:
	var stack: Array = [matches]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and n.text.begins_with(prefix):
			return n
		for c in n.get_children():
			stack.append(c)
	return null

func _has_lock(b: Button) -> bool:
	for c in b.get_children():
		if c is TextureRect:
			return true
	return false

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 12:
		await process_frame
	# Positive control: bag header still tallies owned
	# embers/gold. Only cooking menus drop the counts.
	_set_stock(farm, true)
	farm._show_bag("bag", true)
	await process_frame
	var bag_title: Label = farm.bag_panel.find_child(
		"PanelTitle", true, false)
	check("control bag header still tallies",
		bag_title != null and "embers" in bag_title.text
		and farm.bag_panel.find_child(
			"PanelStock", true, false) != null,
		bag_title.text if bag_title else "missing")
	for mode in ["grill", "cauldron", "oven"]:
		_set_stock(farm, true)
		farm._show_bag(mode, true)
		await process_frame
		var buttons := _cooking_buttons(farm)
		var title: Label = farm.bag_panel.find_child(
			"PanelTitle", true, false)
		var owned := []
		var undescribed := []
		var long_rows := []
		for b in buttons:
			var t: String = b.text
			if "(have" in t or " have " in t \
					or " made)" in t or "meals " in t:
				owned.append(t)
			if "—" not in t or t.length() < 24:
				undescribed.append(t)
			if t.length() > 115:
				long_rows.append(t)
		check(mode + " rows present, no owned counts",
			buttons.size() >= 3 and owned.is_empty(),
			[buttons.size(), owned])
		check(mode + " header no owned tally",
			title != null and "have" not in title.text
			and "embers" not in title.text
			and farm.bag_panel.find_child(
				"PanelStock", true, false) == null,
			title.text if title else "missing")
		check(mode + " every row succinct description",
			undescribed.is_empty() and long_rows.is_empty(),
			[undescribed, long_rows])
	# Grey/lit speaks: same row grey when short of
	# materials, lit green when craftable. No counts
	# needed to read it.
	_set_stock(farm, false)
	farm._show_bag("oven", true)
	await process_frame
	var poor: Button = farm.bag_panel.find_child(
		"MealCraftButton_legendary", true, false)
	var grey: Color = poor.modulate if poor else Color.WHITE
	var poor_found := poor != null
	_set_stock(farm, true)
	farm._show_bag("oven", true)
	await process_frame
	var rich_b: Button = farm.bag_panel.find_child(
		"MealCraftButton_legendary", true, false)
	check("grey when short, lit when craftable",
		poor_found and rich_b != null
		and grey == farm.READY_GREY
		and rich_b.modulate == farm.READY_GREEN,
		[grey, rich_b.modulate if rich_b else "missing"])
	# Shard shop locks (Micheal 09:10 EST): lock icon
	# only while the difficulty gate is unmet. Gate
	# beaten but shards short: no lock. Purchasable:
	# no lock, green highlight.
	var matches = load("res://game/matches.tscn").instantiate()
	root.add_child(matches)
	for i in 8:
		await process_frame
	matches._meta.victories_by_difficulty = {0: 1}
	matches._meta.unlocks = []
	matches._meta.shards = 0
	matches._meta.season_week = matches._meta.week_key_now()
	matches._show_shard_shop()
	await process_frame
	var vulcan := _shop_button(matches, "Unlock Vulcan")
	var vesta := _shop_button(matches, "Unlock Vesta")
	check("gate beaten, shards short: lock removed",
		vulcan != null and not _has_lock(vulcan),
		vulcan.text if vulcan else "missing")
	check("gate unmet: lock stays",
		vesta != null and _has_lock(vesta),
		vesta.text if vesta else "missing")
	matches._meta.shards = 99999
	matches._show_shard_shop()
	await process_frame
	var vulcan_rich := _shop_button(matches, "Unlock Vulcan")
	check("purchasable: no lock, green highlight",
		vulcan_rich != null and not _has_lock(vulcan_rich)
		and not vulcan_rich.disabled
		and vulcan_rich.modulate == Color(0.55, 1.0, 0.6),
		[vulcan_rich.modulate if vulcan_rich else "missing"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
