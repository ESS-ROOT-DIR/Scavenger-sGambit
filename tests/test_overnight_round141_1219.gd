extends SceneTree
## Round one hundred forty-one (Micheal
## 2026-12-22): shop button missing, look
## confirmed, toggle on. Shop open by
## default, staging saves with the toggle
## off migrate open, new game keeps it,
## farm Shop button visible.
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
	check("shop open by default",
		m.get("shop_unlocked") == true,
		m.get("shop_unlocked"))
	# Staging save from the toggle-off period.
	m.set("shop_unlocked", false)
	var path := "user://round141_meta.json"
	m.save_meta(path)
	var m2 = Meta.new()
	m2.load_meta(path)
	check("staging save migrates shop open",
		m2.get("shop_unlocked") == true,
		m2.get("shop_unlocked"))
	m2.wipe(0, false)
	check("new game keeps shop open",
		m2.get("shop_unlocked") == true,
		m2.get("shop_unlocked"))
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 8:
		await process_frame
	farm._refresh_hud()
	await process_frame
	check("farm shop button visible",
		farm.shop_b != null and farm.shop_b.visible,
		farm.shop_b.visible if farm.shop_b else "no button")
	var paths_root = farm.find_child(
		"FarmPaths", true, false)
	check("shop path and building present",
		paths_root != null
		and paths_root.has_node("ShopPathDirt")
		and farm.get_node_or_null("FarmShop") != null,
		paths_root)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
