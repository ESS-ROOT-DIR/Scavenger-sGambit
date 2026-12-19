extends SceneTree
## Batch 17 pins: farm hoe orientation + arm direction.
## Behavior, not source text (SG8-22 conversion 2026-12-19):
## build the real hoe and swing the real arm grips.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch17.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var farm = load("res://game/farm.gd").new()
	farm._build_hoe()
	var blade: Node3D = farm.hoe.get_child(1)
	check("blade not folded acute",
		absf(blade.rotation.x - 0.35) < 0.001, blade.rotation)
	check("blade hangs toward user",
		blade.position == Vector3(0, -1.72, 0.14), blade.position)
	var player := CharacterBody3D.new()
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	player.add_child(arm_l)
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	player.add_child(arm_r)
	farm.player = player
	farm._swing_arms(0.0)
	check("arms not behind back",
		arm_l.rotation.x > 0.0 and arm_r.rotation.x > 0.0,
		[arm_l.rotation, arm_r.rotation])
	check("arms reach forward staggered",
		absf(arm_l.rotation.x - 1.05) < 0.001
		and absf(arm_r.rotation.x - 0.75) < 0.001
		and absf(arm_l.rotation.z + 0.18) < 0.001
		and absf(arm_r.rotation.z - 0.18) < 0.001,
		[arm_l.rotation, arm_r.rotation])
	# Blade plane vs handle: blade tilt 0.35 from handle axis means
	# the blade face sits ~70 degrees off the handle, not acute.
	var angle_deg := rad_to_deg(PI * 0.5 - blade.rotation.x)
	check("blade-handle angle not acute", angle_deg > 55.0, angle_deg)
	check("grip angles forward",
		arm_l.rotation.x > arm_r.rotation.x
		and arm_r.rotation.x > 0.0)
	player.free()
	farm.free()
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
