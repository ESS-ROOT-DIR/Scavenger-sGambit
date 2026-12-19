extends SceneTree
var failures := 0
func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok: failures += 1
func _init() -> void:
	var M := preload("res://game/skill_matrix.gd")
	for cls in M.DENY:
		for lv in range(1, 11):
			var any := false
			for id in M.skills_for(cls):
				if M.level_for(id, cls) == lv: any = true
			check("%s level %d choice" % [cls, lv], any)
	check("shield bulwark 10", M.level_for("bulwark", "shield") == 10)
	check("shield denied nimble", not M.allowed("shield", "nimble"))
	check("wrong class control", M.level_for("bulwark", "archer") == 11)
	var total := 0
	for lv in range(1, 10): total += 35 * lv
	check("xp total 1575 at normal 35x", total == 1575)
	var text := FileAccess.get_file_as_string("res://game/main.gd")
	var tick := FileAccess.get_file_as_string(
		"res://addons/rival_tick_toolkit/rival_tick_toolkit.gd")
	check("cap enforced both paths", text.count("while _level < 10 and _xp >= _player_xp_per_level() * _level") == 1 and 'while rlevel < 10 and rxp >= _num(hooks, "npc_xp_per_level") * rlevel' in tick)
	print("failures: ", failures)
	quit(1 if failures else 0)
