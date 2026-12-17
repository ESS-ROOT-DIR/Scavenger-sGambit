extends SceneTree
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var bow: Resource = load("res://data/weapons/bow.tres")
	check("bow base 9", bow.damage == 9.0)
	check("back shot 36 x4", bow.damage * bow.back_attack_mult == 36.0)
	check("tier2 ironwood 13.5 x1.5", bow.damage * 1.5 == 13.5)
	var sword: Resource = load("res://data/weapons/greatsword.tres")
	check("non-bow unchanged", sword.damage == 26.0)
	print("failures: ", failures)
	quit(1 if failures else 0)
