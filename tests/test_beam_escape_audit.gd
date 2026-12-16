extends SceneTree
const Formation := preload("res://game/formation_strike.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func frame(dir_x: int) -> Dictionary:
	return {"dir": Vector2i(dir_x, 0), "axis": Vector2.ZERO,
		"a": false, "a_pressed": false, "b": false,
		"b_pressed": false}
func run_case(dir_x: int) -> Dictionary:
	var s := Formation.new_game(3, "normal")
	s["invuln"] = 0.0
	# Isolate captor: no other enemy can dive, shoot, or collide.
	for e in s["enemies"]:
		e["alive"] = false
	var captor: Dictionary = s["enemies"][0]
	captor["alive"] = true
	captor["mode"] = "beam"
	captor["t"] = 0.0
	captor["from"] = captor["pos"]
	for i in 240:
		var out: Dictionary = Formation.tick(s,
			[frame(dir_x)], 1.0 / 60.0)
		s = out["state"]
		if s["captive"]:
			break
	return s
func _init() -> void:
	var stayed := run_case(0)
	check("staying in beam captures", stayed["captive"],
		"lives=%s ship_x=%s" % [stayed["lives"],
			stayed["ship_x"]])
	var fled := run_case(1)
	check("fleeing beam escapes", not fled["captive"]
		and int(fled["lives"]) == 3,
		"captive=%s lives=%s ship_x=%s" % [fled["captive"],
			fled["lives"], fled["ship_x"]])
	# Dive target locks at dive start, so a fleeing ship
	# is not homed on for the whole swoop.
	var d := Formation.new_game(3, "normal")
	d["invuln"] = 99.0
	for e in d["enemies"]:
		e["alive"] = false
	var diver: Dictionary = d["enemies"][0]
	diver["alive"] = true
	diver["mode"] = "dive"
	diver["t"] = 0.0
	diver["from"] = diver["pos"]
	diver["target_x"] = float(d["ship_x"])
	for i in 110:
		var out: Dictionary = Formation.tick(d,
			[frame(1)], 1.0 / 60.0)
		d = out["state"]
	check("dive does not home on fleeing ship",
		absf(float(diver["pos"].x)
			- float(d["ship_x"])) > 120.0,
		"diver_x=%s ship_x=%s" % [diver["pos"].x,
			d["ship_x"]])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
