extends SceneTree
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var Meta := preload("res://game/meta.gd")
	var m = Meta.new()
	m.victories_by_difficulty = {}
	m.best_act = 4
	check("fresh Hard locked despite act progress", not m.difficulty_unlocked(1))
	m.victories_by_difficulty = {"0": 1}
	check("beat Normal unlocks Hard only", m.difficulty_unlocked(1) and not m.difficulty_unlocked(2))
	m.victories_by_difficulty = {"1": 1}
	check("wrong flag control Hard stays locked", not m.difficulty_unlocked(1))
	print("failures: ", failures)
	quit(1 if failures else 0)
