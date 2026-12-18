extends SceneTree
## Hero level gate pins, standalone.
## Run: godot --headless -s tests/test_hero_level_gates.gd

const Gates := preload("res://game/hero_level_gates.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name
		+ ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	# Every skill file gated, no extras: read the data dir.
	var dir := DirAccess.open("res://data/skills")
	var files: Array = []
	for f in dir.get_files():
		if f.ends_with(".tres"):
			files.append(f.trim_suffix(".tres"))
	files.sort()
	var gated: Array = Gates.GATES.keys()
	gated.sort()
	check("all 20 skills gated, table matches data dir",
		files == gated and files.size() == 20, files)
	check("Bulwark not early",
		Gates.gate_for("bulwark") == 10
		and not Gates.level_ok(4, "bulwark")
		and not Gates.level_ok(9, "bulwark")
		and Gates.level_ok(10, "bulwark"))
	check("level 1 opens only the four roots",
		Gates.open_at(1) == ["roundhouse", "sharpness", "swift", "vitality"],
		Gates.open_at(1))
	check("level 20 opens everything, capstone last",
		Gates.open_at(20).size() == 20
		and Gates.gate_for("fan_of_knives") == 20
		and Gates.next_gate(20).is_empty())
	check("unknown skill fails closed at cap",
		Gates.gate_for("brand_new_ability") == Gates.MAX_LEVEL
		and not Gates.level_ok(19, "brand_new_ability"))
	check("gates monotonic along prereq chains",
		Gates.gate_for("vitality") < Gates.gate_for("vitality2")
		and Gates.gate_for("vitality2") < Gates.gate_for("second_wind")
		and Gates.gate_for("second_wind")
			< Gates.gate_for("second_wind2")
		and Gates.gate_for("bulwark") < Gates.gate_for("thorns_poise")
		and Gates.gate_for("offhand") < Gates.gate_for("ballistics"))
	check("xp curve pinned 20 per level",
		Gates.xp_to_next(1) == 20 and Gates.xp_to_next(10) == 200
		and Gates.xp_to_next(20) == 0
		and Gates.total_xp_for_level(20) == 3800)
	check("level from total xp round-trips",
		Gates.level_for_total_xp(0) == 1
		and Gates.level_for_total_xp(3799) == 19
		and Gates.level_for_total_xp(3800) == 20
		and Gates.level_for_total_xp(999999) == 20)
	check("next gate names upcoming skills",
		Gates.next_gate(1)["level"] == 3
		and Gates.next_gate(9) == {"level": 10, "skills": ["bulwark"]})
	var rows := Gates.rows(5)
	check("rows cover all skills with locked reasons",
		rows.size() == 20
		and rows.filter(func(r: Dictionary) -> bool:
			return r["locked"]).size() == 10, rows.size())
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
