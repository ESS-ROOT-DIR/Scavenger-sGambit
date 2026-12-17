extends SceneTree
## Act mesh/draw audit: count MeshInstance3D per act from tree,
## top contributors by ancestor group. No tuning changes.
## godot --headless --fixed-fps 60 -s tests/act_mesh_audit.gd

func _init() -> void:
	var main = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	for act in 4:
		main.build_act(act)
		for i in 90:
			await process_frame
		var counts := {}
		var total := 0
		var stack: Array = [main]
		while not stack.is_empty():
			var node: Node = stack.pop_back()
			for child in node.get_children():
				stack.append(child)
			if node is MeshInstance3D and node.is_visible_in_tree():
				total += 1
				var key := _group_of(node, main)
				counts[key] = int(counts.get(key, 0)) + 1
		var keys := counts.keys()
		keys.sort_custom(func(a, b): return counts[a] > counts[b])
		print("ACT ", act + 1, " meshes ", total, " rivals ", main._rivals.size(), " creatures ", main._creatures.size())
		for key in keys.slice(0, 40):
			print("  ", key, " ", counts[key])
	quit(0)

func _group_of(node: Node, main: Node) -> String:
	# World children split: structures/scatter/nodes by name.
	var cur := node
	while cur != null and cur.get_parent() != null \
			and cur.get_parent().name != "World" \
			and cur.get_parent() != main:
		cur = cur.get_parent()
	return cur.name if cur else "?"
