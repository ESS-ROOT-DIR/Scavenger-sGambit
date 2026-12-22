extends SceneTree
## Round one hundred eighteen: decoration lock
## (Micheal 2026-12-22 14:07 EST): a lock icon
## button with a decorations icon, top left, pops
## up when he walks in the house, not intrusive,
## so premium decorations do not move by accident.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(2400, 1080)
	# Meta: locked by default, state persists, wipe
	# keeps it with the decorations it guards.
	var Meta = load("res://game/meta.gd")
	var m = Meta.new()
	check("decorations locked by default",
		m.get("premium_decor_locked") == true,
		m.get("premium_decor_locked"))
	m.set("premium_decor_locked", false)
	m.premium_decorations = ["stone_lantern"]
	var path := "user://round118_meta.json"
	m.save_meta(path)
	var m2 = Meta.new()
	m2.load_meta(path)
	check("unlock persists save load",
		m2.get("premium_decor_locked") == false,
		m2.get("premium_decor_locked"))
	m2.wipe(0, false)
	check("lock state survives wipe with decorations",
		m2.get("premium_decor_locked") == false
		and "stone_lantern" in m2.premium_decorations,
		[m2.get("premium_decor_locked"),
			m2.premium_decorations])
	# Live farm with one decoration owned, locked.
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	for i in 6:
		await process_frame
	farm.meta.premium_decorations = ["stone_lantern"]
	farm.meta.premium_decor_placements = {}
	farm.meta.set("premium_decor_locked", true)
	farm._build_premium_decorations()
	await process_frame
	var btn = farm.find_child(
		"DecorLockButton", true, false)
	check("lock button exists hidden outside house",
		btn != null and not btn.visible, btn)
	# Locked: tap on the lantern picks nothing up,
	# and the farm says why.
	var lantern: Node3D = farm.decor_nodes.get(
		"stone_lantern")
	farm.player.position = lantern.position \
		+ Vector3(0, 0, 7)
	farm.cam.position = lantern.position \
		+ Vector3(0, 4.5, 9)
	farm.cam.look_at(lantern.position + Vector3(0, 0.8, 0))
	await process_frame
	await process_frame
	var tap: Vector2 = farm.cam.unproject_position(
		lantern.position + Vector3(0, 0.9, 0))
	var picked: bool = farm._decor_pick_at(tap)
	check("locked tap claimed, picks nothing up",
		picked and farm.decor_selected == "",
		[picked, farm.decor_selected])
	check("locked tap says unlock in the house",
		"house" in farm._last_say.to_lower()
		and "lock" in farm._last_say.to_lower(),
		farm._last_say)
	# Walk in the house: button pops up top left,
	# under the status panel, lock + decor icons.
	var Layout = load("res://game/farm_layout.gd")
	var hut: Vector2 = Layout.hut_at()
	farm.player.position = Vector3(hut.x,
		farm.player.position.y, hut.y)
	for i in 4:
		await process_frame
	var panel = farm.farm_panel["panel"]
	check("button pops up inside house",
		btn != null and btn.visible,
		btn.visible if btn else "no button")
	check("button top left under status panel",
		btn != null
		and btn.get_global_rect().position.x <= 24.0
		and btn.get_global_rect().position.y \
			>= panel.get_global_rect().end.y
		and btn.get_global_rect().size.x >= 56.0
		and btn.get_global_rect().size.y >= 56.0,
		[btn.get_global_rect() if btn else null,
			panel.get_global_rect()])
	check("button carries lock and decorations icons",
		btn != null and btn.icon != null
		and btn.text.contains("🏮"),
		[btn.icon if btn else null,
			btn.text if btn else ""])
	# Tap it: unlocks, persists, pick works again.
	btn.pressed.emit()
	check("button tap unlocks decorations",
		farm.meta.get("premium_decor_locked") == false,
		farm.meta.get("premium_decor_locked"))
	farm.player.position = lantern.position \
		+ Vector3(0, 0, 7)
	farm.cam.position = lantern.position \
		+ Vector3(0, 4.5, 9)
	farm.cam.look_at(lantern.position + Vector3(0, 0.8, 0))
	await process_frame
	await process_frame
	tap = farm.cam.unproject_position(
		lantern.position + Vector3(0, 0.9, 0))
	check("unlocked tap picks decoration up",
		farm._decor_pick_at(tap)
		and farm.decor_selected == "stone_lantern",
		[tap, farm.decor_selected])
	# Locking again drops any live selection.
	farm._decor_drop()
	btn.pressed.emit()
	var bar = farm.find_child("DecorPlaceBar", true, false)
	check("relock clears selection and bar",
		farm.meta.get("premium_decor_locked") == true
		and farm.decor_selected == ""
		and bar != null and not bar.visible,
		[farm.meta.get("premium_decor_locked"),
			farm.decor_selected,
			bar.visible if bar else "no bar"])
	# Walk out: button hides again.
	farm.player.position = Vector3(0,
		farm.player.position.y, 20)
	for i in 4:
		await process_frame
	check("button hides leaving house",
		btn != null and not btn.visible,
		btn.visible if btn else "no button")
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
