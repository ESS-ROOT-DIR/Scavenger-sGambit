extends SceneTree
## Touch joystick/buttons post-menu truth: input live after
## menu open/close cycles, dead-input positive control.
## Headless proves signal/state paths only; it cannot prove
## Micheal's finger, phone digitizer, or render visibility.
## Run: godot --headless -s tests/test_touch_post_menu.gd
const TouchControls := preload("res://game/touch_controls.gd")
const ControlsPanel := preload("res://game/controls_panel.gd")
const Bindings := preload("res://addons/input/bindings.gd")
const GamepadLayout := preload("res://game/gamepad_layout.gd")

var _pass := 0
var _fail := 0

func check(name: String, ok: bool) -> void:
	if ok:
		_pass += 1
	else:
		_fail += 1
		print("FAIL ", name)

func _init() -> void:
	await process_frame
	var tc: Control = TouchControls.new()
	tc.size = Vector2(1280, 720)
	root.add_child(tc)
	var panel: Control = ControlsPanel.new()
	root.add_child(panel)
	panel.bind(Bindings.new(), GamepadLayout.new())
	await process_frame
	var buttons: Dictionary = tc.buttons()
	var attacks := [0]
	var jumps := [0]
	tc.attack_pressed.connect(func(): attacks[0] += 1)
	tc.jump_pressed.connect(func(): jumps[0] += 1)

	for cycle in 3:
		panel.open()
		tc.release_all()  # main _open_panel choke point
		await process_frame
		panel.close()
		await process_frame
		tc.press_at(0, buttons["attack"][0])
		tc.lift(0)
		tc.press_at(1, buttons["jump"][0])
		tc.lift(1)
		tc.press_at(2, Vector2(200, 500))
		tc.drag_at(2, Vector2(280, 500), Vector2(80, 0))
		check("cycle %d stick live post-menu" % cycle,
			tc.stick != Vector2.ZERO)
		tc.lift(2)
	check("attack live after 3 menu cycles", attacks[0] == 3)
	check("jump live after 3 menu cycles", jumps[0] == 3)
	check("stick clears on lift post-menu", tc.stick == Vector2.ZERO)

	# Dead-input positive control: hidden touch + release_all
	# state is detectably dead, then revives.
	tc.visible = false
	tc.release_all()
	check("dead state detected", not tc.visible
		and not tc.attack_held and tc.stick == Vector2.ZERO)
	tc.visible = true
	tc.press_at(0, buttons["attack"][0])
	check("revives after dead state", attacks[0] == 4)
	tc.lift(0)

	print("test_touch_post_menu: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
