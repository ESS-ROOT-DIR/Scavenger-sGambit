extends SceneTree
## Lag probe end Act 1 + store split (Micheal 2026-12-18).
## Lag: census stable, CPU/draw roots bounded. Store: premium
## cash Gem Store only, lifetime, Rewards farm + Gem Store,
## no Gem Store stuff on farm, farm shop styled.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1

func _texts(node: Node, out: Array) -> void:
	if node is Button or node is Label:
		out.append(str(node.get("text")))
	for c in node.get_children():
		_texts(c, out)

func _init() -> void:
	# Meta lifetime + legacy migration.
	var Meta = load("res://game/meta.gd")
	var m = Meta.new()
	m.apply_parsed({"starter_pack_until": 123456})
	check("legacy weekly starter migrates to lifetime owned",
		m.starter_pack_owned and m.reward_extras_active(99999999))
	var m2 = Meta.new()
	m2.starter_first_seen_unix = 1000000
	check("starter 99 first week 199 after, one-time life label",
		m2.starter_pack_price_cents(1000000) == 99
		and m2.starter_pack_price_cents(1000000 + Meta.STARTER_WEEK_SEC) == 199
		and m2.starter_pack_label(1000000).contains("one-time")
		and m2.starter_pack_label(1000000).contains("for life"),
		m2.starter_pack_label(1000000))
	check("remove ads 499 one-time life label",
		m2.remove_ads_label().contains("$4.99")
		and m2.remove_ads_label().contains("one-time for life"),
		m2.remove_ads_label())

	# Main lag bounds.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._meta.drafted_relics = []
	main._meta.kept_relic = {}
	main._meta.class_relics = {}
	main._reset_run(false)
	main._transition_stage = -1
	main._transition_left = 0.0
	main.build_act(0)
	await physics_frame
	var herbs: Array = main._resource_candidates(main._player, "herb")
	check("resource candidates bounded nearest 8",
		herbs.size() <= 8 and herbs.size() > 0, herbs.size())
	var ordered := true
	for i in range(1, herbs.size()):
		if main._player.global_position.distance_squared_to(herbs[i].global_position) \
				< main._player.global_position.distance_squared_to(herbs[i - 1].global_position):
			ordered = false
	check("resource candidates nearest first", ordered)
	var max_cull := 0.0
	var culled := 0
	var stack: Array = [main]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children(): stack.append(c)
		if n is MeshInstance3D and (n as MeshInstance3D).visibility_range_end > 0.0:
			culled += 1
			max_cull = maxf(max_cull, (n as MeshInstance3D).visibility_range_end)
	check("culling tightened, rival silhouette max 72", culled > 500 and max_cull <= 72.0,
		[culled, max_cull])
	for i in 40:
		main._burst(Vector3(i, 1, 0), Color.RED, 80, 8.0)
	var burst_stats: Dictionary = main._ensure_vfx_pool().stats()
	check("burst pool capped 12 tiered amount 48",
		int(burst_stats["live_burst"]) <= 12
		and int(burst_stats["live_amount"]) <= 12 * 48,
		burst_stats)
	main._started = true
	for i in 40:
		main._gain_xp(25, Vector3(30, 1, 30))
	var total := 0
	for e in main._xp_orbs: total += int(e["amount"])
	check("xp orbs capped 32 amount preserved",
		main._xp_orbs.size() <= 32 and total == 1000,
		[main._xp_orbs.size(), total])
	main.queue_free()
	await process_frame

	# Farm: Rewards ads present, no cash offers, shop styled.
	var farm: Node = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	check("farm rewards ad buttons present",
		farm.ad_gold_b != null and farm.ad_gems_b != null
		and farm.rewards_panel.is_ancestor_of(farm.ad_gold_b))
	farm._show_bag("shop")
	await process_frame
	var farm_texts: Array = []
	_texts(farm.bag_panel, farm_texts)
	var joined := " | ".join(farm_texts)
	check("farm shop has no cash offers",
		not joined.contains("Starter Pack")
		and not joined.contains("Remove Ads")
		and not joined.contains("$0.99")
		and not joined.contains("$4.99"), joined.left(300))
	check("farm shop styled purple gold",
		farm.bag_panel.has_theme_stylebox_override("panel"))
	farm.queue_free()
	await process_frame

	# Hub Gem Store: cash offers + Rewards ad buttons.
	var hub: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._toggle_gem_store()
	await process_frame
	check("gem store opens", hub._gem_store != null and hub._gem_store.visible)
	var hub_texts: Array = []
	_texts(hub._gem_store, hub_texts)
	var hjoined := " | ".join(hub_texts)
	check("gem store cash offers lifetime",
		hjoined.contains("Starter Pack")
		and hjoined.contains("for life")
		and hjoined.contains("Remove Ads")
		and hjoined.contains("$4.99"), hjoined.left(400))
	check("gem store rewards ad buttons",
		hub._gem_ad_buttons.has("gemstore_gold")
		and hub._gem_ad_buttons.has("gemstore_gems")
		and str(hub._gem_ad_buttons["gemstore_gold"].text).contains("+50"),
		hjoined.left(400))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
