extends SceneTree
## Round one hundred four: grill and oven recipe cards,
## same love as cauldron (Micheal 2026-12-22: cauldron
## UI gorgeous, same for grill and oven). Needs only,
## no owned counts anywhere on a card.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name \
		+ ("" if ok else " " + str(detail)))
	if not ok: failures += 1
func _cards(farm: Node) -> Array:
	var out: Array = []
	for node in farm.find_children("*", "PanelContainer",
			true, false):
		if str(node.name).begins_with("RecipeCard_"):
			out.append(node)
	return out
func _owned_leak(cards: Array) -> bool:
	for card in cards:
		for label in card.find_children("*", "Label",
				true, false):
			if str(label.text).find(" / ") >= 0 \
					or str(label.text).find("have ") >= 0:
				return true
	return false
func _actions(cards: Array) -> Array:
	var out: Array = []
	for card in cards:
		for button in card.find_children("*", "Button",
				true, false):
			out.append(str(button.text))
	return out
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	await process_frame
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm._show_bag("grill", true)
	await process_frame
	var grill := _cards(farm)
	check("grill recipe cards six", grill.size() == 6,
		grill.size())
	check("grill cards needs only no owned counts",
		not _owned_leak(grill))
	check("grill card actions say Grill",
		_actions(grill).size() == 6
		and _actions(grill).all(
			func(a: String) -> bool: return a == "Grill"),
		_actions(grill))
	farm._show_bag("oven", true)
	await process_frame
	var oven := _cards(farm)
	check("oven recipe cards six", oven.size() == 6,
		oven.size())
	check("oven cards needs only no owned counts",
		not _owned_leak(oven))
	check("oven card actions say Bake",
		_actions(oven).size() == 6
		and _actions(oven).all(
			func(a: String) -> bool: return a == "Bake"),
		_actions(oven))
	farm._show_bag("cauldron", true)
	await process_frame
	var cauldron := _cards(farm)
	check("cauldron cards unchanged five Brew",
		cauldron.size() == 5
		and _actions(cauldron).all(
			func(a: String) -> bool: return a == "Brew"),
		[cauldron.size(), _actions(cauldron)])
	# Every farm panel click-off closes: shop and bag
	# join cooking and mail (Micheal 2026-12-22).
	for mode in ["shop", "bag"]:
		farm._show_bag(mode, true)
		await process_frame
		var overlay = farm.find_child(
			"CraftPanelOverlay", true, false)
		check("%s click-off overlay present" % mode,
			overlay != null)
		if overlay != null:
			var ev := InputEventMouseButton.new()
			ev.pressed = true
			overlay.gui_input.emit(ev)
			await process_frame
		check("%s click off closes panel" % mode,
			not farm.bag_panel.visible)
	print("FAILURES ", failures)
	quit(1 if failures > 0 else 0)
