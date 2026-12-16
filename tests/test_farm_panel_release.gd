extends SceneTree
## Farm panel release_all truth (e7dfc60): Bag/Craft/Shop open
## via _show_bag clears stick + Action, toggle-close returns
## before release so the closing tap is not eaten.
## Run: godot --headless -s tests/test_farm_panel_release.gd
const TouchControls := preload("res://game/touch_controls.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func stuck(tc: Control) -> bool:
	return tc.interact_held or tc.attack_held or tc.stick != Vector2.ZERO

func _init() -> void:
	await process_frame
	# Source truth on current farm.gd.
	var src := FileAccess.get_file_as_string("res://game/farm.gd")
	var show := src.substr(src.find("func _show_bag"))
	var toggle_close := show.find("bag_panel.visible = false")
	var release := show.find("touch.release_all()")
	check("toggle-close before release (tap not eaten)",
		toggle_close > 0 and release > toggle_close)
	check("bag/craft route through _show_bag",
		src.contains('_show_bag("bag")') and src.contains('_show_bag("craft")'))
	check("shop mode in same panel", show.contains('mode == "shop"'))

	# Behavior: farm profile, Action held + stick, open clears.
	var tc: Control = TouchControls.new()
	tc.profile = "farm"
	tc.size = Vector2(1280, 720)
	root.add_child(tc)
	await process_frame
	var buttons: Dictionary = tc.buttons()
	tc.press_at(0, buttons["interact"][0])
	tc.press_at(1, Vector2(200, 500))
	tc.drag_at(1, Vector2(280, 500), Vector2(80, 0))
	check("action+stick held pre-open", stuck(tc))
	tc.release_all()  # _show_bag open path
	check("open clears stick+action", not stuck(tc))
	# Toggle-close: no release call, fresh tap still registers.
	var bag_taps := [0]
	tc.bag_pressed.connect(func(): bag_taps[0] += 1)
	tc.press_at(0, buttons["bag"][0])
	check("closing tap registers, not eaten", bag_taps[0] == 1)
	# Positive control stuck detected then cleared.
	tc.interact_held = true
	tc.stick = Vector2(0.5, 0)
	check("stuck detected", stuck(tc))
	tc.release_all()
	check("stuck cleared", not stuck(tc))

	print("test_farm_panel_release: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
