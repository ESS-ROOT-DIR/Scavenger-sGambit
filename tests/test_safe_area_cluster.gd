extends SceneTree
var failures := 0
func check(cond: bool, label: String) -> void:
	print(("PASS " if cond else "FAIL ") + label)
	if not cond: failures += 1
func _init() -> void:
	var SA = load("res://game/safe_area_cluster.gd")
	var TC = load("res://game/touch_controls.gd")
	var specs: Dictionary = TC.FARM_BUTTONS
	var aspects := [Vector2(2400, 1080), Vector2(1280, 720),
		Vector2(720, 1280), Vector2(640, 360)]
	var zero := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var notch := {"left": 0.0, "top": 0.0, "right": 90.0, "bottom": 48.0}
	for vp in aspects:
		var f: float = SA.scale_for(vp)
		var plain: Dictionary = SA.anchored_buttons(specs, vp, zero)
		var safe: Dictionary = SA.anchored_buttons(specs, vp, notch)
		for name in specs:
			# Positive control: zero insets unchanged live geometry.
			var expect: Vector2 = vp + specs[name].offset * f
			check((plain[name][0] as Vector2).distance_to(expect) < 0.01,
				"%s %s zero-inset unchanged" % [vp, name])
			# Notched insets shift inside safe rect.
			var c: Vector2 = safe[name][0]
			var r: float = safe[name][1]
			check(c.distance_to(expect - Vector2(90, 48)) < 0.01,
				"%s %s shifted by insets" % [vp, name])
			check(c.x + r <= vp.x - 90.0 and c.y + r <= vp.y - 48.0,
				"%s %s inside safe rect" % [vp, name])
			check(2.0 * r >= 44.0, "%s %s diameter >=44" % [vp, name])
		var names := specs.keys()
		for i in names.size():
			for j in range(i + 1, names.size()):
				var dist: float = (safe[names[i]][0] as Vector2).distance_to(safe[names[j]][0])
				check(dist >= safe[names[i]][1] + safe[names[j]][1],
					"%s no overlap %s/%s with insets" % [vp, names[i], names[j]])
	# Insets derived from a safe rect, empty rect zero.
	var derived: Dictionary = SA.insets_from_safe_rect(
		Vector2(2400, 1080), Rect2(0, 0, 2310, 1032))
	check(derived.right == 90.0 and derived.bottom == 48.0,
		"insets derived from safe rect")
	check(SA.insets_from_safe_rect(Vector2(2400, 1080), Rect2()).right == 0.0,
		"empty safe rect zero insets")
	print("failures: ", failures)
	quit(1 if failures else 0)
