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
	check("beam ring impact read", main.contains(
		"_ring(best_foe.global_position"))
	check("beam visual mesh in attack path",
		main.contains("beam_visual") or main.contains("_beam_mesh"),
		"tracer beam is orbital only main:3818")
	check("beam DOT stack counter", main.contains("beam_stack")
		or main.contains("beam_stacks"), "no stack state")
	check("beam slow read", main.contains("beam_slow")
		or main.contains("\"slow\""), "no beam slow")
	check("impact scale hook present",
		main.contains("_shake = 0.35 * _impact_scale()"))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
