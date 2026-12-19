extends SceneTree
var failures := 0
func check(n: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + n)
	if not ok: failures += 1
func _init() -> void:
	var t := FileAccess.get_file_as_string("res://game/main.gd")
	var autos := FileAccess.get_file_as_string("res://addons/player_autos_toolkit/player_autos_toolkit.gd")
	check("fan requires skill unlock", t.contains('_skill_tree.is_unlocked("fan_of_knives")'))
	check("fan excludes critters", autos.contains('foe.get("kind") not in ["rat", "rabbit"]') and autos.contains('"damage": 14.0'))
	check("bomber auto-kill bomber only", t.contains('Bomber firecracker'))
	print("failures: ", failures)
	quit(1 if failures else 0)
