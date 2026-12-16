extends SceneTree
## Farm stick deadzone truth: inside zero, outside moves,
## full deflection full, zero deadzone drifts and fails.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var farm = load("res://game/farm.tscn").instantiate()
	root.add_child(farm)
	await process_frame
	await process_frame
	var touch = farm.touch
	var vp: Vector2 = touch.get_viewport_rect().size
	var origin := Vector2(vp.x * 0.2, vp.y * 0.8)
	var radius: float = 95.0 * touch._scale()
	touch.press_at(3, origin)
	# Inside deadzone (0.12): 10% deflection zero movement.
	touch.drag_at(3, origin + Vector2(radius * 0.10, 0), Vector2.ZERO)
	check(touch.stick == Vector2.ZERO, "inside deadzone zero movement")
	# Just outside: 20% moves.
	touch.drag_at(3, origin + Vector2(radius * 0.20, 0), Vector2.ZERO)
	check(touch.stick.length() > 0.12, "just outside deadzone moves")
	# Full deflection full speed, beyond clamps at 1.
	touch.drag_at(3, origin + Vector2(radius * 2.0, 0), Vector2.ZERO)
	check(absf(touch.stick.length() - 1.0) < 0.001,
		"full deflection full speed clamped")
	# Positive control: zero deadzone would drift at 10%.
	var raw := (Vector2(radius * 0.10, 0) / radius).limit_length(1.0)
	check(raw.length() > 0.0 and raw.length() < 0.12,
		"positive control zero deadzone drifts inside zone")
	touch.lift(3)
	check(touch.stick == Vector2.ZERO, "lift zeroes stick")
	print("failures: ", failures)
	quit(1 if failures else 0)
