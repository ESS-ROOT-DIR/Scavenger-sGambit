extends SceneTree
## Micheal: Shop separate, Rewards dropdown collapsed, not
## covering half the screen or farm buttons.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _init() -> void:
	var farm: Node = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	check("shop separate visible", farm.shop_b != null and farm.shop_b.visible
		and farm.shop_b.get_parent() == farm.ui
		and not farm.rewards_panel.is_ancestor_of(farm.shop_b))
	check("rewards toggle separate visible", farm.rewards_b != null
		and farm.rewards_b.visible and farm.rewards_b.get_parent() == farm.ui)
	check("rewards collapsed default", not farm.rewards_open
		and not farm.rewards_panel.visible)
	check("collapsed top row compact", farm.shop_b.get_global_rect().position.y >= 0.0
		and farm.shop_b.get_global_rect().end.y <= 72.0
		and farm.rewards_b.get_global_rect().end.y <= 72.0,
		[farm.shop_b.get_global_rect(), farm.rewards_b.get_global_rect()])
	check("shop and rewards do not overlap",
		not farm.shop_b.get_global_rect().intersects(farm.rewards_b.get_global_rect()))
	check("both inside right edge", farm.shop_b.get_global_rect().end.x <= 1280.0
		and farm.rewards_b.get_global_rect().end.x <= 1264.0 + 0.1,
		[farm.shop_b.get_global_rect(), farm.rewards_b.get_global_rect()])
	farm.rewards_b.pressed.emit()
	await process_frame
	await process_frame
	var panel: Rect2 = farm.rewards_panel.get_global_rect()
	check("dropdown opens", farm.rewards_open and farm.rewards_panel.visible)
	check("dropdown below top buttons", panel.position.y >= 72.0, panel)
	# Farm crafting touch button center is 240px above bottom,
	# radius 48: at 720 high its top is 432. Dropdown ends above.
	check("dropdown clears farm buttons", panel.end.y < 432.0, panel)
	check("dropdown inside screen", panel.position.x >= 0.0
		and panel.end.x <= 1280.0 and panel.end.y <= 720.0, panel)
	check("shop still visible open", farm.shop_b.visible
		and not panel.intersects(farm.shop_b.get_global_rect()))
	check("ad buttons in dropdown", farm.rewards_panel.is_ancestor_of(farm.ad_gold_b)
		and farm.rewards_panel.is_ancestor_of(farm.ad_meals_b))
	farm.rewards_b.pressed.emit()
	await process_frame
	check("dropdown closes", not farm.rewards_open
		and not farm.rewards_panel.visible and farm.shop_b.visible)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
