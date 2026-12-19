extends SceneTree
## Batch 59 audit: Merlin beam animation/impact truth.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch59.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main := ""
	for line in FileAccess.get_file_as_string("res://game/main.gd").split("\n"):
		if not line.strip_edges().begins_with("#"):
			main += line + "\n"
	check("beam DOT tick damage", main.contains("\"kind\": \"beam\"")
		and main.contains("_attack_cooldown = 0.1"))
	check("beam cylinder call impact read",
		main.contains(
			"var beam_from := _player.global_position + Vector3(0, 1.2, 0)")
		and main.contains(
			"_beam_cylinder(beam_from, best_foe.global_position"))
	check("beam visual mesh in attack path",
		main.contains("func _beam_cylinder") and main.contains("CylinderMesh"),
		"tracer beam is orbital only main:3818")
	check("beam DOT stack counter", main.contains("merlin_dot_stacks"), "no stack state")
	# No beam slow in any sheet/desc; Merlin slow is Frost
	# Nova (100% slow, 3s + frost_freeze). Old pin passed on
	# an unrelated "slow" string.
	check("mage slow read frost nova",
		main.contains("func _mage_frost_nova()")
		and main.contains(
			"foe.set_meta(\"slow_left\", 3.0 + _effect(\"frost_freeze\"))")
		and main.contains("foe.set_meta(\"slow_amount\", 1.0)"),
		"no frost nova slow")
	check("impact scale hook present",
		main.contains("_shake = 0.35 * _impact_scale()"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
