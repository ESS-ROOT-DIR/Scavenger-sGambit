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
	# Reds plain.
	check("RED keyboard jump no mage/bomber route",
		src.count("_mage_frost_nova()") == 2
		and src.count("_bomber_big_bomb()") == 2)
	var bomber_sweep := src.find('cooldowns["jump"] = clampf(1.0 - maxf(float(get_meta("big_bomb_cd"')
	var monk_overwrite := src.find('cooldowns["jump"] = 1.0 - clampf(float(get_meta("monk_stomp_cooldown"')
	check("RED bomber sweep overwritten by monk line",
		bomber_sweep > 0 and monk_overwrite > bomber_sweep)
	check("RED mage no cooldown sweep",
		not src.contains('cooldowns["jump"]') or not src.contains("frost_nova_cd\", 0.0)) - Time"))
	# Wrong-class control: else branch jumps.
	check("wrong-class else jumps", src.contains("_player.press_jump()"))
	print("test_class_kit_buttons: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
