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
		and main.contains("+ 10.0"))
	check("leap fader jump sweep shield",
		main.contains("leap_cd\") - Time") or main.contains("leap_cd\") -"),
		"no shield branch in cooldowns jump fader main:1685")
	check("bubble not self-attached only",
		not player.contains("bubble.name = \"ShieldBubble\""),
		"player.gd self bubble, friendlies-only ruling violated")
	check("bubble friendly target logic",
		main.contains("friendly") and main.contains("bubble"),
		"no friendly bubble target in main")
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
