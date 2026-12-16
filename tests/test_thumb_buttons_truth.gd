extends SceneTree
## Thumb-button truth: count/size/position/pressed.
## Scaffold six-thumb red verdict with evidence.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var TC = load("res://game/touch_controls.gd")
	var touch = TC.new()
	root.add_child(touch)
	await process_frame
	var all: Dictionary = touch.buttons()
	print("match buttons: ", all.keys())
	check(all.size() == 5, "match thumb count 5 actual")
	for name in ["attack", "jump", "dash", "craft", "skill"]:
		check(name in all, "match has %s" % name)
	check(float(all.attack[1]) > float(all.jump[1]), "attack largest")
	for name in all:
		check(2.0 * float(all[name][1]) * 0.55 >= 44.0,
			"%s min-scale diameter >=44" % name)
	# No overlaps.
	var names := all.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			var d: float = (all[names[i]][0] as Vector2).distance_to(all[names[j]][0])
			check(d >= float(all[names[i]][1]) + float(all[names[j]][1]),
				"no overlap %s/%s" % [names[i], names[j]])
	# Pressed feedback: press registers, lift restores.
	touch.press_at(1, all.attack[0])
	check(touch.attack_held, "attack pressed held")
	touch.lift(1)
	check(not touch.attack_held, "attack release restores")
	# Wrong-count positive control.
	check(not (all.size() == 6),
		"positive control wrong count six fails actual five")
	# Farm profile three.
	touch.profile = "farm"
	check(touch.buttons().size() == 3, "farm thumb count 3")
	print("failures: ", failures)
	quit(1 if failures else 0)
