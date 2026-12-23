extends SceneTree
## Round one hundred forty-one (Micheal
## 2026-12-22): shop button missing, look
## confirmed, toggle on. Moved to round
## 142 law, same count: removed on fresh
## save and new game, pre-toggle saves
## migrate open once, triggered shop shows
## its button and dirt path.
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
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var Meta = load("res://game/meta.gd")
	var m = Meta.new()
	check("shop removed fresh save round142",
		m.get("shop_unlocked") == false,
		m.get("shop_unlocked"))
	# Pre-toggle save (no shop_v): migrates open.
	m.set("shop_unlocked", false)
	m.set("shop_v", 0)
	var path := "user://round141_meta.json"
	m.save_meta(path)
	var m2 = Meta.new()
	m2.load_meta(path)
	check("staging save migrates shop open",
		m2.get("shop_unlocked") == true,
		m2.get("shop_unlocked"))
	m2.wipe(0, false)
	check("new game removes shop round142",
		m2.get("shop_unlocked") == false,
		m2.get("shop_unlocked"))
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 8:
		await process_frame
	farm.set_shop_unlocked(true)
	farm._refresh_hud()
	await process_frame
	check("farm shop button visible",
		farm.shop_b != null and farm.shop_b.visible,
		farm.shop_b.visible if farm.shop_b else "no button")
	var paths_root = farm.find_child(
		"FarmPaths", true, false)
	check("shop path and building present",
		paths_root != null
		and paths_root.has_node("ShopPath")
		and farm.get_node_or_null("FarmShop") != null,
		paths_root)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
