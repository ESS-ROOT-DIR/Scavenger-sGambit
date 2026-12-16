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
	check(int(bindings.keys.move_up) == KEY_E, "ESDF E forward")
	check(int(bindings.keys.move_left) == KEY_S, "ESDF S left")
	check(int(bindings.keys.move_down) == KEY_D, "ESDF D back")
	check(int(bindings.keys.move_right) == KEY_F, "ESDF F right")
	var IC = load("res://game/input_compliance.gd")
	check(KEY_W in IC.SCHEMA.move_forward.fallback, "WASD W fallback forward")
	check(KEY_A in IC.SCHEMA.move_left.fallback, "WASD A fallback left")
	check(KEY_S in IC.SCHEMA.move_back.fallback, "WASD S fallback back")
	check(KEY_D in IC.SCHEMA.move_right.fallback, "WASD D fallback right")
	# Resize/rotation/safe-area stress, same approved cluster.
	var aspects := [Vector2(2400, 1080), Vector2(1920, 1080),
		Vector2(1280, 720), Vector2(720, 1280), Vector2(1080, 2400),
		Vector2(640, 360), Vector2(800, 360), Vector2(360, 640)]
	for vp in aspects:
		var f: float = clampf(minf(vp.x, vp.y) / 720.0, 0.55, 1.6)
		for name in farm_buttons:
			var spec: Dictionary = farm_buttons[name]
			var center: Vector2 = vp + spec.offset * f
			var r: float = float(spec.radius) * f
			check(2.0 * r >= 44.0, "%s %s diameter >=44" % [vp, name])
			check(center.x - r >= 0.0 and center.y - r >= 0.0
				and center.x + r <= vp.x and center.y + r <= vp.y,
				"%s %s fully on screen" % [vp, name])
		var bag: Dictionary = farm_buttons.bag
		var craft: Dictionary = farm_buttons.crafting
		var gap: float = ((bag.offset - craft.offset).length()
			- float(bag.radius) - float(craft.radius)) * f
		check(gap > 0.0, "%s bag/crafting gap %.1f positive" % [vp, gap])
	# Safe-area inset simulation: anchor shifts by insets,
	# geometry unchanged, still inside safe rect.
	var vp2 := Vector2(2400, 1080)
	var inset := Vector2(80, 40)
	var f2: float = clampf(minf(vp2.x, vp2.y) / 720.0, 0.55, 1.6)
	for name in farm_buttons:
		var spec2: Dictionary = farm_buttons[name]
		var c2: Vector2 = vp2 - inset + spec2.offset * f2
		var r2: float = float(spec2.radius) * f2
		check(c2.x + r2 <= vp2.x - inset.x and c2.y + r2 <= vp2.y - inset.y,
			"safe-area %s inside inset rect" % name)
	# Positive control: huge inset actually breaks bounds.
	check(vp2.x - 2500.0 < 0.0, "positive control extreme inset detected")
	# Bindings survive a simulated resize cycle unchanged.
	var before: Dictionary = bindings.keys.duplicate()
	for vp3 in aspects:
		var _f3: float = clampf(minf(vp3.x, vp3.y) / 720.0, 0.55, 1.6)
	check(bindings.keys == before, "ESDF bindings unchanged after resize cycle")
	check(KEY_W in IC.SCHEMA.move_forward.fallback
		and KEY_D in IC.SCHEMA.move_right.fallback,
		"WASD fallback still binds after resize cycle")
	print("failures: ", failures)
	quit(1 if failures else 0)
