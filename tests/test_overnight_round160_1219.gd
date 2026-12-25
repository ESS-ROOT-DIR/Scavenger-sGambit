extends SceneTree
## Round one hundred sixty (Micheal 2026-12-25):
## store and shop got confused, relic upgrades
## information in the store. Exact surface contents:
## Gem Store premium/rewards only, Shard Shop shard
## unlocks only, class/bag relic read without mastery
## upgrade info, farm Shop owns Sell materials plus
## Relic Mastery workstation.

var failures := 0
var passes := 0

func check(name: String, ok: bool,
		detail: Variant = "") -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		print("FAIL ", name, " ", detail)

func texts(node: Node) -> String:
	var out: Array[String] = []
	for n in node.find_children("*", "", true, false):
		if "text" in n and str(n.text) != "":
			out.append(str(n.text))
	return " | ".join(out)

func foreign(s: String) -> bool:
	return "Relic Mastery" in s \
		or "Upgrade kept" in s \
		or "vault" in s \
		or "Lv5 MAX" in s \
		or " XP" in s \
		or "▓" in s

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	# Positive control: detector catches foreign row.
	check("positive control foreign mastery caught",
		foreign("Relic Mastery Lv5 MAX"))
	# Hub: Gem Store exact, class relic detail clean.
	var hub: Node = load("res://game/hub.tscn").instantiate()
	root.add_child(hub)
	await process_frame
	await process_frame
	hub._meta.class_relics = {"shield": ["static_core"]}
	hub._meta.relic_mastery = {"shield": {
		"static_core": {"level": 5, "xp": 0,
			"affixes": []}}}
	hub._toggle_gem_store()
	await process_frame
	var gem := texts(hub._gem_store)
	check("gem store premium rewards only",
		("Gem Store" in gem
			or "Rewards" in gem)
		and not foreign(gem)
		and not "relic" in gem
		and not "Relic" in gem, gem.left(400))
	hub._show_class_relic_detail("shield", "static_core")
	await process_frame
	var detail := texts(
		hub.get_node("ClassRelicDetailPanel"))
	check("class relic detail no mastery upgrade info",
		"Static" in detail and not foreign(detail),
		detail.left(400))
	hub.queue_free()
	await process_frame
	# Matches: Shard Shop exact shard unlocks.
	var matches: Node = load(
		"res://game/matches.tscn").instantiate()
	root.add_child(matches)
	await process_frame
	await process_frame
	matches._meta.shards = 99999
	matches._meta.relic_mastery = {"shield": {
		"static_core": {"level": 5, "xp": 0,
			"affixes": []}}}
	matches._show_shard_shop()
	await process_frame
	var shard := texts(matches)
	check("shard shop unlocks prices present",
		"Supply Cache (360)" in shard
		and "Iron Skin (900)" in shard
		and "Shrine Mastery (5000)" in shard,
		shard.left(500))
	check("shard shop no relic upgrade mastery rows",
		not "Relic Mastery" in shard
		and not "Upgrade kept" in shard
		and not "vault" in shard
		and not "Lv5 MAX" in shard
		and not "▓" in shard, shard.left(500))
	matches.queue_free()
	await process_frame
	# Main relic row: description/affix, no mastery bar.
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._meta.relic_mastery = {"shield": {
		"static_core": {"level": 5, "xp": 0,
			"affixes": []}}}
	var relic: Resource = load(
		"res://data/relics/static_core.tres")
	var row: Dictionary = main._relic_row(relic)
	check("bag draft relic row no mastery bar",
		not foreign(str(row["description"])),
		str(row["description"]))
	main.queue_free()
	await process_frame
	# Farm: bag clean, Shop owns mastery workstation.
	var farm: Node = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.shop_unlocked = true
	farm.meta.class_relics = {"shield": ["static_core"]}
	farm.meta.relic_mastery = {"shield": {
		"static_core": {"level": 5, "xp": 0,
			"affixes": []}}}
	farm.meta.mastery_seal_ready = true
	farm.meta.gems = 500
	farm._show_bag("bag")
	await process_frame
	var bag := texts(farm.bag_panel)
	check("farm bag no mastery workstation",
		not "Relic Mastery" in bag
		and not "Lv5 MAX" in bag, bag.left(400))
	farm._show_bag("shop")
	await process_frame
	var shop := texts(farm.bag_panel)
	check("farm shop sell plus mastery workstation",
		"Sell materials" in shop
		and "Relic Mastery" in shop
		and "Lv5 MAX" in shop, shop.left(600))
	check("farm shop header says Shop not Store",
		"Farm Shop" in shop
		and not "Farm Store" in shop, shop.left(300))
	check("farm shop no cash store offers",
		not "Starter Pack" in shop
		and not "Remove Ads" in shop
		and not "$4.99" in shop, shop.left(400))
	farm.queue_free()
	await process_frame
	print("round160: ", passes, " PASS, ",
		failures, " FAIL")
	quit(1 if failures > 0 else 0)
