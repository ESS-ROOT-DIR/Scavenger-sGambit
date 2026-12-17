extends SceneTree
const Formation := preload("res://game/formation_strike.gd")
const Stack := preload("res://game/stack_chef.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	# Formation level1: 10s sim, dive+bullet counts sane.
	var s := Formation.new_game(7, "normal")
	var dives := 0
	for i in 600:
		Formation.tick(s, [{"dir": Vector2i.ZERO}], 1.0/60.0)
		s["invuln"] = 9.0
	for e in s["enemies"]:
		if e["mode"] == "dive":
			dives += 1
	check("formation not late-game fast",
		s["enemy_bullets"].size() < 14,
		s["enemy_bullets"].size())
	# Stack landed lettuce pressable on row.
	var st := Stack.new_game(3, "normal")
	var lettuce = null
	for ing in st["ingredients"]:
		if ing["kind"] == "lettuce" and int(ing["x"]) == 160:
			lettuce = ing
	lettuce["y"] = Stack.ROWS_Y[2] - 36.0
	lettuce["row"] = 2
	st["chef"] = Vector2(106, Stack.ROWS_Y[2])
	st["enemies"] = []
	for x in [106, 142, 178, 214]:
		st["chef"] = Vector2(x, Stack.ROWS_Y[2])
		Stack.tick(st, [{"dir": Vector2i.ZERO}], 1.0/60.0)
	check("landed lettuce drops", lettuce["falling"] or int(st["score"]) > 0,
		[lettuce["parts"], st["score"]])
	# Enemy wander exists.
	var st2 := Stack.new_game(9, "normal")
	var wandered := false
	for i in 1800:
		st2["invuln"] = 9.0
		Stack.tick(st2, [{"dir": Vector2i.ZERO}], 1.0/60.0)
		for e in st2["enemies"]:
			if int(e.get("wander_dir", 0)) != 0:
				wandered = true
	check("enemy random wander", wandered)
	var touch_src := FileAccess.get_file_as_string(
		"res://game/arcade_touch.gd")
	check("dpad plus 15", "big * 1.15" in touch_src)
	check("helper labels", "a_label" in touch_src)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
