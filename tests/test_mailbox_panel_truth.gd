extends SceneTree
## Mailbox truth: forecast lines, READ only, input live.
## Headless: text/state only, no eyes on render.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	farm.player.position = farm.mailbox_pos + Vector3(0.5, 0, 0)
	check(farm._action_label() == "READ", "mailbox READ only")
	farm._on_button("Action")
	await process_frame
	var text: String = farm._last_say
	check("7-day forecast:" in text, "forecast header present")
	var lines := text.split("\n")
	# Header plus seven forecast rows after it.
	var idx := -1
	for i in lines.size():
		if "7-day forecast:" in lines[i]:
			idx = i
	check(idx >= 0 and lines.size() - idx - 1 >= 7,
		"seven forecast lines present")
	# Input still live after mailbox read.
	var touch = farm.touch
	touch.press_at(3, touch.buttons()["interact"][0])
	check(touch.interact_held, "farm input live after mailbox")
	touch.lift(3)
	check(not touch.interact_held, "input release clean")
	# Wrong-line positive control.
	check(not ("8-day forecast:" in text),
		"positive control wrong forecast line absent")
	print("failures: ", failures)
	quit(1 if failures else 0)
