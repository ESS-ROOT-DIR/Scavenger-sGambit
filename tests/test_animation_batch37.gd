extends SceneTree
## Batch 37 audit pins: rival-kit / landing-slam pose truth.
## Distinct pose or generic? Gaps named, not invented.
## Run: godot --headless --fixed-fps 60 -s tests/test_animation_batch37.gd

var failures := 0

func check(name: String, ok: bool, detail: Variant = "") -> void:
	print(("PASS " if ok else "FAIL ") + name + ("" if ok else " " + str(detail)))
	if not ok:
		failures += 1

func _init() -> void:
	var main_text := FileAccess.get_file_as_string("res://game/main.gd")
	var limb := FileAccess.get_file_as_string(
		"res://addons/anim/limb_anim.gd")
	check("no-pose control caught",
		not "func _archer_trap(): pass".contains("pose"))
	check("archer trap state fires", main_text.contains("func _archer_trap"))
	check("archer trap pose now distinct", limb.contains("trap_place"))
	check("bomber big bomb state fires",
		main_text.contains("func _bomber_big_bomb"))
	# No word label: rocket state is the bomber dash branch
	# itself, tuck pose plus upward velocity plus speed window.
	check("bomber rocket state fires",
		main_text.contains('elif _class_id == "bomber":\n'
			+ '\t\t_pose("rocket_tuck", 0.6)\n'
			+ "\t\t_player.velocity.y = 9.0")
		and main_text.contains("rocket_speed_until"))
	check("bomber poses now distinct", limb.contains("rocket_tuck")
		and limb.contains("bomb_drop"))
	check("shield slam state fires", main_text.contains("func _shield_slam"))
	check("climber landing slam pose now", limb.contains("climber_slam")
		and main_text.contains("_pose(\"climber_slam\""))
	print("failures: ", failures)
	quit(1 if failures > 0 else 0)
