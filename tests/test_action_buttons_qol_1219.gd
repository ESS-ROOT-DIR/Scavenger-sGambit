extends SceneTree
## Action-button QoL: fat-finger hit pad (nearest wins),
## multi-finger held state, slide-off release.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var TC = load("res://game/touch_controls.gd")
	var touch = TC.new()
	root.add_child(touch)
	await process_frame
	var all: Dictionary = touch.buttons()
	var atk: Vector2 = all.attack[0]
	var atk_r: float = float(all.attack[1])
	# Fat pad: a thumb landing just outside the medallion
	# (within the pad) still presses attack.
	touch.press_at(1, atk + Vector2(atk_r + 8.0, 0))
	check(touch.attack_held, "fat pad outside medallion presses attack")
	touch.lift(1)
	# Positive control: far outside every pad is look, not attack.
	var far := atk + Vector2(atk_r + 90.0, -160.0)
	touch.press_at(2, far)
	check(not touch.attack_held, "far press does not press attack")
	touch.lift(2)
	# Multi-finger: two fingers on attack, lifting one keeps
	# held until the last one lifts.
	touch.press_at(3, atk)
	touch.press_at(4, atk + Vector2(6, 6))
	check(touch.attack_held, "two fingers hold attack")
	touch.lift(3)
	check(touch.attack_held, "lifting one finger keeps attack held")
	touch.lift(4)
	check(not touch.attack_held, "last finger lift releases attack")
	# Slide-off: dragging the attack finger well off the
	# button releases held instead of sticking forever.
	touch.press_at(5, atk)
	check(touch.attack_held, "attack held before slide-off")
	touch.drag_at(5, atk + Vector2(-260, -260), Vector2(-260, -260))
	check(not touch.attack_held, "slide-off releases attack held")
	touch.lift(5)
	# Nearest wins inside overlapping pads: a point nearer
	# jump than attack presses jump, never attack.
	var jump: Vector2 = all.jump[0]
	var near_jump := jump + Vector2(0, float(all.jump[1]) + 6.0)
	var fired := {"jump": false}
	touch.jump_pressed.connect(func() -> void: fired.jump = true)
	touch.press_at(6, near_jump)
	check(bool(fired.jump) and not touch.attack_held,
		"nearest pad wins jump")
	touch.lift(6)
	print("failures: ", failures)
	quit(1 if failures else 0)
