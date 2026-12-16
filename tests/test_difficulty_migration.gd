extends SceneTree
const M := preload("res://game/difficulty_migration.gd")
func _init() -> void:
	var checks := {
		"old Hell lands Hell new2": M.migrate({"difficulty": 3})["difficulty"] == 2,
		"old Nightmare lands Nightmare new3": M.migrate({"difficulty": 2})["difficulty"] == 3,
		"Normal untouched": M.migrate({"difficulty": 0})["difficulty"] == 0,
		"Hard untouched": M.migrate({"difficulty": 1})["difficulty"] == 1,
		"unlocked max swaps": M.migrate({"difficulty_unlocked_max": 3})["difficulty_unlocked_max"] == 2,
		"victory keys swap": M.migrate({"victories_by_difficulty": {"2": 5, "3": 7}})["victories_by_difficulty"] == {"3": 5, "2": 7},
		"idempotent second load": M.migrate(M.migrate({"difficulty": 3}))["difficulty"] == 2,
		"bogus clamps": M.migrate({"difficulty": 99})["difficulty"] == 2,
		"marker set": bool(M.migrate({})[M.MARKER]),
	}
	var fails := 0
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		if not checks[k]: fails += 1
	print("difficulty migration pin: %d PASS %d FAIL" % [checks.size() - fails, fails])
	quit(1 if fails else 0)
