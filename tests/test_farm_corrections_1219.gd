extends SceneTree
## Micheal corrections 2026-12-19: use the sexy Soul
## Shard icon in matches, premium and shards are not
## farm HUD/store wallet, crop clock exactly 24h as
## discussed before (sprinkler auto tender 12h).
const HudToolkit := preload("res://addons/hud_toolkit/hud_toolkit.gd")
const PlotStages := preload("res://game/plot_stage_visuals.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Match HUD: painted Soul Shard medallion, count only.
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var shard_icon := TextureRect.new()
	shard_icon.name = "SoulShardIcon"
	shard_icon.texture = load("res://assets/icons/soul_shard.png")
	shard_icon.custom_minimum_size = Vector2(40, 40)
	shard_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shard_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shard_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kit = HudToolkit.new()
	var nodes: Dictionary = kit.build(layer,
		Control.new(), Control.new(), shard_icon)
	check("soul shard icon in match wallet",
		nodes.get("currency_b_icon") == shard_icon
		and shard_icon.get_parent().get_parent() == nodes["wallet_b_panel"]
		and shard_icon.get_index()
			< nodes["currency_b_hud"].get_index())
	check("soul shard icon is painted asset",
		shard_icon.texture != null
		and shard_icon.texture.resource_path.ends_with(
			"assets/icons/soul_shard.png")
		and shard_icon.custom_minimum_size == Vector2(40, 40),
		shard_icon.texture.resource_path
			if shard_icon.texture else "no texture")
	kit.update(nodes, {"health": 100.0,
		"max_health": 100.0, "started": true,
		"revealed": true, "class_title": "Atlas",
		"class_id": "shield", "portrait_class": "shield",
		"level": 1, "xp": 0, "xp_per_level": 65,
		"currency_a": 7, "currency_b": 123, "buffs": [],
		"hud_text": "Act 1"})
	check("shard count beside icon no glyph",
		nodes["currency_b_hud"].text == "123"
		and nodes["currency_a_hud"].text == "7",
		[nodes["currency_b_hud"].text, nodes["currency_a_hud"].text])
	# Crop clock exact law, pure plot math.
	var now := 1000000
	var plot := {"state": "half", "half_at": now,
		"seed_kind": "shadow_cap", "grow_span": 518400}
	check("crop span exactly twenty four hours",
		PlotStages.HALF_GROW_SECONDS == 86400
		and PlotStages.normalized_grow_span(plot) == 86400,
		PlotStages.normalized_grow_span(plot))
	check("old seasonal span reads half at twelve hours",
		absf(PlotStages.clock_progress(plot, now + 43200)
			- 0.5) < 0.001,
		PlotStages.clock_progress(plot, now + 43200))
	check("crop full exactly at twenty four hours",
		PlotStages.clock_progress(plot, now + 86399) < 1.0
		and PlotStages.clock_progress(plot, now + 86400) >= 1.0)
	var sprinkler_plot := {"state": "half", "half_at": now,
		"grow_span": 43200, "sprinkler_clock": true}
	check("sprinkler clock stays twelve hours",
		PlotStages.normalized_grow_span(sprinkler_plot) == 43200
		and absf(PlotStages.clock_progress(
			sprinkler_plot, now + 21600) - 0.5) < 0.001)
	# Live farm: no premium/shards wallet, buffs remain.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.gold = 777
	farm.meta.gems = 987
	farm.meta.shards = 654
	farm.meta.embers = 33
	farm.meta.active_food = "hearty"
	farm.meta.active_food_until = int(
		Time.get_unix_time_from_system()) + 900
	farm.meta.active_food_death_only = false
	farm._refresh_hud()
	var cluster: String = farm.buff_cluster_text()
	check("farm cluster buffs only no premium shards",
		"15m" in cluster and "987" not in cluster
		and "654" not in cluster
		and "premium" not in cluster
		and "shard" not in cluster, cluster)
	farm._show_bag("shop")
	var title := ""
	for node in farm.bag_panel.find_children(
			"*", "Label", true, false):
		if str(node.text).begins_with("🛒 Farm Shop"):
			title = str(node.text)
	check("farm store title gold embers only",
		"777" in title and "33" in title
		and "987" not in title and "654" not in title
		and "premium" not in title
		and "soul shards" not in title, title)
	# Live first tend: every crop starts the 24h clock.
	farm.meta.has_sprinkler = false
	farm.meta.fertilizer = 0
	farm.meta.farm_plots[0] = {"state": "watered",
		"seed_kind": "shadow_cap", "watered": true,
		"fertilized": false, "grow_span": 518400}
	farm._refresh_crops()
	farm.player.position = farm.plot_pos[0] + Vector3(0, 0.5, 0.3)
	farm._on_button("Action")
	farm._update_tend(farm.tend_seconds() + 1.0)
	var live_plot: Dictionary = farm.meta.farm_plots[0]
	check("first tend sets exact twenty four hour span",
		live_plot.state == "half"
		and int(live_plot.get("grow_span", 0)) == 86400
		and not bool(live_plot.get("sprinkler_clock", false)),
		live_plot)
	check("timer bar reads twenty four hours",
		farm.timer_bars[0]["label"].text == "24h left",
		farm.timer_bars[0]["label"].text)
	# Existing seasonal half plot normalizes on refresh.
	farm.meta.farm_plots[0] = {"state": "half",
		"seed_kind": "shadow_cap", "watered": true,
		"half_at": int(Time.get_unix_time_from_system()),
		"grow_span": 518400, "tend_cuts": 0,
		"tend_cut_total": 0.0, "rain_bonus": 0.0}
	farm._refresh_crops()
	farm._refresh_timer_bar(0)
	check("existing seasonal plot timer normalized",
		int(farm.timer_bars[0].get("span", 0)) == 86400
		and farm.timer_bars[0]["label"].text == "24h left",
		[farm.timer_bars[0].get("span", 0),
			farm.timer_bars[0]["label"].text])
	# Sprinkler plant remains the 12h exception.
	farm.meta.has_sprinkler = true
	farm.meta.seeds = 5
	farm.meta.seed_stock = {"herb": 5}
	farm.hand_seed = "herb"
	farm.meta.farm_plots[0] = {"state": "empty", "planted_at": 0}
	farm._refresh_crops()
	farm._on_button("Action")
	live_plot = farm.meta.farm_plots[0]
	check("sprinkler plant exact twelve hour exception",
		live_plot.state == "half"
		and int(live_plot.get("grow_span", 0)) == 43200
		and bool(live_plot.get("sprinkler_clock", false)),
		live_plot)
	farm.meta.has_sprinkler = false
	# Fish dinner buff visible (Micheal 2026-12-19):
	# eating a grilled fish meal starts the basic meal
	# buff and the chip shows without another refresh.
	farm.meta.meals = 2
	farm.meta.active_food = ""
	farm.meta.active_food_until = 0
	farm.meta.meal_double_ready = false
	farm._refresh_hud()
	var buffs_label = farm.find_child("FarmBuffsLabel",
		true, false)
	check("no buff chip before fish dinner",
		buffs_label != null
		and buffs_label.text == "No battle buffs on you.",
		buffs_label.text if buffs_label else "none")
	farm._show_bag("bag")
	var dinner_b: Button = null
	for node in farm.bag_panel.find_children(
			"*", "Button", true, false):
		if str(node.text).begins_with("🍲 Eat fish dinner"):
			dinner_b = node
	check("fish dinner eat button in bag", dinner_b != null)
	if dinner_b:
		dinner_b.pressed.emit()
	check("fish dinner starts basic buff clock",
		farm.meta.meals == 1
		and farm.meta.active_food == "basic"
		and farm.meta.active_food_until
			> int(Time.get_unix_time_from_system()) + 1000,
		[farm.meta.meals, farm.meta.active_food,
		farm.meta.active_food_until])
	check("fish dinner buff chip visible at once",
		buffs_label != null
		and "Basic Meal" in buffs_label.text
		and "20m left" in buffs_label.text,
		buffs_label.text if buffs_label else "none")
	print("failures: ", failures)
	quit(1 if failures else 0)
