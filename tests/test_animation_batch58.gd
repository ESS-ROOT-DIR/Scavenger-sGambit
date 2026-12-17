extends SceneTree
## Batch 58 audit: Atlas animation/impact truth.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch58.gd

const Pantheon := preload("res://addons/anim/pantheon_identity.gd")

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var d: Dictionary = Pantheon.detail("shield")
	check("atlas grip shield_forward", d.get("grip") == "shield_forward", d)
	check("atlas impact 1.5", is_equal_approx(float(d.get("impact", 0)), 1.5))
	check("atlas swing 0.55 lean bounce",
		is_equal_approx(float(d.get("swing", 0)), 0.55)
		and d.has("lean") and d.has("bounce"))
	var main := ""
	for line in FileAccess.get_file_as_string("res://game/main.gd").split("\n"):
		if not line.strip_edges().begins_with("#"):
			main += line + "\n"
	check("impact scale wired shake", main.contains("_shake = 0.35 * _impact_scale()"))
	check("shield slam pose caller", main.contains("_pose(\"shield_slam\")"))
	check("heroic leap behavior func/state/velocity",
		(main.contains("func _heroic_leap") or main.contains("heroic_leaping"))
		and main.contains("velocity"), "comment-only or absent")
	check("atlas ground stomp landing effect",
		main.contains("func _ground_stomp") or main.contains("atlas_stomp"),
		"comment-only or absent")
	check("shield bash 3s cooldown sweep",
		main.contains("shield_bash_cooldown") and main.contains("3.0"),
		"comment-only or absent")
	var gs := FileAccess.get_file_as_string(
		"res://data/weapons/greatsword.tres")
	check("180 cone swing", gs.contains("arc_degrees = 180"),
		"greatsword arc 160")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
