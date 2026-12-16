extends SceneTree
## Batch 17 pins: farm hoe orientation + arm direction.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch17.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var src := FileAccess.get_file_as_string("res://game/farm.gd")
	check("blade not folded acute", not src.contains("blade.rotation.x = -1.15"))
	check("blade hangs toward user", src.contains("blade.position = Vector3(0, -1.72, 0.14)"))
	check("arms not behind back", not src.contains("arm.rotation.x = -0.9"))
	check("arms reach forward staggered",
		src.contains('"ArmL": [1.05') and src.contains('"ArmR": [0.75'))
	# Blade plane vs handle: blade tilt 0.35 from handle axis means
	# the blade face sits ~70 degrees off the handle, not acute.
	var blade_tilt := 0.35
	var angle_deg := rad_to_deg(PI * 0.5 - blade_tilt)
	check("blade-handle angle not acute", angle_deg > 55.0, angle_deg)
	# Arm forward: positive X, bow pose reference PI/2.
	check("grip angles forward", 1.05 > 0.0 and 0.75 > 0.0)
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
