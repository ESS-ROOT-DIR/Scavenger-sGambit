extends SceneTree
## Round one hundred forty-two (Micheal
## 2026-12-22 19:18 EST): no stone path to
## the shop, just dirt. Shop and second
## fenced area both triggerable toggles;
## second area brings a dirt path to it and
## on to the other fenced area. Both are
## removed from new saves / new games.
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
func _anchors(shop_on: bool, gift_on: bool) -> Dictionary:
	var yard := Layout.tiki_at()
	var tiki: Vector2 = Stations.positions(yard,
		(Layout.SPAWN_AT - yard).normalized())["cauldron"]
	var layout := Layout.build(4242, 8)
	var gate_z: float = Layout.FIELD_AT.y \
		+ float(layout["field_half"]) + 0.9
	return {"hut": Layout.hut_at(),
		"forge": Layout.forge_at(),
		"mailbox": Layout.MAILBOX_AT,
		"spawn": Layout.SPAWN_AT, "tiki": tiki,
		"dock": layout["pier"]["landing"],
		"shop_path": shop_on,
		"gift_field_path": gift_on,
		"field_gates": [
			Vector2(Layout.FIELD_AT.x, gate_z),
			Vector2(Layout.FIELD2_AT.x, gate_z)]}
func _near(pts: Array, at: Vector2, tol: float) -> bool:
	for p in pts:
		if Vector2(p).distance_to(at) < tol:
			return true
	return false
func _run() -> void:
	# Shop path is dirt only now: dirt route,
	# dirt ribbon built, zero shop stones.
	var on := Paths.routes(_anchors(true, false))
	check("shop path dirt kind",
		on.has("shop")
		and str(on["shop"]["kind"]) == "dirt",
		on.get("shop", {}).get("kind", "absent"))
	var host := Node3D.new()
	root.add_child(host)
	var refs := Paths.build(host, _anchors(true, true),
		func(_p: Vector2) -> float: return 0.0)
	var proot: Node3D = refs["root"]
	var shop_stones := 0
	for child in proot.get_children():
		if str(child.name).begins_with("ShopStone"):
			shop_stones += 1
	check("shop dirt ribbon no stones",
		proot.has_node("ShopPath")
		and shop_stones == 0,
		shop_stones)
	# Second fenced area paths ride its toggle:
	# absent off, dirt route to its gate and on
	# to the other field gate when triggered.
	var off := Paths.routes(_anchors(false, false))
	check("field dirt path absent gift off",
		not off.has("fields"), off.keys())
	var gates: Array = _anchors(true, true)["field_gates"]
	var fpts: Array = on.get("fields", {}).get("points", [])
	var both := Paths.routes(_anchors(true, true))
	fpts = both.get("fields", {}).get("points", [])
	check("field dirt path reaches both gates",
		both.has("fields")
		and str(both["fields"]["kind"]) == "dirt"
		and _near(fpts, gates[0], 0.6)
		and _near(fpts, gates[1], 0.6),
		fpts)
	check("field path ribbon built gift on",
		proot.has_node("FieldPath"),
		proot.get_children().size())
	# New save / new game: both removed. Triggered
	# state persists across save and load.
	var Meta = load("res://game/meta.gd")
	var m = Meta.new()
	check("fresh save shop and second field removed",
		m.get("shop_unlocked") == false
		and m.get("gift_field_unlocked") == false,
		[m.get("shop_unlocked"),
			m.get("gift_field_unlocked")])
	m.set("shop_unlocked", true)
	m.set("gift_field_unlocked", true)
	var path := "user://round142_meta.json"
	m.save_meta(path)
	var m2 = Meta.new()
	m2.load_meta(path)
	check("triggered shop and field persist",
		m2.get("shop_unlocked") == true
		and m2.get("gift_field_unlocked") == true,
		[m2.get("shop_unlocked"),
			m2.get("gift_field_unlocked")])
	m2.wipe(0, false)
	check("new game removes shop and second field",
		m2.get("shop_unlocked") == false
		and m2.get("gift_field_unlocked") == false,
		[m2.get("shop_unlocked"),
			m2.get("gift_field_unlocked")])
	# Live farm triggers: both flip together with
	# their paths/fence/button, and flip back off.
	root.size = Vector2i(2400, 1080)
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 8:
		await process_frame
	farm.set_shop_unlocked(true)
	farm.set_gift_field_unlocked(true)
	await process_frame
	var paths_root = farm.find_child(
		"FarmPaths", true, false)
	check("live trigger shop dirt and field path fence",
		farm.shop_b.visible
		and paths_root != null
		and paths_root.has_node("ShopPath")
		and paths_root.has_node("FieldPath")
		and farm.get_node_or_null("GiftFieldFence") != null,
		farm.shop_b.visible)
	farm.set_shop_unlocked(false)
	farm.set_gift_field_unlocked(false)
	await process_frame
	paths_root = farm.find_child("FarmPaths", true, false)
	check("live toggle off removes both",
		not farm.shop_b.visible
		and paths_root != null
		and not paths_root.has_node("ShopPath")
		and not paths_root.has_node("FieldPath")
		and farm.get_node_or_null("GiftFieldFence") == null,
		farm.shop_b.visible)
	print("passes: ", passes, " failures: ", failures)
	quit(1 if failures > 0 else 0)
