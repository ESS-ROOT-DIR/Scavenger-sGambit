extends SceneTree
## Grasses doubled again exact 4x original, XP circle number only purple.
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main._transition_stage = -1
	main.build_act(0)
	await physics_frame
	var herbs := 0
	for node in main._nodes:
		if node.kind == "herb":
			herbs += 1
	check("grasses spawn present", herbs > 0, herbs)
	check("grasses exact quadruple first pass", (main._nodes.size() - 110) * 4 == herbs * 3,
		"total %d herbs %d" % [main._nodes.size(), herbs])
	check("other spawns untouched by grasses", (main._nodes.size() - herbs) + herbs / 4 == 110,
		"total %d herbs %d" % [main._nodes.size(), herbs])
	main._started = true
	main._level = 7
	main._update_phase(true)
	var label: Label = main.get_meta("xp_level_label", null)
	check("xp circle number only", label != null and label.text == "7",
		label.text if label else "none")
	var col: Color = label.get_theme_color("font_color") if label else Color.BLACK
	check("xp number purple", col.b > 0.8 and col.r > 0.5 and col.g < 0.5, col)
	print("FAILURES ", failures)
	quit(1 if failures else 0)
