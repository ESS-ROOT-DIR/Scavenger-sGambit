extends SceneTree
## Bag/shop split truth, pinned layout untouched.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func texts(node: Node) -> Array:
	var out: Array = []
	for n in node.find_children("*", "", true, false):
		if "text" in n and str(n.text) != "":
			out.append(str(n.text))
	return out
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	check(farm.shop_b != null and farm.shop_b.position.x >= 900
		and farm.shop_b.position.y <= 40,
		"shop button top-right %s" % farm.shop_b.position)
	check("Shop" in farm.shop_b.text and "🪙" in farm.shop_b.text,
		"shop button gold count")
	farm._show_bag("bag")
	await process_frame
	var bag_texts := texts(farm.bag_panel)
	var bag_joined := " | ".join(bag_texts)
	check("Bag" in bag_joined, "bag panel title")
	check(not ("Buy" in bag_joined), "no buy rows in bag")
	check(not ("🛒" in bag_joined), "no shop rows in bag")
	# Shop hangs off the unlock toggle (round 131);
	# this pin reads the unlocked panel.
	farm.meta.shop_unlocked = true
	farm._show_bag("shop")
	await process_frame
	var shop_joined := " | ".join(texts(farm.bag_panel))
	check("Shop" in shop_joined, "shop panel title")
	check("gold" in shop_joined, "shop shows gold")
	# Positive control: wrong row in bag detected.
	var fake := bag_texts.duplicate()
	fake.append("Buy seeds 10 gold")
	check("Buy" in " | ".join(fake),
		"positive control wrong-row in bag caught")
	print("failures: ", failures)
	quit(1 if failures else 0)
