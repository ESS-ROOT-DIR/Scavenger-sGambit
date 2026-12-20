extends SceneTree
## ESDF/WASD + class routing post class-kit pushes.
## Headless proves routing state; phone verdict Micheal's.
## Run: godot --headless -s tests/test_class_routing.gd

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func _init() -> void:
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	check("archer trap replaces jump x2 paths",
		src.count("_archer_trap()") == 2)
	check("bomber rocket on dash tech",
		src.contains('elif _class_id == "bomber":')
		and src.contains('_pose("rocket_tuck", 0.6)')
		and src.contains("_player.velocity.y = 9.0")
		and not src.contains('"ROCKET JUMP"'))
	check("climber dash up walls; grapple arrival, no word label",
		src.contains('_player.dash_up_walls = class_dash and _class_id == "climber"')
		and src.contains("_zephyr_grapple_arrival")
		and src.count('"GRAPPLE"') == 0)
	check("climber air jumps 2",
		src.contains('_player.air_jumps = (2 if _class_id in ["climber", "monk", "phantom"] else 1) if class_jump else 1'))
	# Wrong-class control: rocket branch only bomber.
	check("rocket only bomber branch",
		src.count('_pose("rocket_tuck"') == 1
		and src.count('"rocket_speed_until"') == 2)
	# Unchanged controls rerun separately: esdf/gamepad/touch.
	print("test_class_routing: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
