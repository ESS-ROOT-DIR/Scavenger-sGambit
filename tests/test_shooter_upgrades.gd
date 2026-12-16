extends SceneTree
const Formation := preload("res://game/formation_strike.gd")
const Rockfall := preload("res://game/rockfall_blaster.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func frame(a: bool) -> Dictionary:
	return {"dir": Vector2i.ZERO, "axis": Vector2.ZERO,
		"a": a, "a_pressed": a, "b": false,
		"b_pressed": false}
func _init() -> void:
	# Weapon upgrade: powerup pickup raises tier, fire spreads.
	var s := Formation.new_game(3, "normal")
	s["powerups"] = [{"pos": Vector2(s["ship_x"], 680),
		"vel": Vector2.ZERO}]
	var out: Dictionary = Formation.tick(s, [frame(false)],
		1.0 / 60.0)
	s = out["state"]
	check("formation powerup weapon 2", int(s["weapon"]) == 2)
	out = Formation.tick(s, [frame(true)], 1.0 / 60.0)
	s = out["state"]
	check("weapon 2 fires spread 3",
		s["bullets"].size() >= 3, s["bullets"].size())
	# Capture: beam enemy over ship captures.
	s = Formation.new_game(3, "normal")
	s["invuln"] = 0.0
	var captor: Dictionary = s["enemies"][0]
	captor["mode"] = "beam"
	captor["t"] = 1.3
	captor["from"] = captor["pos"]
	for i in 10:
		out = Formation.tick(s, [frame(false)], 1.0 / 60.0)
		s = out["state"]
	check("tractor capture takes ship", s["captive"],
		s["lives"])
	# Rescue: shoot carrying captor, dual ship joins.
	s["invuln"] = 5.0
	for e in s["enemies"]:
		if e.get("carrying", false):
			s["bullets"] = [{"pos": e["pos"],
				"vel": Vector2.ZERO}]
	out = Formation.tick(s, [frame(false)], 1.0 / 60.0)
	s = out["state"]
	check("rescue grants dual ship", s["dual"])
	out = Formation.tick(s, [frame(true)], 1.0 / 60.0)
	s = out["state"]
	check("dual fires double", s["bullets"].size() >= 2,
		s["bullets"].size())
	# Rockfall upgrades to dual at max weapon.
	var r := Rockfall.new_game(3, "normal")
	r["weapon"] = 3
	r["powerups"] = [{"pos": Vector2(r["ship_x"], 680),
		"vel": Vector2.ZERO}]
	out = Rockfall.tick(r, [frame(false)], 1.0 / 60.0)
	r = out["state"]
	check("rockfall max powerup grants dual", r["dual"])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
