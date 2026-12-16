extends SceneTree
## Panel-open stuck-input truth: opening a panel mid-hold
## (release_all packet) leaves no attack/stick role stuck
## after close, closing does not resurrect a held role,
## simulated stuck role detected. Main call site packet:
## _open_panel (main.gd:1782) is the single choke point;
## add _touch.release_all() there before _panel.visible.
## Run: godot --headless -s tests/test_panel_stuck_input.gd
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

func stuck(tc: Control) -> bool:
	return tc.attack_held or tc.interact_held or tc.stick != Vector2.ZERO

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

	# Mid-hold: attack + stick, panel opens (packet call).
	tc.press_at(0, buttons["attack"][0])
	tc.press_at(1, Vector2(200, 500))
	tc.drag_at(1, Vector2(280, 500), Vector2(80, 0))
	check("held before panel", stuck(tc))
	panel.open()
	tc.release_all()  # packet: _open_panel choke point
	check("panel open clears held roles", not stuck(tc))
	# Finger lifts during panel: no error, no resurrection.
	tc.lift(0)
	tc.lift(1)
	panel.close()
	await process_frame
	check("close does not resurrect held role", not stuck(tc))

	# Fresh press after close works normally.
	tc.press_at(0, buttons["attack"][0])
	check("fresh press after close holds", tc.attack_held)
	tc.lift(0)
	check("fresh lift clears", not tc.attack_held)

	# release_all idempotent, safe with nothing held.
	tc.release_all()
	tc.release_all()
	check("release_all idempotent", not stuck(tc))

	# Positive control: simulated stuck role detected, and
	# panel-open packet clears even that.
	tc.attack_held = true
	tc.stick = Vector2(0.5, 0)
	check("simulated stuck detected", stuck(tc))
	panel.open()
	tc.release_all()
	panel.close()
	check("packet clears simulated stuck", not stuck(tc))

	print("test_panel_stuck_input: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
