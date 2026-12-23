extends SceneTree
## Round one hundred thirty-one (Micheal 2026-12-22
## 17:28 EST): mailbox at the edge of driveway/road,
## dirt pathing under the stone texture, a path over
## to the shop in the same construction, the forge
## building is our shop not a furnace, and every shop
## thing packaged behind one unlock toggle, toggled
## off until he confirms the look.
const Paths := preload("res://addons/farm_paths/farm_paths.gd")
const Layout := preload("res://game/farm_layout.gd")
const Stations := preload(
	"res://addons/cooking_stations/cooking_stations.gd")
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
func _anchors(shop_on: bool) -> Dictionary:
	var yard := Layout.tiki_at()
	var tiki: Vector2 = Stations.positions(yard,
		(Layout.SPAWN_AT - yard).normalized())["cauldron"]
	var layout := Layout.build(4242, 8)
	return {"hut": Layout.hut_at(),
		"forge": Layout.forge_at(),
		"mailbox": Layout.MAILBOX_AT,
		"spawn": Layout.SPAWN_AT, "tiki": tiki,
		"dock": layout["pier"]["landing"],
		"shop_path": shop_on}
func _run() -> void:
	# Mailbox stands at the driveway/road corner:
	# beside the driveway ribbon, just off the paved
	# road edge, not up by the spawn.
	var road_z := maxf(Layout.hut_at().y,
		Layout.forge_at().y) + 12.0
	var road_edge := road_z - Paths.ROAD_WIDTH * 0.5
	check("mailbox at driveway road edge",
		Layout.MAILBOX_AT.x > Paths.DRIVE_WIDTH * 0.5
		and Layout.MAILBOX_AT.x < Paths.DRIVE_WIDTH * 0.5 + 1.6
		and Layout.MAILBOX_AT.y < road_edge
		and Layout.MAILBOX_AT.y > road_edge - 2.0,
		[Layout.MAILBOX_AT, road_edge])
	# Toggle off: no shop route at all. On: stone
	# route from the center line to the shop door.
	var off := Paths.routes(_anchors(false))
	check("shop path absent toggled off",
		not off.has("shop"), off.keys())
	var on := Paths.routes(_anchors(true))
	var shop_pts: Array = on.get("shop", {}).get("points", [])
	var forge := Layout.forge_at()
	check("shop path stone center line to shop door",
		on.has("shop") and str(on["shop"]["kind"]) == "stone"
		and shop_pts.size() > 4
		and absf(shop_pts[0].x) < 0.01
		and shop_pts[shop_pts.size() - 1].distance_to(forge) > 3.0
		and shop_pts[shop_pts.size() - 1].distance_to(forge) < 6.5,
		shop_pts)
	# Built: dirt ribbon under both stone paths,
	# stones on the shop path too, nothing collides.
	var host := Node3D.new()
	root.add_child(host)
	var refs := Paths.build(host, _anchors(true),
		func(_p: Vector2) -> float: return 0.0)
	var proot: Node3D = refs["root"]
	var shop_stones := 0
	for child in proot.get_children():
		if str(child.name).begins_with("ShopStone"):
			shop_stones += 1
	check("dirt under stone texture both paths",
		proot.has_node("StonePathDirt")
		and proot.has_node("ShopPathDirt")
		and shop_stones == shop_pts.size() * 2,
		shop_stones)
	# Meta toggle: off by default, persists, wipe
	# relocks with the rest of progression.
	var Meta = load("res://game/meta.gd")
	var m = Meta.new()
	check("shop open by default round141",
		m.get("shop_unlocked") == true,
		m.get("shop_unlocked"))
	m.set("shop_unlocked", true)
	var path := "user://round131_meta.json"
	m.save_meta(path)
	var m2 = Meta.new()
	m2.load_meta(path)
	check("shop unlock persists save load",
		m2.get("shop_unlocked") == true,
		m2.get("shop_unlocked"))
	m2.wipe(0, false)
	check("new game keeps shop open round141",
		m2.get("shop_unlocked") == true,
		m2.get("shop_unlocked"))
	# Live farm, toggle off: shop button hidden, no
	# shop path built, mailbox at the new corner.
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 8:
		await process_frame
	farm.meta.set("shop_unlocked", false)
	farm._build_paths()
	farm._build_mailbox()
	farm._refresh_hud()
	await process_frame
	var paths_root = farm.find_child("FarmPaths", true, false)
	check("farm shop button and path hidden toggled off",
		farm.shop_b != null and not farm.shop_b.visible
		and paths_root != null
		and not paths_root.has_node("ShopPathDirt"),
		farm.shop_b.visible if farm.shop_b else "no button")
	check("farm mailbox stands at road corner",
		absf(farm.mailbox_pos.x - Layout.MAILBOX_AT.x) < 0.01
		and absf(farm.mailbox_pos.z - Layout.MAILBOX_AT.y) < 0.01,
		farm.mailbox_pos)
	# Toggle on: button and path appear together.
	farm.set_shop_unlocked(true)
	await process_frame
	paths_root = farm.find_child("FarmPaths", true, false)
	check("farm shop button and path appear toggled on",
		farm.shop_b.visible
		and paths_root != null
		and paths_root.has_node("ShopPathDirt")
		and paths_root.has_node("StonePathDirt")
		and farm.get_node_or_null("FarmShop") != null
		and farm.get_node_or_null("ShopConstruction") == null,
		farm.shop_b.visible)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
