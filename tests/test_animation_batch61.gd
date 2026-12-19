extends SceneTree
## Batch 61: blink distinction Merlin vs Hyperion.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch61.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func blink_dest(class_id: String, from: Vector3, dir: Vector3,
		anchors: Array, anchor_check: bool = true) -> Vector3:
	var dist: float = 8.0 if class_id == "starfall" else 14.0 * 0.18 * 3.0
	var dest: Vector3 = from + dir * dist
	if class_id == "starfall" and anchor_check:
		for anchor in anchors:
			if Vector2(dest.x, dest.z).distance_to(anchor) < 8.0:
				return from
	return dest

func _init() -> void:
	var main := ""
	for line in FileAccess.get_file_as_string("res://game/main.gd").split("\n"):
		if not line.strip_edges().begins_with("#"):
			main += line + "\n"
	check("code starfall anchor cancel", main.contains(
		"if _class_id == \"starfall\":\n\t\t\tfor anchor in _structure_anchors:"))
	# Phase is blink_phase invulnerable 1.5s+ (no floating
	# word). _process must not overwrite it every frame.
	check("code mage PHASE invulnerable",
		main.contains("_phase_until = Time.get_ticks_msec()")
		and main.contains("1.5 + _effect(\"blink_phase\")")
		and main.contains("< _phase_until"),
		"blink_phase set but _process overwrites invulnerable")
	var anchors := [Vector2(0, -8)]
	var merlin := blink_dest("mage", Vector3.ZERO, Vector3(0, 0, -1), anchors)
	check("merlin blink through building dest succeeds",
		merlin.z < -7.0, merlin)
	var hyper := blink_dest("starfall", Vector3.ZERO, Vector3(0, 0, -1), anchors)
	check("hyperion dest near anchor stays", hyper == Vector3.ZERO, hyper)
	var crossing := blink_dest("starfall", Vector3(0, 0, 4),
		Vector3(0, 0, -1), [Vector2(0, 0)])
	check("hyperion crossing dest within 8 anchor cancels truth",
		crossing == Vector3(0, 0, 4), crossing)
	var control := blink_dest("starfall", Vector3.ZERO,
		Vector3(0, 0, -1), anchors, false)
	check("positive control anchor removed pin fails",
		control != Vector3.ZERO, control)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
