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
	var player := ""
	for line in FileAccess.get_file_as_string("res://game/player.gd").split("\n"):
		if not line.strip_edges().begins_with("#"):
			player += line + "\n"
	check("impact scale wired shake", main.contains("_shake = 0.35 * _impact_scale()"))
	check("shield slam pose caller", main.contains("_pose(\"shield_slam\")"))
	# Leap lives on the player body; main gates/calls it.
	check("heroic leap behavior func/state/velocity",
		player.contains("func press_heroic_leap()")
		and player.contains("leap_active = true")
		and player.contains("velocity.y = LEAP_SPEED")
		and main.contains("_player.press_heroic_leap()"),
		"comment-only or absent")
	# Ground stomp is _shield_slam, leap-landing trigger only.
	check("atlas ground stomp landing effect",
		main.contains("func _shield_slam()")
		and main.contains(
			"if _class_id == \"shield\" and _leap_was_active:")
		and main.contains("_shield_slam()"),
		"comment-only or absent")
	# Bash rides the class dash: shield dash cd 3.0s, dash
	# button sweep reads _dash_cooldown fraction.
	check("shield bash 3s cooldown sweep",
		main.contains("func _shield_bash()")
		and main.contains(
			"const CLASS_DASH_COOLDOWNS := {\"shield\": 3.0")
		and main.contains(
			"_touch.cooldowns[\"dash\"] = 1.0 - clampf(_player._dash_cooldown"),
		"comment-only or absent")
	var gs := FileAccess.get_file_as_string(
		"res://data/weapons/greatsword.tres")
	check("180 cone swing", gs.contains("arc_degrees = 180"),
		"greatsword arc 160")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
