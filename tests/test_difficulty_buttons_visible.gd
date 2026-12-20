extends SceneTree
## Difficulty presentation (Micheal 2026-12-19): fat
## slider, Normal and Nightmare labels at the ends only,
## middle stops unlabeled, no rival count surprise.
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var m = load("res://game/matches.tscn").instantiate()
	root.add_child(m)
	for i in 5: await process_frame
	var texts := {}
	var buttons := {}
	var sliders := 0
	var stack: Array = [m]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button: buttons[n.text] = n
		if n is Label: texts[n.text] = n
		if n is HSlider and n.visible: sliders += 1
		for c in n.get_children(): stack.append(c)
	check("visible Normal end label", texts.has("Normal")
		and texts["Normal"].visible)
	check("visible Nightmare end label", texts.has("Nightmare")
		and texts["Nightmare"].visible)
	check("no Hard label", not texts.has("Hard")
		and not buttons.has("Hard"))
	check("no Hell label", not texts.has("Hell")
		and not buttons.has("Hell"))
	check("fat slider present", sliders >= 1)
	for name in ["Acts", "Endless", "Back"]:
		check("visible " + name, buttons.has(name)
			and buttons[name].visible)
	print("failures: ", failures)
	quit(1 if failures else 0)
