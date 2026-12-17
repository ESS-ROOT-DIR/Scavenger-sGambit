extends SceneTree
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var m = load("res://game/matches.tscn").instantiate()
	root.add_child(m)
	for i in 5: await process_frame
	var found := {}
	var stack: Array = [m]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button: found[n.text] = n
		for c in n.get_children(): stack.append(c)
	for name in ["Normal", "Hard", "Hell", "Nightmare", "Acts", "Endless", "Back"]:
		check("visible " + name, found.has(name) and found[name].visible)
	check("fresh locks", not found["Normal"].disabled and found["Hard"].disabled)
	print("failures: ", failures)
	quit(1 if failures else 0)
