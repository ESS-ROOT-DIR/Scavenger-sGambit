extends SceneTree
## Staged-load countdown input truth: actors inert, no
## move/attack leak, held input cleared at go. Pins current
## main state honestly: process gate + inert actors hold,
## touch attack signal path and held-at-go are the reds.
## Run: godot --headless -s tests/test_countdown_input.gd
const TouchControls := preload("res://game/touch_controls.gd")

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
	var src := FileAccess.get_file_as_string("res://game/main.gd")
	# Freeze mass lives in the transition toolkit now.
	var kit := FileAccess.get_file_as_string(
		"res://addons/transition_toolkit/transition_toolkit.gd")
	# Inert actors + process gate hold.
	check("rivals disabled in transition",
		kit.contains("body.process_mode = Node.PROCESS_MODE_DISABLED"))
	check("creatures disabled in transition",
		src.contains("TransitionToolkit.freeze_bodies(_creatures)"))
	check("brains off in transition",
		kit.contains("body.brain.enabled = false"))
	check("process returns during transition",
		src.contains("if _tick_act_transition(delta):"))
	check("player move zeroed each tick",
		src.contains("_player.move_input = Vector2.ZERO"))
	check("actors re-enabled at go",
		src.contains("rival.process_mode = Node.PROCESS_MODE_PAUSABLE"))
	# Reds, pinned plainly: touch attack signal reaches
	# _try_attack with no transition gate; no release_all at
	# transition begin or go, so held stick/attack survives.
	var try_attack := src.substr(src.find("func _try_attack"))
	try_attack = try_attack.substr(0, try_attack.find("\nfunc "))
	check("touch attack gated during countdown (b9ebf62)",
		try_attack.contains("_transition_stage >= 0"))
	var begin := src.substr(src.find("func _begin_act_transition"))
	begin = begin.substr(0, begin.find("\nfunc "))
	check("release_all at transition begin (b9ebf62)",
		begin.contains("release_all"))
	var tick := src.substr(src.find("func _transition_hooks"))
	check("release_all at go", tick.contains(
		"release_all() # go: no held attack carries in"))
	# Lane guard behavior: release_all at go clears held.
	var tc: Control = TouchControls.new()
	tc.size = Vector2(1280, 720)
	root.add_child(tc)
	await process_frame
	var buttons: Dictionary = tc.buttons()
	tc.press_at(0, buttons["attack"][0])
	tc.press_at(1, Vector2(200, 500))
	tc.drag_at(1, Vector2(280, 500), Vector2(80, 0))
	check("held input caught (positive control)",
		tc.attack_held and tc.stick != Vector2.ZERO)
	tc.release_all()  # packet: call at begin and at go
	check("held cleared at go", not tc.attack_held
		and tc.stick == Vector2.ZERO)

	print("test_countdown_input: %d PASS, %d FAIL" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
