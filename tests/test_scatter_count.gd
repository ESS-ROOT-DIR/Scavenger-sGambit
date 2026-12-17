extends SceneTree
## Scatter mesh count truth Act1 vs Act2.
## godot --headless --fixed-fps 60 -s tests/test_scatter_count.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func scatter_count(main: Node) -> int:
	var n := 0
	var stack: Array = [main]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D and node.is_visible_in_tree() \
				and _under_scatter(node):
			n += 1
	return n

func _under_scatter(node: Node) -> bool:
	var cur := node
	while cur != null:
		if cur.name == "ProcScatter":
			return true
		cur = cur.get_parent()
	return false

func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	var counts := {}
	for act in [0, 1]:
		main.build_act(act)
		for i in 90:
			await process_frame
		counts[act] = scatter_count(main)
		print("act ", act + 1, " scatter ", counts[act])
	check("act1 scatter present", counts[0] > 100, counts)
	check("act2 scatter 150", counts[1] == 150, counts)
	# Positive control: wrong count actually fails comparison.
	check("wrong count control", counts[1] != 149 and counts[1] != 151)
	check("act1 differs from act2", counts[0] != counts[1], counts)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
