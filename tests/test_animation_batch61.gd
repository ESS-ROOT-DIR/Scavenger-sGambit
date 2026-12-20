extends SceneTree
## Batch 61: blink distinction Merlin vs Hyperion.
## Round thirteen: real BlinkToolkit behavior, no
## replica. Merlin phases through, Hyperion cannot
## cross a structure footprint, landing beside one
## is fine (old flat 8m anchor cancel refused it).
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch61.gd
const BlinkToolkit := preload(
	"res://addons/blink_toolkit/blink_toolkit.gd")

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
	check("code blink toolkit wired in main",
		main.contains("BlinkToolkit.dest(_class_id,"))
	# Phase is blink_phase invulnerable 1.5s+ (no floating
	# word). _process must not overwrite it every frame.
	check("code mage PHASE invulnerable",
		main.contains("_phase_until = GameClock.now()")
		and main.contains("1.5 + _effect(\"blink_phase\")")
		and main.contains("< _phase_until"),
		"blink_phase set but _process overwrites invulnerable")
	var anchors := [Vector2(0, -8)]
	var merlin := BlinkToolkit.dest("mage", Vector3.ZERO,
		Vector3(0, 0, -1), 7.56, anchors)
	check("merlin blink through building dest succeeds",
		merlin.z < -7.0, merlin)
	var hyper := BlinkToolkit.dest("starfall", Vector3.ZERO,
		Vector3(0, 0, -1), 8.0, anchors)
	check("hyperion dest inside footprint stays",
		hyper == Vector3.ZERO, hyper)
	var crossing := BlinkToolkit.dest("starfall",
		Vector3(0, 0, 6), Vector3(0, 0, -1), 12.0,
		[Vector2(0, 0)])
	check("hyperion crossing footprint cancels",
		crossing == Vector3(0, 0, 6), crossing)
	# Positive control: beside the hut (5m off anchor,
	# outside 4m footprint) lands. Old 8m rule refused.
	var beside := BlinkToolkit.dest("starfall",
		Vector3(5, 0, 0), Vector3(0, 0, -1), 8.0,
		[Vector2(0, -8)])
	check("control: hyperion beside structure lands",
		beside == Vector3(5, 0, -8), beside)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
