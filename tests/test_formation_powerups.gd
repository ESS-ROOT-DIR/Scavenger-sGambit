extends SceneTree
const Sim := preload("res://game/formation_strike.gd")
var failures := 0
func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1
func pickup(kind: String) -> Dictionary:
	var s := Sim.new_game(5, "normal")
	s["enemies"] = []
	s["powerups"] = [{"kind": kind,
		"pos": Vector2(s["ship_x"], Sim.SHIP_Y),
		"vel": Vector2.ZERO}]
	Sim.tick(s, [{"dir": Vector2i.ZERO}], 1.0/60.0)
	return s
func _init() -> void:
	check("W weapon up", pickup("W")["weapon"] == 2)
	check("F fire up", pickup("F")["fire_level"] == 2)
	check("S shield", pickup("S")["shield"] == true)
	check("plus life", pickup("+")["lives"] == 4)
	var s := pickup("S")
	s["invuln"] = 0.0
	s["enemy_bullets"] = [{"pos": Vector2(s["ship_x"],
		Sim.SHIP_Y), "vel": Vector2.ZERO}]
	Sim.tick(s, [{"dir": Vector2i.ZERO}], 1.0/60.0)
	check("shield absorbs hit", s["lives"] == 3
		and s["shield"] == false, [s["lives"], s["shield"]])
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
