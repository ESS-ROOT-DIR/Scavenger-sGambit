extends SceneTree
## Round thirty-six (Micheal 2026-12-20 05:12): pricing
## makes sense. Match-obtainable buys with gold, never
## embers. Non-match buys with embers. Farm plots and
## tools may be gold + embers. Reed rod visible, gold.
const Gear := preload("res://game/fishing_gear.gd")
const Bait := preload("res://game/fishing_bait.gd")
const Selection := preload("res://game/fishing_selection.gd")
const Session := preload("res://game/fishing_session.gd")
const Recipes := preload("res://game/farm_recipes.gd")
var failures := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	root.size = Vector2i(1280, 720)
	# Reed rod: gold 1000, no shards, no embers.
	check("reed cost gold 1000",
		int(Gear.RODS["reed"].get("cost_gold", -1)) == 1000,
		Gear.RODS["reed"])
	check("reed no shard cost",
		not Gear.RODS["reed"].has("cost_shards"))
	var v := Gear.can_buy_rod("reed", 1000, false, ["twig"])
	check("reed buyable at 1000 gold",
		bool(v.get("ok", false))
		and int(v.get("cost_gold", -1)) == 1000, v)
	check("reed refused at 999 gold",
		not bool(Gear.can_buy_rod(
			"reed", 999, false, ["twig"]).get("ok", true)))
	# Ironwood rod: gold, furnace gate kept.
	check("ironwood gold priced furnace gated",
		int(Gear.RODS["ironwood"].get("cost_gold", 0)) > 1000
		and str(Gear.can_buy_rod(
			"ironwood", 99999, false, []).get("reason", ""))
			== "needs_furnace", Gear.RODS["ironwood"])
	# Selection buy spends gold only.
	var sel = Selection.new()
	var bought: Dictionary = sel.buy_rod("reed",
		{"shards": 0, "gold": 1500, "embers": 0}, false)
	check("selection reed spends 1000 gold",
		bool(bought.get("ok", false))
		and int(bought["wallet_after"]["gold"]) == 500
		and int(bought["wallet_after"]["embers"]) == 0,
		bought)
	# Bait law: everyday gold, koi lure embers.
	for bait_id in ["worm", "bread", "glow_grub"]:
		check(bait_id + " bait gold",
			str(Bait.BAITS[bait_id]["currency"]) == "gold",
			Bait.BAITS[bait_id])
	check("koi lure embers control",
		str(Bait.BAITS["koi_lure"]["currency"]) == "embers")
	# Farm shop surface: rod rows visible, fertilizer gold,
	# tools and plots dual gold + embers.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 30:
		await process_frame
	farm.meta.gold = 5000
	farm.meta.embers = 100
	farm._show_bag("shop", true)
	for i in 10:
		await process_frame
	var texts := {}
	var stack: Array = [farm]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button:
			texts[n.name] = n.text
		for c in n.get_children():
			stack.append(c)
	check("reed rod row visible gold 1000",
		str(texts.get("RodBuyButton_reed", "")).find(
			"1000 gold") >= 0, texts.keys())
	check("ironwood rod row visible gold",
		str(texts.get("RodBuyButton_ironwood", "")).find(
			"gold") >= 0, texts.get("RodBuyButton_ironwood", ""))
	check("fertilizer gold never embers",
		str(texts.get("FertilizerButton", "")).find("gold") >= 0
		and str(texts.get("FertilizerButton", "")).find(
			"embers") < 0, texts.get("FertilizerButton", ""))
	check("plot quad gold shards premium embers",
		str(texts.get("PlotBuyButton", "")).find("gold") >= 0
		and str(texts.get("PlotBuyButton", "")).find(
			"embers") >= 0, texts.get("PlotBuyButton", ""))
	# Quad refuse: short embers, plot does not sell.
	farm.meta.gold = 100000
	farm.meta.shards = 100000
	farm.meta.gems = 100000
	farm.meta.embers = 0
	var plots_before: int = farm.meta.plot_count
	check("plot refuses short embers",
		not farm.meta.buy_plot()
		and farm.meta.plot_count == plots_before)
	farm.meta.embers = 100
	check("plot buys quad control",
		farm.meta.buy_plot()
		and farm.meta.plot_count == plots_before + 1)
	# Sweeping cast bar: session fraction + quality timing.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var sess = Session.new(rng)
	sess.start_cast("day", 5, "twig", "worm")
	sess.tick(525.0)
	check("sweep fraction center",
		absf(sess.sweep_fraction() - 0.5) < 0.01,
		sess.sweep_fraction())
	var locked: Dictionary = sess.press_use()
	check("center stop perfect",
		str(locked.get("quality", "")) == "perfect", locked)
	var sess2 = Session.new(rng)
	sess2.start_cast("day", 5, "twig", "worm")
	sess2.tick(100.0)
	check("early stop miss",
		str(sess2.press_use().get("quality", "")) == "miss")
	# All elixirs cost embers.
	check("recipe elixirs ember cost",
		Recipes.ember_cost("fire_elixir") > 0
		and Recipes.ember_cost("frost_ward") > 0
		and Recipes.ember_cost("herb_meal") == 0)
	check("elixir craft refuses short embers",
		not Recipes.can_craft("fire_elixir",
			{"ember_pepper": 9, "shadow_cap": 9,
			"spice": 9}, 9, 0)
		and Recipes.can_craft("fire_elixir",
			{"ember_pepper": 9, "shadow_cap": 9,
			"spice": 9}, 9, 99))
	print("failures: %d" % failures)
	quit(1 if failures > 0 else 0)
