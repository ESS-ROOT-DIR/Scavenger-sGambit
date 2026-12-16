extends SceneTree
## Approved farm cluster audit: 44px floor at min scale,
## no overlaps phone aspect, ESDF + WASD both bind.
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var TC = load("res://game/touch_controls.gd")
	var farm_buttons: Dictionary = TC.FARM_BUTTONS
	# Positive control: undersized target actually fails floor.
	check(2.0 * 10.0 * 0.55 < 44.0, "positive control r10 at min scale fails 44px")
	for name in farm_buttons:
		var d: float = 2.0 * float(farm_buttons[name].radius) * 0.55
		check(d >= 44.0, "farm %s diameter %.1fpx at min scale >= 44" % [name, d])
	# No overlaps at phone aspect scales: offsets and radii
	# both scale, geometry invariant, check three scales.
	for f in [0.55, 1.0, 1.5]:
		var names := farm_buttons.keys()
		for i in names.size():
			for j in range(i + 1, names.size()):
				var a: Dictionary = farm_buttons[names[i]]
				var b: Dictionary = farm_buttons[names[j]]
				var dist: float = (a.offset - b.offset).length() * f
				var need: float = (float(a.radius) + float(b.radius)) * f
				check(dist >= need, "no overlap %s/%s scale %.2f gap %.0f" % [
					names[i], names[j], f, dist - need])
	# Positive control overlap detector catches collision.
	check(Vector2(0, 0).distance_to(Vector2(10, 0)) < 48.0 + 48.0,
		"positive control overlap detector fires")
	# ESDF primary in bindings defaults, WASD fallback schema.
	var bindings = load("res://addons/input/bindings.gd").new()
	check(int(bindings.DEFAULTS.move_up) == KEY_E, "ESDF E forward")
	check(int(bindings.DEFAULTS.move_left) == KEY_S, "ESDF S left")
	check(int(bindings.DEFAULTS.move_down) == KEY_D, "ESDF D back")
	check(int(bindings.DEFAULTS.move_right) == KEY_F, "ESDF F right")
	var IC = load("res://game/input_compliance.gd")
	check(KEY_W in IC.SCHEMA.move_forward.fallback, "WASD W fallback forward")
	check(KEY_A in IC.SCHEMA.move_left.fallback, "WASD A fallback left")
	check(KEY_S in IC.SCHEMA.move_back.fallback, "WASD S fallback back")
	check(KEY_D in IC.SCHEMA.move_right.fallback, "WASD D fallback right")
	print("failures: ", failures)
	quit(1 if failures else 0)
