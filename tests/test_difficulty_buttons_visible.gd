extends SceneTree
## Difficulty presentation (Micheal 2026-12-20):
## sexy difficulty buttons restored, slider verdict
## useless. Four tiers, locks, no rival count.
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var m = load("res://game/matches.tscn").instantiate()
	root.add_child(m)
	for i in 5: await process_frame
	m._meta.victories_by_difficulty = {}
	m._meta.difficulty = 0
	m._show_menu()
	for i in 5: await process_frame
	var buttons := {}
	var sliders := 0
	var stack: Array = [m]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button: buttons[n.text] = n
		if n is HSlider and n.visible: sliders += 1
		for c in n.get_children(): stack.append(c)
	for tier in ["Normal", "Hard", "Hell", "Nightmare"]:
		check("visible difficulty button " + tier,
			buttons.has(tier) and buttons[tier].visible)
	check("no difficulty slider", sliders == 0)
	for name in ["Acts", "Endless", "Back"]:
		check("visible " + name, buttons.has(name)
			and buttons[name].visible)
	print("failures: ", failures)
	quit(1 if failures else 0)
