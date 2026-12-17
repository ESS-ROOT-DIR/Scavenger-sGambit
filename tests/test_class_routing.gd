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
		src.count("_archer_trap()") == 3)
	check("bomber rocket on dash tech",
		src.contains('elif _class_id == "bomber":')
		and src.contains('"ROCKET JUMP"'))
	check("climber dash up walls; grapple is rival popup only",
		src.contains('_player.dash_up_walls = _class_id == "climber"')
		and src.count('"GRAPPLE"') == 1)
	check("climber air jumps 2",
		src.contains('_player.air_jumps = 2 if _class_id in ["climber", "monk", "phantom"]'))
	# Wrong-class control: rocket branch only bomber.
	check("rocket only bomber branch",
		src.count('"ROCKET JUMP"') == 2)
	# Unchanged controls rerun separately: esdf/gamepad/touch.
	print("test_class_routing: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
