extends SceneTree
## Every platform reachable: simulated jump apex clears
## every vertical gap in the level chain, BFS from floor.
const Bubble := preload("res://game/bubble_trappers.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func _init() -> void:
	# Simulated apex through the real sim.
	var state := Bubble.new_game(7, "normal", 1, false)
	state["enemies"] = []
	var p: Dictionary = state["players"][0]
	p["pos"] = Vector2(384, 588)
	p["on_floor"] = true
	var frame := {"dir": Vector2i.ZERO, "a": false,
		"b": true, "a_pressed": false, "b_pressed": true}
	var out: Dictionary = Bubble.tick(state, [frame], 1.0 / 60.0)
	state = out["state"]
	frame["b_pressed"] = false
	var apex := 588.0
	for i in 90:
		out = Bubble.tick(state, [frame], 1.0 / 60.0)
		state = out["state"]
		apex = minf(apex,
			float(state["players"][0]["pos"].y))
	var height := 588.0 - apex
	check("simulated jump apex over 130px", height > 130.0,
		height)
	for li in Bubble.LEVELS.size():
		var plats: Array = Bubble.LEVELS[li]["platforms"]
		var reached := {0: true}
		var changed := true
		while changed:
			changed = false
			for i in plats.size():
				if not reached.has(i):
					continue
				for j in plats.size():
					if reached.has(j):
						continue
					var rise: float = plats[i][1] - plats[j][1]
					var gap_x := maxf(0.0, maxf(
						plats[j][0] - (plats[i][0] + plats[i][2]),
						plats[i][0] - (plats[j][0] + plats[j][2])))
					if rise > 0.0 and rise < height - 12.0 \
							and gap_x < 190.0:
						reached[j] = true
						changed = true
		check("level %d all platforms reachable" % (li + 1),
			reached.size() == plats.size(),
			[reached.size(), plats.size()])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
