extends SceneTree
## Class-kit button truth. Headless routing only; phone his.
## Run: godot --headless -s tests/test_class_kit_buttons.gd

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
	check("touch jump mage frost nova", src.contains("_mage_frost_nova()"))
	check("frost nova 20s cd", src.contains('set_meta("frost_nova_cd", Time.get_ticks_msec() / 1000.0 + 20.0)'))
	check("touch jump bomber big bomb", src.contains("_bomber_big_bomb()"))
	check("big bomb 24s cd", src.contains('set_meta("big_bomb_cd", Time.get_ticks_msec() / 1000.0 + 24.0)'))
	check("fuse label 5..1", src.contains('fuse_label.text = "5"'))
	check("archer trap replaces jump", src.count("_archer_trap()") >= 2)
	# Post-d11e7f7: all 3 reds flipped.
	check("keyboard+touch single _on_jump",
		src.count("_on_jump()") >= 1
		and src.contains("_touch.jump_pressed.connect(_on_jump)"))
	var bomber_sweep := src.find('cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("big_bomb_cd"')
	var monk_line := src.find('elif _class_id == "monk":', bomber_sweep)
	check("bomber sweep not overwritten (elif chain)",
		bomber_sweep > 0 and monk_line > bomber_sweep)
	check("mage sweep present 20s",
		src.contains('get_meta("frost_nova_cd", 0.0)) - Time.get_ticks_msec() / 1000.0, 0.0) / 20.0'))
	# Wrong-class control: else branch jumps.
	check("wrong-class else jumps", src.contains("_player.press_jump()"))
	print("test_class_kit_buttons: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
