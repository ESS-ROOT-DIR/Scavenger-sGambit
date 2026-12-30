extends SceneTree
## Round one hundred seven: first four premium decorations
## (Micheal 2026-12-22 bought them): super sexy art, touch
## to pick up, drag to drop where he wants, rotate, and the
## placement persists. Plain glowing cylinders retired.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(2400, 1080)
	var Catalog = load(
		"res://addons/premium_catalog/premium_catalog.gd").new()
	# Placement clean: known ids only, rim clamped, yaw wrapped.
	var clean: Dictionary = Catalog.clean_placements({
		"stone_lantern": {"x": 99.0, "z": -99.0, "yaw": 9.0},
		"bogus": {"x": 0.0, "z": 0.0, "yaw": 0.0},
		"koi_statue": {"x": "east", "z": 1.0, "yaw": 0.0}})
	check("placements clean clamp unknown junk",
		clean.size() == 1
		and absf(float(clean["stone_lantern"]["x"])) <= 38.0
		and absf(float(clean["stone_lantern"]["z"])) <= 38.0
		and absf(float(clean["stone_lantern"]["yaw"])) <= PI,
		clean)
	check("default placements cover all six",
		Catalog.default_placements().size() == 6,
		Catalog.default_placements().keys())
	# Meta roundtrip + wipe keeps premium placement.
	var Meta = load("res://game/meta.gd")
	var m = Meta.new()
	m.premium_decorations = ["stone_lantern", "flower_arch",
		"koi_statue", "crystal_garden"]
	m.premium_decor_placements = {
		"stone_lantern": {"x": 3.5, "z": -2.5, "yaw": 0.75}}
	var path := "user://round107_meta.json"
	m.save_meta(path)
	var m2 = Meta.new()
	m2.load_meta(path)
	check("placement persists save load",
		absf(float(m2.premium_decor_placements
			.get("stone_lantern", {}).get("x", 0.0)) - 3.5) < 0.01
		and absf(float(m2.premium_decor_placements
			.get("stone_lantern", {}).get("yaw", 0.0)) - 0.75) < 0.01,
		m2.premium_decor_placements)
	m2.wipe(0, false)
	check("placement survives wipe with decoration",
		m2.premium_decor_placements.has("stone_lantern")
		and "stone_lantern" in m2.premium_decorations,
		[m2.premium_decorations, m2.premium_decor_placements])
	# Live farm: first four build detailed, not one cylinder.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 6:
		await process_frame
	farm.meta.premium_decorations = ["stone_lantern",
		"flower_arch", "koi_statue", "crystal_garden"]
	farm.meta.premium_decor_placements = {}
	farm.meta.premium_decor_locked = false
	farm._build_premium_decorations()
	await process_frame
	var detailed := true
	var counts := {}
	for id in farm.meta.premium_decorations:
		var node: Node3D = farm.decor_nodes.get(id)
		var meshes := 0
		if node != null:
			meshes = node.find_children("*", "MeshInstance3D",
				true, false).size()
		counts[id] = meshes
		if meshes < 14:
			detailed = false
	check("first four detailed props not cylinders",
		detailed, counts)
	var lantern: Node3D = farm.decor_nodes.get("stone_lantern")
	check("lantern carries real light",
		lantern != null and lantern.find_children("*",
			"OmniLight3D", true, false).size() >= 1)
	# Touch pick: tap the lantern on screen, drag, drop.
	farm.player.position = lantern.position + Vector3(0, 0, 7)
	farm.cam.position = lantern.position + Vector3(0, 4.5, 9)
	farm.cam.look_at(lantern.position + Vector3(0, 0.8, 0))
	await process_frame
	await process_frame
	var tap: Vector2 = farm.cam.unproject_position(
		lantern.position + Vector3(0, 0.9, 0))
	check("tap picks decoration up",
		farm._decor_pick_at(tap)
		and farm.decor_selected == "stone_lantern",
		[tap, farm.decor_selected])
	var before := Vector2(lantern.position.x, lantern.position.z)
	farm._decor_drag_to(tap + Vector2(260, 90))
	var moved := Vector2(lantern.position.x, lantern.position.z)
	check("drag moves decoration on ground",
		moved.distance_to(before) > 0.8, [before, moved])
	farm._decor_drop()
	var saved: Dictionary = farm.meta.premium_decor_placements \
		.get("stone_lantern", {})
	check("drop persists placement",
		not saved.is_empty()
		and absf(float(saved["x"]) - moved.x) < 0.05
		and absf(float(saved["z"]) - moved.y) < 0.05,
		[saved, moved])
	# Rotate bar: visible while selected, turn persists.
	var bar = farm.find_child("DecorPlaceBar", true, false)
	check("rotate bar visible while selected",
		bar != null and bar.visible)
	var yaw0: float = lantern.rotation.y
	farm._decor_rotate(15.0)
	check("rotate turns and persists",
		absf(lantern.rotation.y - yaw0
			- deg_to_rad(15.0)) < 0.01
		and absf(float(farm.meta.premium_decor_placements
			["stone_lantern"]["yaw"])
			- lantern.rotation.y) < 0.01,
		[yaw0, lantern.rotation.y])
	farm._decor_done()
	check("done clears selection and bar",
		farm.decor_selected == "" and not bar.visible)
	# Touch layer: world pick consumes the finger, no look drag.
	var Touch = load("res://game/touch_controls.gd")
	var touch = Touch.new()
	root.add_child(touch)
	await process_frame
	var looks := [0]
	touch.look_dragged.connect(
		func(_r: Vector2, _a: Vector2) -> void: looks[0] += 1)
	touch.world_pick = func(_at: Vector2) -> bool: return true
	touch.press_at(7, Vector2(1200, 300))
	touch.drag_at(7, Vector2(1300, 340), Vector2(100, 40))
	check("world finger never look-drags",
		looks[0] == 0, looks)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
