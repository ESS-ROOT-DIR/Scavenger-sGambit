extends SceneTree
## Farm redesign verify: no bottom slot buttons, bag seed stays
## in hand, contextual plant/water/slow hoe tend/final pick,
## top HUD seed count + blue water bar + green hoe timer,
## pond refill. Screenshot mid-tend.
## xvfb-run godot --resolution 1280x720 -s tests/plot_farm_verify.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 45:
		await process_frame
	# Fresh spawn has nothing; test stocks up explicitly.
	farm.meta.seeds = 99
	farm.meta.seed_stock = {"herb": 99, "ember_pepper": 99, "gold_wheat": 99}
	farm.meta.gold = 500
	farm.meta.shards = 500
	farm.meta.embers = 100
	farm.meta.hoe_tier = 0
	farm.meta.can_tier = 0
	farm.meta.has_epic_hoe = false
	farm.meta.has_sprinkler = false
	farm.meta.victories = 0
	farm.weather = "clear"
	farm._refresh_hud()
	check("no bottom slot buttons", farm.get("slot_buttons") == null)
	check("top HUD seed count and blue water bar",
		farm.hud_seed != null and farm.hud_water != null
		and farm.hud_seed.text.contains("in hand"),
		farm.hud_seed.text if farm.hud_seed else "no hud")
	# Bag: click a seed type, it stays in hand, menu closes.
	farm._show_bag()
	check("bag opens", farm.bag_panel.visible)
	var seed_button: Button = null
	for node in farm.bag_panel.find_children("*", "Button", true, false):
		if (node as Button).text.contains("Ember Pepper"):
			seed_button = node
	check("bag lists seed types", seed_button != null)
	if seed_button:
		seed_button.pressed.emit()
	check("bag seed stays in hand, menu closes",
		farm.hand_seed == "ember_pepper" and not farm.bag_panel.visible
		and farm.hud_seed.text.contains("Ember Pepper"),
		[farm.hand_seed, farm.hud_seed.text])
	# Contextual ladder on plot 0, Use only.
	farm.meta.farm_plots[0] = {"state": "empty", "planted_at": 0}
	farm.meta.seeds = 5
	farm.meta.water_can = 1
	farm._refresh_crops()
	farm._refresh_hud()
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 0.3)
	farm._on_button("Use")
	check("plant seed in hand",
		farm.meta.farm_plots[0].state in ["seeded", "watered"]
		and str(farm.meta.farm_plots[0].get("seed_kind", "")) == "ember_pepper",
		farm.meta.farm_plots[0])
	farm._on_button("Use")
	check("water contextual, bar drains",
		farm.meta.farm_plots[0].state == "watered"
		and farm.meta.water_can == 0
		and farm.hud_water.value == 0, farm.meta.farm_plots[0])
	# Pond refill.
	farm.player.position = Vector3(farm.pond_pos.x, 0.0, farm.pond_pos.z)
	farm._on_button("Use")
	check("pond refills water bar",
		farm.meta.water_can == farm.meta.water_can_capacity()
		and farm.hud_water.value == farm.hud_water.max_value,
		farm.meta.water_can)
	# Slow hoe tend: bar shows, hoe swings, stage lands at end.
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 0.3)
	farm._on_button("Use")
	check("tend starts hoe and green timer",
		farm.tend_plot == 0 and farm.hoe.visible and farm.hud_hoe.visible)
	farm._update_tend(1.2)
	check("hoe timer mid-swing, not yet advanced",
		farm.hud_hoe.value > 0.0
		and farm.meta.farm_plots[0].state == "watered",
		farm.hud_hoe.value)
	farm.tend_t = 0.6
	farm._update_tend(0.01)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://tests/shots/farm_redesign_tend.png")
	print("FARM REDESIGN SHOT saved ", img.get_size())
	farm._update_tend(farm.tend_seconds() + 1.0)
	check("tend completes to half, hoe away",
		farm.meta.farm_plots[0].state == "half"
		and farm.tend_plot == -1 and not farm.hoe.visible
		and not farm.hud_hoe.visible, farm.meta.farm_plots[0])
	# Clock starts at half. Tends cut 20% each: five finish it.
	check("timer bar floats over half plant",
		not farm.timer_bars[0].is_empty()
		and farm.timer_bars[0]["label"].text == "24h left",
		farm.timer_bars[0])
	check("half starts the clock",
		int(farm.meta.farm_plots[0].get("half_at", 0)) > 0,
		farm.meta.farm_plots[0])
	for cut in 4:
		farm._on_button("Use")
		farm._update_tend(farm.tend_seconds() + 1.0)
	check("four tend cuts not yet full",
		farm.meta.farm_plots[0].state == "half"
		and int(farm.meta.farm_plots[0].get("tend_cuts", 0)) == 4,
		farm.meta.farm_plots[0])
	check("bar fill grows with tend cuts",
		farm.timer_bars[0]["fill"].scale.x > 1.0,
		farm.timer_bars[0]["fill"].scale.x)
	farm._on_button("Use")
	farm._update_tend(farm.tend_seconds() + 1.0)
	check("fifth tend finishes clock to full",
		farm.meta.farm_plots[0].state == "full",
		farm.meta.farm_plots[0])
	var herbs_before: int = farm.meta.farm_herbs
	farm._on_button("Use")
	check("final pick clears empty",
		farm.meta.farm_plots[0].state == "empty"
		and int(farm.meta.crop_stock.get("ember_pepper", 0)) == 2,
		farm.meta.farm_plots[0])
	# Epic hoe halves tend time; bucket tiers 3/9/24.
	check("base tend 30s at rate 1", farm.tend_seconds() > 15.0 and farm.tend_seconds() <= 60.0, farm.tend_seconds())
	var base_tend: float = farm.tend_seconds()
	farm.meta.has_epic_hoe = true
	check("epic hoe tend half", is_equal_approx(farm.tend_seconds(), base_tend * 0.5), farm.tend_seconds())
	farm.meta.has_epic_hoe = false
	farm.meta.can_tier = 0
	check("base bucket 3", farm.meta.water_can_capacity() == 3)
	farm.meta.can_tier = 1
	check("big bucket 9", farm.meta.water_can_capacity() == 9)
	farm.meta.can_tier = 2
	check("epic bucket 24", farm.meta.water_can_capacity() == 24)
	farm.meta.can_tier = 0
	# Sprinkler + auto tender: plant goes straight to half, 12h.
	farm.meta.has_sprinkler = true
	farm.meta.seeds = 5
	farm.meta.water_can = 0
	farm._on_button("Use")
	var sp: Dictionary = farm.meta.farm_plots[0]
	check("sprinkler plant straight to half, no water spent",
		sp.state == "half" and farm.meta.water_can == 0, sp)
	check("sprinkler clock 12h",
		int(sp.get("grow_span", 0)) == 43200, sp)
	check("sprinkler bar says 12h",
		farm.timer_bars[0]["label"].text == "12h left",
		farm.timer_bars[0]["label"].text)
	farm.meta.has_sprinkler = false
	# Pond context: water fills, dock fishes, shore hints.
	var pier: Dictionary = farm.layout["pier"]
	var dock_at: Vector2 = pier["landing"] + pier["dir"] * (float(pier["length"]) * 0.5)
	farm.meta.bait = 3
	farm.pond.bait_stock.add("worm", 3)
	farm._sync_bait()
	farm.meta.water_can = 0
	farm.player.position = Vector3(farm.pond_pos.x, 0.0, farm.pond_pos.z)
	farm._on_button("Use")
	check("in water fills can, no bait spent",
		farm.meta.water_can == farm.meta.water_can_capacity()
		and farm.meta.bait >= 3, farm.meta.bait)
	farm.player.position = Vector3(dock_at.x, 1.0, dock_at.y)
	farm._on_button("Use")
	check("dock Use starts cast", farm.pond.state() != "idle",
		farm.pond.state())
	farm._on_button("Interact")
	farm.meta.water_can = 0
	farm._on_button("Interact")
	check("dock interact does not fill can", farm.meta.water_can == 0)
	# Buy worms: gold minimum bait shop in bag.
	farm.meta.gold = 25
	farm._show_bag("shop")
	var bought := false
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if "Buy Worm" in node.text:
			node.pressed.emit()
			bought = true
	check("buy worms spends gold, +5 bait",
		bought and farm.meta.gold == 15 and farm.meta.bait >= 5,
		[farm.meta.gold, farm.meta.bait])
	# Bait crafting: wheat harvest -> bread bait, eel -> glow grub.
	farm.meta.farm_plots[0] = {"state": "full", "seed_kind": "gold_wheat"}
	farm._refresh_crops()
	var worms_before: int = farm.pond.bait_count("worm")
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.2, 0.5)
	farm._on_button("Use")
	check("wheat harvest stocks wheat + worm",
		int(farm.meta.crop_stock.get("gold_wheat", 0)) == 2
		and farm.pond.bait_count("worm") == worms_before + 1,
		farm.meta.crop_stock)
	farm.meta.fish_stock["eel"] = 1
	farm.bag_panel.visible = false
	farm._show_bag("craft")
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if "Bake bread" in node.text:
			node.pressed.emit()
	check("bake bread bait from wheat",
		farm.pond.bait_count("bread") == 3
		and int(farm.meta.crop_stock.get("gold_wheat", 0)) == 1,
		farm.pond.bait_count("bread"))
	farm.bag_panel.visible = false
	farm._show_bag("craft")
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if "glow grub" in node.text:
			node.pressed.emit()
	check("craft glow grub from eel",
		farm.pond.bait_count("glow_grub") == 2
		and int(farm.meta.fish_stock.get("eel", 0)) == 0,
		farm.pond.bait_count("glow_grub"))
	# Shop tier: beat Normal gate, gold+shards, hoe 25s can 9.
	farm.meta.victories = 0
	farm.meta.gold = 500
	farm.meta.shards = 500
	farm.meta.can_tier = 0
	farm.meta.hoe_tier = 0
	farm._show_bag("shop")
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if "Shop hoe" in node.text or "Watering can (9" in node.text:
			node.pressed.emit()
	check("shop gated before beating Normal",
		farm.meta.hoe_tier == 0 and farm.meta.can_tier == 0
		and farm.meta.gold == 500)
	farm.meta.victories = 1
	farm._show_bag("shop")
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if "Shop hoe" in node.text:
			node.pressed.emit()
	check("shop hoe bought, tend 25s",
		farm.meta.hoe_tier == 1
		and farm.meta.gold == 400 and farm.meta.shards == 460,
		[farm.meta.gold, farm.meta.shards])
	farm._show_bag("shop")
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if "Watering can (9" in node.text:
			node.pressed.emit()
	check("big can bought, 9 slots",
		farm.meta.can_tier == 1 and farm.meta.water_can_capacity() == 9
		and farm.meta.gold == 340 and farm.meta.shards == 435,
		[farm.meta.gold, farm.meta.shards])
	# Bag seed click swaps top HUD icon.
	farm._show_bag()
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if "Gold Wheat" in node.text:
			node.pressed.emit()
	check("bag click swaps HUD seed icon",
		farm.hand_seed == "gold_wheat"
		and "🌾" in farm.hud_seed.text
		and "Gold Wheat" in farm.hud_seed.text, farm.hud_seed.text)
	# Bag/shop split + creative menu.
	farm.meta.gold = 77
	farm._refresh_hud()
	check("shop button top right gold count",
		"Shop" in farm.shop_b.text and "77" in farm.shop_b.text,
		farm.shop_b.text)
	farm._show_bag()
	var bag_has_buy := false
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if node.text.begins_with("Buy "):
			bag_has_buy = true
	check("bag has no buy rows", not bag_has_buy)
	farm._test_mode = true
	farm.bag_panel.visible = false
	farm._show_bag()
	var wheat_before := int(farm.meta.crop_stock.get("gold_wheat", 0))
	var eel_before := int(farm.meta.fish_stock.get("eel", 0))
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if node.text == "+1 🌾 gold_wheat" or node.text == "+1 🐟 eel":
			node.pressed.emit()
	check("creative click adds one to actual bag",
		int(farm.meta.crop_stock.get("gold_wheat", 0)) == wheat_before + 1
		and int(farm.meta.fish_stock.get("eel", 0)) == eel_before + 1)
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if node.text in ["🪣 Can 24 (friendship)", "⛏️ Epic hoe + can",
				"💦 Sprinkler legendary", "🖥️ Home PC", "🎣 Epic rod",
				"🍳 Cook set epic", "🕹️ All cartridges"]:
			node.pressed.emit()
	check("creative grants all gift gear",
		farm.meta.can_tier == 2 and farm.meta.has_epic_hoe
		and farm.meta.has_sprinkler and farm.meta.has_home_pc
		and farm.meta.has_epic_rod and farm.meta.has_cook_set
		and farm.meta.owned_cartridges.size() == 12)
	var affix_before: int = farm.meta.fish_affixes.size()
	var meals_before: int = farm.meta.meals
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if node.text in ["+1 🐟 catfish", "🌶️ Ember Stew"]:
			node.pressed.emit()
	check("fish click rolls visible Diablo affix",
		farm.meta.fish_affixes.size() == affix_before + 1
		and "catfish" in str(farm.meta.fish_affixes[-1]),
		farm.meta.fish_affixes)
	check("food click meal + buff",
		farm.meta.meals == meals_before + 1
		and farm.meta.meal_affix == "damage +12%", farm.meta.meal_affix)
	# Seed stock per kind: shop buy arrives in bag, dev arrives.
	farm.meta.gold = 100
	farm.meta.seed_stock["shadow_cap"] = 0
	farm.bag_panel.visible = false
	farm._show_bag("shop")
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if "Buy Shadow Cap seeds" in node.text:
			node.pressed.emit()
	check("shop seeds arrive in bag stock",
		int(farm.meta.seed_stock.get("shadow_cap", 0)) == 5
		and farm.hand_seed == "shadow_cap"
		and "×5" in farm.hud_seed.text, farm.hud_seed.text)
	farm.bag_panel.visible = false
	farm._show_bag()
	var shadow_seeds: int = int(farm.meta.seed_stock["shadow_cap"])
	for node in farm.bag_panel.find_children("", "Button", true, false):
		if node.text == "+1 🍄 shadow_cap":
			node.pressed.emit()
	check("dev crop click seed arrives too",
		int(farm.meta.seed_stock["shadow_cap"]) == shadow_seeds + 1)
	# Tend tolerance: tiny move/spin continues, far stops.
	farm.meta.farm_plots[0] = {"state": "watered", "seed_kind": "herb", "watered": true}
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 0.3)
	farm._start_tend(0)
	farm.player.position += Vector3(0.6, 0, 0.4)
	farm.player.facing_yaw += PI
	farm._update_tend(0.5)
	check("tiny move and spin keeps tending", farm.tend_plot == 0)
	farm.player.position += Vector3(4.0, 0, 0)
	farm._update_tend(0.5)
	check("walking far stops tending",
		farm.tend_plot == -1 and not farm.hoe.visible
		and farm.meta.farm_plots[0].state == "watered")
	farm.meta.water_can = 0
	farm.player.position = Vector3(farm.pond_pos.x, 0.0, farm.pond_pos.z)
	farm._on_button("Use")
	check("fill shows watering can visual",
		farm.tool.visible and farm.tool_name == "watering_can"
		and farm.meta.water_can == farm.meta.water_can_capacity(),
		farm.tool_name)
	var scrolls: Array = farm.bag_panel.find_children("", "ScrollContainer", true, false)
	check("fat finger scroller present",
		scrolls.size() == 1
		and scrolls[0].get_v_scroll_bar().custom_minimum_size.x >= 40,
		scrolls.size())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
