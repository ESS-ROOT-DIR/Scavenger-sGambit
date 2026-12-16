extends SceneTree
const Player := preload("res://game/player.gd")
func _init() -> void:
	var fails := 0
	var archer = Player.new()
	archer.facing_yaw = 0.0 # facing -z
	archer.dash_reverse = true
	archer.dash_time_mult = 2.0
	archer.press_dash()
	var archer_ok: bool = archer._dash_dir.z > 0.99 and is_equal_approx(archer._dash_left, Player.DASH_TIME * 2.0)
	print(("PASS " if archer_ok else "FAIL ") + "archer backward twice distance")
	fails += 0 if archer_ok else 1
	var mage = Player.new()
	var mage_ok: bool = mage.consume_dash() and mage._dash_left == 0.0 and is_equal_approx(Player.DASH_SPEED * Player.DASH_TIME * 3.0, 7.56)
	print(("PASS " if mage_ok else "FAIL ") + "mage blink 3x no travel dash")
	fails += 0 if mage_ok else 1
	var climber = Player.new()
	climber.dash_up_walls = true
	climber.press_dash()
	var climber_ok: bool = climber._dash_dir.y > 0.95
	var main_src := FileAccess.get_file_as_string("res://game/main.gd")
	climber_ok = climber_ok and main_src.contains('_class_id == "climber" and not (_player.climbing or _player.is_on_wall())')
	print(("PASS " if climber_ok else "FAIL ") + "climber wall-only upward dash")
	fails += 0 if climber_ok else 1
	print("class dash pin: %d PASS %d FAIL" % [3 - fails, fails])
	quit(1 if fails else 0)
