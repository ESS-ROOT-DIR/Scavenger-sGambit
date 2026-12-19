extends SceneTree
## Farm crafting keeps panel open, counts refresh,
## batch craft without reopening per item.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _brew_button(farm: Node) -> Button:
	for node in farm.bag_panel.find_children(
			"*", "Button", true, false):
		if str(node.text).begins_with("🧪 Brew battle elixir"):
			return node
	return null
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.meta.farm_herbs = 6
	farm.meta.potions = 0
	farm.meta.potion_items = []
	farm._show_bag("craft")
	var brew := _brew_button(farm)
	check(brew != null, "brew button present")
	if brew:
		brew.pressed.emit()
	check(farm.meta.potions == 1, "first brew crafted")
	check(farm.bag_panel.visible, "panel stays open after craft")
	var brew2 := _brew_button(farm)
	check(brew2 != null and "have 3 herbs" in brew2.text,
		"counts refresh in place")
	if brew2:
		brew2.pressed.emit()
	check(farm.meta.potions == 2, "second brew batch crafted")
	# Positive control: insufficient stock refuses, spends nothing.
	farm.meta.farm_herbs = 1
	farm._show_bag("craft")
	var brew3 := _brew_button(farm)
	if brew3:
		brew3.pressed.emit()
	check(farm.meta.potions == 2 and farm.meta.farm_herbs == 1,
		"insufficient stock refuses")
	print("failures: ", failures)
	quit(1 if failures else 0)
