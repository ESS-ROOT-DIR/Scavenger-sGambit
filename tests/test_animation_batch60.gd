extends SceneTree
## Batch 60 spec: Atlas bubble friendly-only + leap fader.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch60.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func code(path: String) -> String:
	var out := ""
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if not line.strip_edges().begins_with("#"):
			out += line + "\n"
	return out

func _init() -> void:
	var main := code("res://game/main.gd")
	var player := code("res://game/player.gd")
	check("leap cd meta 10s set", main.contains("leap_cd")
		and main.contains("_jump_cd(10.0)"))
	check("leap fader jump sweep shield",
		main.contains("leap_cd\", 0.0)) - GameClock.now()"),
		"no shield branch in cooldowns jump fader main:1685")
	# Bubble node exists for other classes; Atlas (shield)
	# frees it in set_class and creation is shield-guarded,
	# so Atlas bubble is friendlies-only.
	check("bubble not self-attached only",
		player.contains(
			"\t\tif id == \"shield\":\n\t\t\tbubble_node.queue_free()")
		and player.contains(
			"if class_id != \"shield\":\n\t\tvar bubble: Node = ShieldBubble.new()"),
		"Atlas self bubble kept, friendlies-only ruling violated")
	check("bubble friendly target logic",
		main.contains("friendly") and main.contains("bubble"),
		"no friendly bubble target in main")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
