extends SceneTree
var failures := 0
func check(n: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + n)
	if not ok: failures += 1
func _init() -> void:
	var t := FileAccess.get_file_as_string("res://game/main.gd")
	check("fan requires skill unlock", t.contains('_skill_tree.is_unlocked("fan_of_knives")'))
	check("fan excludes critters", t.contains('foe.get("kind") not in ["rat", "rabbit"]'))
	check("bomber auto-kill bomber only", t.contains('_class_id == "bomber" and creature.kind in ["rat", "rabbit"]'))
	print("failures: ", failures)
	quit(1 if failures else 0)
