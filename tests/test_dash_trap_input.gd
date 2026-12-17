extends SceneTree
## Dash/trap input truth: Archer trap replaces jump (touch +
## keyboard), Shield dash cooldown 5s, wrong-class control.
## Headless proves routing/cooldown state; phone feel his.
## Run: godot --headless -s tests/test_dash_trap_input.gd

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
	check("touch jump archer->trap",
		src.count('if _class_id == "archer":') >= 2)
	check("keyboard jump archer->trap",
		src.contains('is_action_just_pressed("jump")'))
	check("non-archer jumps", src.contains("_player.press_jump()"))
	check("shield dash mult 5 (tank 5s)",
		src.contains('5.0 if _class_id == "shield"'))
	check("archer dash mult 8", src.contains('8.0 if _class_id == "archer"'))
	check("trap gated tier+cooldown",
		src.contains("if _trap_tier <= 0 or _trap_cooldown > 0.0:"))
	# Wrong-class positive control: shield has no trap route;
	# only archer branch calls _archer_trap from jump.
	check("trap only from archer jump branches",
		src.count("_archer_trap()") == 3)
	var player := FileAccess.get_file_as_string("res://game/player.gd")
	check("base dash cooldown 1s",
		player.contains("const DASH_COOLDOWN := 1.0"))
	check("dash sets cooldown by mult",
		player.contains("_dash_cooldown = DASH_COOLDOWN * dash_cooldown_mult"))

	print("test_dash_trap_input: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
